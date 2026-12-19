class_name CharacterRig2D
extends Node2D

## Articulated hierarchical 2D cartoon character rig (Skeleton2D-equivalent bone math)
## for Aarav & Kavya. Solves sliding feet with a genuine 8-phase running cycle:
##   0: Left foot contact        4: Right foot contact
##   1: Left weight absorption   5: Right weight absorption
##   2: Right leg passing        6: Left leg passing
##   3: Flight phase             7: Flight phase
##
## Features:
## - True opposite arm & leg coordination with natural knee/elbow bending
## - Zero artificial horizontal sprite stretching
## - Stride phase synchronised directly with actual ground velocity
## - Directional poses: Left, Right, Up (back view), Down (front view), Diagonal
## - Exact per-frame front-hand anchor exported directly from the animated hand bone
## - All 8 states: idle, run, grab, fake_grab, carry, tag, victory, defeat

const RIG_SCALE: float = 1.30  # ~30% larger visual presence (physics untouched)
const OUTLINE_COLOR: Color = Color(0.14, 0.10, 0.08, 1.0)
const SKIN_BASE: Color = Color(0.82, 0.56, 0.36, 1.0)
const SKIN_SHADOW: Color = Color(0.70, 0.44, 0.27, 1.0)
const SHOE_WHITE: Color = Color(0.97, 0.97, 0.99, 1.0)
const SHOE_SOLE: Color = Color(0.32, 0.34, 0.38, 1.0)
const HAIR_BLACK: Color = Color(0.12, 0.11, 0.13, 1.0)

# Exact 8-phase running pose tables (angles in degrees, positive = forward toward facing dir)
# Computed so left & right strides are true mirrors with zero duplicate consecutive poses.
const RUN_HIP_Y: Array[float] = [0.0, 5.2, -1.5, -7.8, 0.0, 5.2, -1.5, -7.8]
const RUN_TORSO_LEAN: Array[float] = [14.0, 17.0, 15.0, 12.0, 14.0, 17.0, 15.0, 12.0]
const RUN_L_THIGH: Array[float] = [38.0, 14.0, -34.0, -52.0, -44.0, -24.0, 26.0, 50.0]
const RUN_L_KNEE: Array[float] = [-10.0, -34.0, -58.0, -48.0, -26.0, -76.0, -82.0, -38.0]
const RUN_R_THIGH: Array[float] = [-44.0, -24.0, 26.0, 50.0, 38.0, 14.0, -34.0, -52.0]
const RUN_R_KNEE: Array[float] = [-26.0, -76.0, -82.0, -38.0, -10.0, -34.0, -58.0, -48.0]
const RUN_L_ARM: Array[float] = [-42.0, -24.0, 24.0, 48.0, 40.0, 22.0, -26.0, -46.0]
const RUN_R_ARM: Array[float] = [40.0, 22.0, -26.0, -46.0, -42.0, -24.0, 24.0, 48.0]

# Bone lengths (unscaled rig space; origin (0, 0) = ground between feet)
const HIP_BASE_Y: float = -34.0
const TORSO_LEN: float = 25.0
const THIGH_LEN: float = 17.0
const SHIN_LEN: float = 17.0
const UPPER_ARM_LEN: float = 13.0
const FOREARM_LEN: float = 12.0

var is_blue: bool = true  # true = Aarav, false = Kavya
var facing_x: float = 1.0  # +1 right, -1 left
var view_mode: String = "side"  # "side", "front" (down), "back" (up)
var current_anim: String = "idle"
var stride_phase: float = 0.0  # 0.0 .. 8.0 continuous cycle
var idle_time: float = 0.0
var is_carrying: bool = false

# Exported live bone coordinates (in local RunnerView space, scaled by RIG_SCALE)
var hand_anchor_local: Vector2 = Vector2(28.0, -52.0)
var last_pose_index: int = 0


## Pure query used by automated tests to verify the 8 running phases are distinct & coordinated.
static func sample_run_phase(phase_idx: int) -> Dictionary:
	var i: int = posmod(phase_idx, 8)
	return {
		"phase": i,
		"hip_y": RUN_HIP_Y[i],
		"torso_lean": RUN_TORSO_LEAN[i],
		"l_thigh": RUN_L_THIGH[i],
		"l_knee": RUN_L_KNEE[i],
		"r_thigh": RUN_R_THIGH[i],
		"r_knee": RUN_R_KNEE[i],
		"l_arm": RUN_L_ARM[i],
		"r_arm": RUN_R_ARM[i],
	}


func update_pose(
	velocity: Vector2,
	anim_name: String,
	p_is_carrying: bool,
	default_facing_x: float,
	delta: float
) -> void:
	current_anim = anim_name
	is_carrying = p_is_carrying
	idle_time += delta

	var speed: float = velocity.length()
	if speed > 1.5:
		var abs_x: float = absf(velocity.x)
		var abs_y: float = absf(velocity.y)
		if abs_x >= 0.6:
			facing_x = 1.0 if velocity.x > 0.0 else -1.0
		if abs_y > abs_x * 1.35:
			view_mode = "back" if velocity.y < 0.0 else "front"
		else:
			view_mode = "side"

		# Synchronise stride cycle strictly with ground speed (prevents sliding feet!)
		var cycle_rate: float = speed / 22.0  # ~8 full phase steps per ~0.48s at full sprint
		stride_phase = fposmod(stride_phase + delta * 15.0 * cycle_rate, 8.0)
		last_pose_index = int(floor(stride_phase)) % 8
	else:
		facing_x = default_facing_x
		if anim_name == "idle":
			view_mode = "side"
			stride_phase = 0.0
			last_pose_index = 0

	queue_redraw()


func get_hand_anchor_local() -> Vector2:
	return hand_anchor_local


func _lerp_pose(phase_f: float) -> Dictionary:
	var i0: int = int(floor(phase_f)) % 8
	var i1: int = (i0 + 1) % 8
	var t: float = phase_f - floor(phase_f)
	return {
		"hip_y": lerpf(RUN_HIP_Y[i0], RUN_HIP_Y[i1], t),
		"torso_lean": lerpf(RUN_TORSO_LEAN[i0], RUN_TORSO_LEAN[i1], t),
		"l_thigh": lerpf(RUN_L_THIGH[i0], RUN_L_THIGH[i1], t),
		"l_knee": lerpf(RUN_L_KNEE[i0], RUN_L_KNEE[i1], t),
		"r_thigh": lerpf(RUN_R_THIGH[i0], RUN_R_THIGH[i1], t),
		"r_knee": lerpf(RUN_R_KNEE[i0], RUN_R_KNEE[i1], t),
		"l_arm": lerpf(RUN_L_ARM[i0], RUN_L_ARM[i1], t),
		"r_arm": lerpf(RUN_R_ARM[i0], RUN_R_ARM[i1], t),
	}


func _draw() -> void:
	var pose: Dictionary
	var carry_arm_override: bool = false
	var bend_down: float = 0.0

	match current_anim:
		"run", "carry":
			pose = _lerp_pose(stride_phase)
			carry_arm_override = (current_anim == "carry" or is_carrying)
		"grab":
			pose = {
				"hip_y": 9.0, "torso_lean": 42.0,
				"l_thigh": 34.0, "l_knee": -42.0,
				"r_thigh": -26.0, "r_knee": -36.0,
				"l_arm": 78.0, "r_arm": -30.0,
			}
			bend_down = 8.0
		"fake_grab":
			pose = {
				"hip_y": 5.0, "torso_lean": 28.0,
				"l_thigh": 26.0, "l_knee": -28.0,
				"r_thigh": -24.0, "r_knee": -20.0,
				"l_arm": 66.0, "r_arm": -36.0,
			}
			bend_down = 3.0
		"tag":
			pose = {
				"hip_y": 3.0, "torso_lean": 36.0,
				"l_thigh": 46.0, "l_knee": -24.0,
				"r_thigh": -44.0, "r_knee": -18.0,
				"l_arm": 92.0, "r_arm": -45.0,
			}
		"victory":
			var jump_y: float = -absf(sin(idle_time * 7.5)) * 12.0
			pose = {
				"hip_y": jump_y - 2.0, "torso_lean": -4.0,
				"l_thigh": 14.0, "l_knee": -16.0,
				"r_thigh": -14.0, "r_knee": -16.0,
				"l_arm": 148.0, "r_arm": -148.0,
			}
		"defeat":
			pose = {
				"hip_y": 6.0, "torso_lean": 24.0,
				"l_thigh": 12.0, "l_knee": -18.0,
				"r_thigh": -8.0, "r_knee": -18.0,
				"l_arm": 36.0, "r_arm": 26.0,
			}
		_:
			# Athletic ready idle stance with subtle breathing
			var breath: float = sin(idle_time * 3.8) * 1.4
			pose = {
				"hip_y": breath, "torso_lean": 5.0,
				"l_thigh": 10.0, "l_knee": -12.0,
				"r_thigh": -10.0, "r_knee": -10.0,
				"l_arm": 16.0, "r_arm": -18.0,
			}

	var dir: float = facing_x
	var s: float = RIG_SCALE
	var hip := Vector2(0.0, (HIP_BASE_Y + float(pose["hip_y"]) + bend_down) * s)
	var lean_rad: float = deg_to_rad(float(pose["torso_lean"])) * dir
	if view_mode != "side":
		lean_rad *= 0.25

	var shoulder := hip + Vector2(sin(lean_rad), -cos(lean_rad)) * (TORSO_LEN * s)
	var head_center := shoulder + Vector2(sin(lean_rad), -cos(lean_rad)) * (13.5 * s)

	var jersey_col: Color = GameConfig.COLOR_BLUE_TEAM if is_blue else GameConfig.COLOR_GOLD_TEAM
	var jersey_shade: Color = GameConfig.COLOR_BLUE_DARK if is_blue else GameConfig.COLOR_GOLD_DARK
	var shorts_col: Color = Color(0.07, 0.16, 0.36, 1.0) if is_blue else Color(0.14, 0.14, 0.16, 1.0)

	# Compute arm & leg joints
	var back_leg_hip: Vector2 = hip + Vector2(-dir * 2.5 * s if view_mode == "side" else -6.5 * s, 0.0)
	var front_leg_hip: Vector2 = hip + Vector2(dir * 2.5 * s if view_mode == "side" else 6.5 * s, 0.0)

	var back_thigh_a: float = float(pose["r_thigh"]) if view_mode == "side" else float(pose["r_thigh"]) * 0.45
	var back_knee_a: float = float(pose["r_knee"]) if view_mode == "side" else float(pose["r_knee"]) * 0.35
	var front_thigh_a: float = float(pose["l_thigh"]) if view_mode == "side" else float(pose["l_thigh"]) * 0.45
	var front_knee_a: float = float(pose["l_knee"]) if view_mode == "side" else float(pose["l_knee"]) * 0.35

	var back_arm_a: float = float(pose["r_arm"]) if view_mode == "side" else float(pose["r_arm"]) * 0.32
	var front_arm_a: float = float(pose["l_arm"]) if view_mode == "side" else float(pose["l_arm"]) * 0.32
	if carry_arm_override:
		# Keep front carrying hand held cleanly forward & slightly raised outside torso
		front_arm_a = 72.0 + sin(stride_phase * PI * 0.25) * 8.0

	var back_sh: Vector2 = shoulder + Vector2(-dir * 3.0 * s if view_mode == "side" else -9.5 * s, 2.0 * s)
	var front_sh: Vector2 = shoulder + Vector2(dir * 3.0 * s if view_mode == "side" else 9.5 * s, 2.0 * s)

	# 1. Back arm
	_draw_arm(back_sh, back_arm_a, dir, s, SKIN_SHADOW, jersey_shade, true)
	# 2. Back leg
	_draw_leg(back_leg_hip, back_thigh_a, back_knee_a, dir, s, SKIN_SHADOW, shorts_col, jersey_col)

	# 3. Torso (clean cel-shaded rounded sports jersey)
	var torso_half_w: float = (8.5 if view_mode == "side" else 11.5) * s
	var torso_poly := PackedVector2Array([
		hip + Vector2(-torso_half_w * 0.85, 2.0 * s),
		shoulder + Vector2(-torso_half_w, -1.0 * s),
		shoulder + Vector2(torso_half_w, -1.0 * s),
		hip + Vector2(torso_half_w * 0.85, 2.0 * s),
	])
	draw_colored_polygon(torso_poly, jersey_col)
	draw_polyline(PackedVector2Array([torso_poly[0], torso_poly[1], torso_poly[2], torso_poly[3], torso_poly[0]]), OUTLINE_COLOR, 2.2)

	# Subtle stripe / jersey detail
	if not is_blue and view_mode != "side":
		draw_line(hip + Vector2(-torso_half_w * 0.8, 4.0 * s), hip + Vector2(torso_half_w * 0.8, 4.0 * s), jersey_col, 2.5)
	if view_mode == "back":
		# Small jersey number/emblem line on back view
		draw_line(shoulder + Vector2(-3.5 * s, 8 * s), shoulder + Vector2(3.5 * s, 8 * s), Color(1, 1, 1, 0.72), 2.5)

	# Shorts pelvis band
	draw_circle(hip + Vector2(0, 2.0 * s), torso_half_w * 0.88, shorts_col)
	draw_arc(hip + Vector2(0, 2.0 * s), torso_half_w * 0.88, 0.0, TAU, 20, OUTLINE_COLOR, 2.0)

	# 4. Front leg
	_draw_leg(front_leg_hip, front_thigh_a, front_knee_a, dir, s, SKIN_BASE, shorts_col, jersey_col)

	# 5. Head & character identity (Aarav: spiky hair + white headband; Kavya: high ponytail)
	_draw_head(head_center, dir, s, lean_rad, jersey_col)

	# 6. Front arm (exports exact hand_anchor_local for rumal attachment!)
	var hand_pos: Vector2 = _draw_arm(front_sh, front_arm_a, dir, s, SKIN_BASE, jersey_col, false)
	# Ensure rumal anchor stays comfortably outside torso even on tight poses
	if view_mode == "side":
		hand_anchor_local = hand_pos + Vector2(dir * 4.0 * s, -2.0 * s)
	else:
		hand_anchor_local = hand_pos + Vector2(dir * 8.0 * s, -3.0 * s)


func _draw_leg(hip_pt: Vector2, thigh_deg: float, knee_deg: float, dir: float, s: float, skin_col: Color, shorts_col: Color, accent_col: Color) -> void:
	var t_rad: float = deg_to_rad(thigh_deg)
	var k_rad: float = deg_to_rad(thigh_deg + knee_deg)
	var knee_pt: Vector2 = hip_pt + Vector2(sin(t_rad) * dir, cos(t_rad)) * (THIGH_LEN * s)
	var ankle_pt: Vector2 = knee_pt + Vector2(sin(k_rad) * dir, cos(k_rad)) * (SHIN_LEN * s)

	# Shorts thigh segment
	draw_line(hip_pt, hip_pt.lerp(knee_pt, 0.65), shorts_col, 9.5 * s, true)
	# Skin leg + knee + shin
	draw_line(hip_pt.lerp(knee_pt, 0.52), knee_pt, skin_col, 6.8 * s, true)
	draw_line(knee_pt, ankle_pt, skin_col, 6.2 * s, true)
	# White sock band near ankle
	var sock_top: Vector2 = knee_pt.lerp(ankle_pt, 0.56)
	draw_line(sock_top, ankle_pt, SHOE_WHITE, 6.4 * s, true)
	draw_line(sock_top, sock_top.lerp(ankle_pt, 0.25), accent_col, 6.6 * s, true)

	# Crisp cartoon sports shoe
	var shoe_tip: Vector2 = ankle_pt + Vector2(dir * 9.5 * s if view_mode == "side" else 0.0, 2.0 * s)
	var shoe_heel: Vector2 = ankle_pt + Vector2(-dir * 3.0 * s if view_mode == "side" else 0.0, 2.0 * s)
	draw_line(shoe_heel, shoe_tip, SHOE_SOLE, 7.6 * s, true)
	draw_line(shoe_heel + Vector2(0, -1.5 * s), shoe_tip + Vector2(0, -1.5 * s), SHOE_WHITE, 6.0 * s, true)
	draw_line(shoe_heel + Vector2(0, -1.5 * s), shoe_tip + Vector2(0, -1.5 * s), OUTLINE_COLOR, 1.5, true)


func _draw_arm(sh_pt: Vector2, arm_deg: float, dir: float, s: float, skin_col: Color, sleeve_col: Color, is_back: bool) -> Vector2:
	var a_rad: float = deg_to_rad(arm_deg)
	var elbow_bend: float = 54.0 if (current_anim == "run" or current_anim == "carry") else 22.0
	if current_anim == "grab" or current_anim == "tag":
		elbow_bend = 10.0
	elif current_anim == "victory":
		elbow_bend = 18.0
	var f_rad: float = deg_to_rad(arm_deg + elbow_bend)

	var elbow_pt: Vector2 = sh_pt + Vector2(sin(a_rad) * dir, cos(a_rad)) * (UPPER_ARM_LEN * s)
	var hand_pt: Vector2 = elbow_pt + Vector2(sin(f_rad) * dir, cos(f_rad)) * (FOREARM_LEN * s)

	# Jersey sleeve
	draw_line(sh_pt, sh_pt.lerp(elbow_pt, 0.58), sleeve_col, 7.4 * s, true)
	# Forearm & upper arm
	draw_line(sh_pt.lerp(elbow_pt, 0.45), elbow_pt, skin_col, 5.2 * s, true)
	draw_line(elbow_pt, hand_pt, skin_col, 5.0 * s, true)
	# Wristband
	draw_line(elbow_pt.lerp(hand_pt, 0.72), hand_pt, sleeve_col, 5.4 * s, true)
	# Hand fist
	draw_circle(hand_pt, 3.8 * s, skin_col)
	draw_arc(hand_pt, 3.8 * s, 0.0, TAU, 14, OUTLINE_COLOR, 1.6 if not is_back else 1.2)
	return hand_pt


func _draw_head(head_center: Vector2, dir: float, s: float, _lean_rad: float, accent_col: Color) -> void:
	var head_r: float = 12.2 * s
	var sway: float = sin(stride_phase * PI * 0.5 + idle_time * 3.0) * 2.5 * s

	# Kavya's bouncy high ponytail behind head (side/front) or centered (back)
	if not is_blue:
		if view_mode == "back":
			var pt_back := PackedVector2Array([
				head_center + Vector2(-4.0 * s, -3.0 * s),
				head_center + Vector2(4.0 * s, -3.0 * s),
				head_center + Vector2(2.0 * s + sway * 0.4, 14.0 * s),
				head_center + Vector2(-3.0 * s + sway * 0.4, 12.0 * s),
			])
			draw_colored_polygon(pt_back, HAIR_BLACK)
			draw_circle(head_center + Vector2(0, -3.0 * s), 3.6 * s, accent_col)
		else:
			var tail_root: Vector2 = head_center + Vector2(-dir * (head_r * 0.8), -4.5 * s)
			var tail_pts := PackedVector2Array([
				tail_root,
				tail_root + Vector2(-dir * 12.0 * s, -6.0 * s + sway * 0.5),
				tail_root + Vector2(-dir * 19.0 * s, 4.0 * s + sway),
				tail_root + Vector2(-dir * 9.0 * s, 8.0 * s + sway * 0.6),
			])
			draw_colored_polygon(tail_pts, HAIR_BLACK)
			draw_circle(tail_root, 3.2 * s, accent_col)

	# Head circle
	draw_circle(head_center, head_r, SKIN_BASE if view_mode != "back" else HAIR_BLACK)
	draw_arc(head_center, head_r, 0.0, TAU, 24, OUTLINE_COLOR, 2.2)

	# Hair cap
	if view_mode != "back":
		draw_circle(head_center + Vector2(-dir * 1.5 * s if view_mode == "side" else 0.0, -3.5 * s), head_r * 0.94, HAIR_BLACK)
		# Cheek / face area
		var face_offset := Vector2(dir * 3.8 * s if view_mode == "side" else 0.0, 2.6 * s)
		draw_circle(head_center + face_offset, head_r * 0.72, SKIN_BASE)

		# Eyes & smile
		if view_mode == "side":
			var eye_p: Vector2 = head_center + Vector2(dir * 6.8 * s, 0.6 * s)
			draw_circle(eye_p, 2.0 * s, OUTLINE_COLOR)
			draw_circle(eye_p + Vector2(dir * 0.7 * s, -0.7 * s), 0.7 * s, Color.WHITE)
			draw_arc(head_center + Vector2(dir * 5.8 * s, 4.2 * s), 3.4 * s, 0.1 if dir > 0 else PI - 1.1, 1.1 if dir > 0 else PI - 0.1, 10, OUTLINE_COLOR, 1.6)
		else:
			draw_circle(head_center + Vector2(-3.8 * s, 1.0 * s), 1.9 * s, OUTLINE_COLOR)
			draw_circle(head_center + Vector2(3.8 * s, 1.0 * s), 1.9 * s, OUTLINE_COLOR)
			draw_arc(head_center + Vector2(0, 4.8 * s), 3.6 * s, 0.15, PI - 0.15, 10, OUTLINE_COLOR, 1.6)

	# Aarav's crisp white headband + trailing knot tails
	if is_blue:
		var band_y: float = head_center.y - 4.2 * s
		draw_line(
			Vector2(head_center.x - head_r * 0.95, band_y),
			Vector2(head_center.x + head_r * 0.95, band_y),
			Color(0.98, 0.98, 1.0, 1.0),
			4.6 * s,
			true
		)
		draw_line(
			Vector2(head_center.x - head_r * 0.95, band_y - 2.3 * s),
			Vector2(head_center.x + head_r * 0.95, band_y - 2.3 * s),
			OUTLINE_COLOR,
			1.2
		)
		var knot_pt := Vector2(head_center.x - dir * head_r * 0.88 if view_mode == "side" else head_center.x, band_y)
		if view_mode != "front":
			var td: float = -dir if view_mode == "side" else 0.0
			draw_line(knot_pt, knot_pt + Vector2(td * 11.0 * s, -4.0 * s + sway * 0.5), Color.WHITE, 3.6 * s, true)
			draw_line(knot_pt, knot_pt + Vector2(td * 9.0 * s, 3.0 * s + sway * 0.6), Color.WHITE, 3.0 * s, true)
