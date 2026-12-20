package com.rumaldav.lan;

import android.app.Activity;
import android.app.Dialog;
import android.content.pm.PackageManager;
import android.hardware.Camera;
import android.view.SurfaceHolder;
import android.view.SurfaceView;
import android.view.Window;
import android.widget.FrameLayout;
import android.widget.Button;
import android.view.Gravity;
import com.google.zxing.BinaryBitmap;
import com.google.zxing.PlanarYUVLuminanceSource;
import com.google.zxing.common.HybridBinarizer;
import com.google.zxing.qrcode.QRCodeReader;

/** Optional, user-initiated preview. No image files or network access. */
@SuppressWarnings("deprecation")
public final class RoomScanner implements SurfaceHolder.Callback, Camera.PreviewCallback {
    private static volatile String result = "";
    private final Dialog dialog;
    private Camera camera;
    private long lastFrame;

    public static String take() {
        String value = result;
        result = "";
        return value;
    }

    public static void open(Activity activity) {
        result = "";
        activity.runOnUiThread(() -> {
            if (activity.isFinishing() || activity.isDestroyed() ||
                activity.checkSelfPermission("android.permission.CAMERA") != PackageManager.PERMISSION_GRANTED) {
                result = "cancel";
                return;
            }
            new RoomScanner(activity);
        });
    }

    private RoomScanner(Activity activity) {
        dialog = new Dialog(activity, android.R.style.Theme_Black_NoTitleBar_Fullscreen);
        FrameLayout panel = new FrameLayout(activity);
        SurfaceView preview = new SurfaceView(activity);
        preview.getHolder().addCallback(this);
        panel.addView(preview);
        Button cancel = new Button(activity);
        cancel.setText(android.R.string.cancel);
        cancel.setOnClickListener(v -> dialog.cancel());
        panel.addView(cancel, new FrameLayout.LayoutParams(-2, -2, Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL));
        dialog.setContentView(panel);
        dialog.setOnCancelListener(d -> result = "cancel");
        dialog.setOnDismissListener(d -> release());
        dialog.show();
    }

    public void surfaceCreated(SurfaceHolder holder) {
        try {
            camera = Camera.open();
            Camera.Parameters p = camera.getParameters();
            if (p.getSupportedFocusModes().contains("continuous-picture")) {
                p.setFocusMode("continuous-picture");
            }
            for (Camera.Size size : p.getSupportedPreviewSizes()) {
                if (size.width == 1280 && size.height == 720) p.setPreviewSize(1280,720);
            }
            camera.setParameters(p);
            camera.setPreviewDisplay(holder);
            camera.setPreviewCallback(this);
            camera.startPreview();
        } catch (Exception e) {
            dialog.cancel();
        }
    }

    public void surfaceChanged(SurfaceHolder h, int format, int width, int height) {}
    public void surfaceDestroyed(SurfaceHolder h) { release(); }

    private void release() {
        if (camera != null) {
            camera.setPreviewCallback(null);
            camera.release();
            camera = null;
        }
    }

    public void onPreviewFrame(byte[] data, Camera source) {
        long now = android.os.SystemClock.elapsedRealtime();
        if (camera == null || now - lastFrame < 220) return;
        lastFrame = now;
        try {
            Camera.Size s = source.getParameters().getPreviewSize();
            PlanarYUVLuminanceSource image = new PlanarYUVLuminanceSource(
                data, s.width, s.height, 0, 0, s.width, s.height, false);
            String text = new QRCodeReader().decode(new BinaryBitmap(new HybridBinarizer(image))).getText();
            if (text.startsWith("RD7:") && text.length() <= 30) {
                result = text;
                dialog.dismiss();
            }
        } catch (com.google.zxing.ReaderException ignored) {
            // Keep scanning until a QR is in focus.
        } catch (RuntimeException error) {
            dialog.cancel();
        }
    }
}
