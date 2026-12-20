$ErrorActionPreference = 'Stop'
$root = Resolve-Path "$PSScriptRoot/../.."
$android = "$env:LOCALAPPDATA/Android/Sdk/platforms/android-36/android.jar"
$core = "$root/addons/zxing-core-3.5.3.jar"
if ((Get-FileHash $core).Hash -ne '8D8064C1636FDAEF7189DD9055C7D59950A8940A12F2293956446EC3C109FD82') { throw 'Unexpected decoder' }
New-Item -ItemType Directory -Force "$root/builds/qr" | Out-Null
javac --release 8 -cp "$android;$core" -d "$root/builds/qr" "$PSScriptRoot/RoomScanner.java"
if ($LASTEXITCODE) { throw 'Scanner compilation failed' }
New-Item -ItemType Directory -Force "$root/builds/aar" | Out-Null
jar cf "$root/builds/aar/classes.jar" -C "$root/builds/qr" com/rumaldav/lan
if ($LASTEXITCODE) { throw 'Scanner packaging failed' }
Copy-Item "$PSScriptRoot/AndroidManifest.xml" "$root/builds/aar/"
jar cf "$root/addons/rd-scanner.aar" -C "$root/builds/aar" .
if ($LASTEXITCODE) { throw 'AAR packaging failed' }
