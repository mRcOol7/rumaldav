class_name GameConfig
extends RefCounted

## Single source of truth for Rumal Daav field, physics, rule presets and colours.
## Preserves the original Phase 1 baseline (BASELINE_V1) alongside tunable presets
## so balance experiments can be compared reproducibly.

const RULES_VERSION: int = 2

# Simulation timing
const TICKS_PER_SECOND: int = 60
const FIXED_DT: float = 1.0 / 60.0
const ROUND_DURATION_SECONDS: float = 15.0
const ROUND_MAX_TICKS: int = 900  # 15s * 60 ticks/s
const COUNTDOWN_SECONDS: float = 3.0
const COUNTDOWN_TICKS: int = 180  # 3.0s * 60 ticks/s (round 1)
const SUBSEQUENT_COUNTDOWN_TICKS: int = 90  # 1.5s * 60 ticks/s (rounds 2+)
const RESUME_COUNTDOWN_TICKS: int = 90  # 1.5s countdown after pause resume
const ROUND_RESULT_FREEZE_TICKS: int = 60  # 1.0s decisive result display

# Match progression
const POINTS_TO_WIN: int = 3
const MAX_ROUNDS: int = 7

# Field dimensions (world units)
const FIELD_WIDTH: float = 100.0
const FIELD_HEIGHT: float = 56.0
const RENDER_SCALE: float = 10.0  # 1 world unit = 10 Godot canvas pixels

# Home lines and spawn coordinates (world units)
const LEFT_HOME_X: float = 10.0
const RIGHT_HOME_X: float = 90.0
const CENTER_X: float = 50.0
const CENTER_Y: float = 28.0
const CENTER_CIRCLE_RADIUS: float = 8.0

const LEFT_SPAWN: Vector2 = Vector2(10.0, 28.0)
const RIGHT_SPAWN: Vector2 = Vector2(90.0, 28.0)
const RUMAL_START_POS: Vector2 = Vector2(50.0, 28.0)

# Default Phase 1 Baseline Constants (kept for direct comparison & legacy tests)
const FREE_SPEED: float = 22.0
const CARRIER_SPEED: float = 19.0
const GRAB_RADIUS: float = 4.0
const TAG_RADIUS: float = 3.0
const RUNNER_VISUAL_RADIUS: float = 2.0
const TIE_EPSILON: float = 0.0001
const PICKUP_GRACE_SECONDS: float = 0.30
const PICKUP_GRACE_TICKS: int = 18  # 0.30s * 60 = 18 ticks (T03)
const MISS_COOLDOWN_SECONDS: float = 0.35
const MISS_COOLDOWN_TICKS: int = 21  # 0.35s * 60 = 21 ticks

# Smooth movement defaults (responsive acceleration & crisp stop damping)
const DEFAULT_ACCEL: float = 190.0  # u/s^2 -> reaches top speed in ~0.12s
const DEFAULT_DECEL: float = 260.0  # u/s^2 -> crisp stop in ~0.08s
const DEFAULT_TURN_ACCEL: float = 280.0  # extra snap when reversing direction
const STOP_EPSILON: float = 0.15  # snap tiny residual velocity to exact zero

# Visual-only parameters (never alter physics or collision radii)
const RUMAL_VISUAL_SCALE: float = 1.65  # larger bandana look without changing 4.0 grab radius
const FAKE_GRAB_ANIM_TICKS: int = 14  # visual lunge/reach only

# Reference-inspired colour palette
const COLOR_SAND: Color = Color(0.89, 0.72, 0.45, 1.0)
const COLOR_SAND_DARK: Color = Color(0.76, 0.56, 0.30, 1.0)
const COLOR_APRON: Color = Color(0.56, 0.41, 0.24, 1.0)
const COLOR_CHALK: Color = Color(0.98, 0.97, 0.94, 0.94)
const COLOR_BLUE_TEAM: Color = Color(0.08, 0.44, 0.92, 1.0)
const COLOR_BLUE_DARK: Color = Color(0.04, 0.24, 0.58, 1.0)
const COLOR_GOLD_TEAM: Color = Color(0.96, 0.72, 0.08, 1.0)
const COLOR_GOLD_DARK: Color = Color(0.72, 0.44, 0.04, 1.0)
const COLOR_RUMAL_RED: Color = Color(0.88, 0.11, 0.14, 1.0)
const COLOR_RUMAL_DEEP: Color = Color(0.64, 0.06, 0.09, 1.0)
const COLOR_RUMAL_BORDER: Color = Color(0.99, 0.97, 0.92, 1.0)
const COLOR_GRAB_READY: Color = Color(0.18, 0.96, 0.42, 0.95)  # Clear green pickup eligibility outline
const COLOR_TAG_ALERT: Color = Color(0.96, 0.22, 0.18, 0.92)


## Configurable simulation rule set (used by balance experiments & live gameplay).
class TuningConfig:
	extends RefCounted

	var preset_name: String = "phase2_tuned"
	var free_speed: float = GameConfig.FREE_SPEED
	var carrier_speed: float = GameConfig.CARRIER_SPEED
	var grab_radius: float = GameConfig.GRAB_RADIUS
	var tag_radius: float = GameConfig.TAG_RADIUS
	var pickup_grace_ticks: int = GameConfig.PICKUP_GRACE_TICKS
	var miss_cooldown_ticks: int = GameConfig.MISS_COOLDOWN_TICKS
	var use_smooth_movement: bool = true
	var accel: float = GameConfig.DEFAULT_ACCEL
	var decel: float = GameConfig.DEFAULT_DECEL
	var turn_accel: float = GameConfig.DEFAULT_TURN_ACCEL

	func clone() -> TuningConfig:
		var c := TuningConfig.new()
		c.preset_name = preset_name
		c.free_speed = free_speed
		c.carrier_speed = carrier_speed
		c.grab_radius = grab_radius
		c.tag_radius = tag_radius
		c.pickup_grace_ticks = pickup_grace_ticks
		c.miss_cooldown_ticks = miss_cooldown_ticks
		c.use_smooth_movement = use_smooth_movement
		c.accel = accel
		c.decel = decel
		c.turn_accel = turn_accel
		return c


## Exact original Phase 1 configuration (preserved for A/B comparison & legacy unit tests).
static func make_baseline_v1() -> TuningConfig:
	var c := TuningConfig.new()
	c.preset_name = "baseline_v1"
	c.free_speed = 22.0
	c.carrier_speed = 19.0
	c.grab_radius = 4.0
	c.tag_radius = 3.0
	c.pickup_grace_ticks = 18
	c.miss_cooldown_ticks = 21
	c.use_smooth_movement = false
	return c


## Phase 2 balanced preset (selected from 1,200-match empirical balance benchmark):
## Keeps carrier speed competitive (18.8 vs 22.0), slight grace trim (14 ticks / 0.23s),
## and 3.2 tag radius with smooth acceleration/deceleration so both escape & tag are viable.
static func make_phase2_tuned() -> TuningConfig:
	var c := TuningConfig.new()
	c.preset_name = "phase2_tuned"
	c.free_speed = 22.0
	c.carrier_speed = 18.8
	c.grab_radius = 4.0
	c.tag_radius = 3.2
	c.pickup_grace_ticks = 14
	c.miss_cooldown_ticks = 21
	c.use_smooth_movement = true
	c.accel = DEFAULT_ACCEL
	c.decel = DEFAULT_DECEL
	c.turn_accel = DEFAULT_TURN_ACCEL
	return c


static func world_to_canvas(pos: Vector2) -> Vector2:
	return pos * RENDER_SCALE


static func canvas_to_world(pos: Vector2) -> Vector2:
	return pos / RENDER_SCALE
