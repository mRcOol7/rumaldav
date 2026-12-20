class_name AudioManager
extends Node

## Reusable offline AudioManager for Rumal Daav.
## - Uses Master, Music and SFX buses (default_bus_layout.tres)
## - Persistent single Music player (playground_bgm.ogg) never restarted on menu navigation
## - Smooth fade transitions for Music volume / pause ducking
## - Pooled SFX players with duplicate-suppression cooldowns
## - Haptic feedback respecting saved vibrationEnabled setting

const DEFAULT_MUSIC_DB: float = -16.0
const DEFAULT_SFX_DB: float = -7.0
const SFX_POOL_SIZE: int = 6

const SFX_PATHS: Dictionary = {
	"ui_click": "res://assets/audio/sfx/ui_click.ogg",
	"whistle_go": "res://assets/audio/sfx/whistle_go.ogg",
	"rumal_grab": "res://assets/audio/sfx/rumal_grab.ogg",
	"grab_miss": "res://assets/audio/sfx/grab_miss.ogg",
	"tag_pop": "res://assets/audio/sfx/tag_pop.ogg",
	"escape_cheer": "res://assets/audio/sfx/escape_cheer.ogg",
	"match_win": "res://assets/audio/sfx/match_win.ogg",
	"number_call": "res://assets/audio/sfx_number_call.ogg",
}
const MUSIC_PATH: String = "res://assets/audio/music/playground_bgm.ogg"

var sfx_enabled: bool = true
var music_enabled: bool = true
var vibration_enabled: bool = true
var master_muted: bool = false
var music_volume_db: float = DEFAULT_MUSIC_DB
var sfx_volume_db: float = DEFAULT_SFX_DB

var _music_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_streams: Dictionary = {}
var _last_play_ms: Dictionary = {}
var _fade_tween: Tween = null


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.volume_db = DEFAULT_MUSIC_DB
	add_child(_music_player)

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		p.volume_db = DEFAULT_SFX_DB
		add_child(p)
		_sfx_pool.append(p)

	for key in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_sfx_streams[key] = load(path) as AudioStream

	_apply_bus_state()


func apply_settings(settings: Dictionary) -> void:
	sfx_enabled = bool(settings.get("sfxEnabled", true))
	music_enabled = bool(settings.get("musicEnabled", true))
	vibration_enabled = bool(settings.get("vibrationEnabled", true))
	master_muted = bool(settings.get("masterMuted", false))
	music_volume_db = float(settings.get("musicVolumeDb", DEFAULT_MUSIC_DB))
	sfx_volume_db = float(settings.get("sfxVolumeDb", DEFAULT_SFX_DB))
	_apply_bus_state()
	if music_enabled and not master_muted:
		ensure_music_playing()


func _apply_bus_state() -> void:
	var master_idx: int = AudioServer.get_bus_index("Master")
	var music_idx: int = AudioServer.get_bus_index("Music")
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, master_muted)
	if music_idx >= 0:
		AudioServer.set_bus_mute(music_idx, not music_enabled)
		AudioServer.set_bus_volume_db(music_idx, music_volume_db)
	if sfx_idx >= 0:
		AudioServer.set_bus_mute(sfx_idx, not sfx_enabled)
		AudioServer.set_bus_volume_db(sfx_idx, sfx_volume_db)


func ensure_music_playing() -> void:
	if _music_player == null or _music_player.playing:
		return
	if not ResourceLoader.exists(MUSIC_PATH):
		return
	var stream := load(MUSIC_PATH) as AudioStream
	if stream == null:
		return
	_music_player.stream = stream
	_music_player.volume_db = music_volume_db
	_music_player.play()


func set_music_ducked(ducked: bool, duration: float = 0.25) -> void:
	if _music_player == null:
		return
	var target_db: float = (music_volume_db - 9.0) if ducked else music_volume_db
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_music_player, "volume_db", target_db, duration)


func play_sfx(cue: String, min_interval_ms: int = 80) -> void:
	if not sfx_enabled or master_muted:
		return
	if not _sfx_streams.has(cue):
		return
	var now_ms: int = Time.get_ticks_msec()
	var prev_ms: int = int(_last_play_ms.get(cue, -99999))
	if (now_ms - prev_ms) < min_interval_ms:
		return
	_last_play_ms[cue] = now_ms

	for p in _sfx_pool:
		if not p.playing:
			p.stream = _sfx_streams[cue]
			p.volume_db = sfx_volume_db
			p.play()
			return
	# Fallback to first player if pool busy
	if not _sfx_pool.is_empty():
		_sfx_pool[0].stream = _sfx_streams[cue]
		_sfx_pool[0].volume_db = sfx_volume_db
		_sfx_pool[0].play()


func vibrate(duration_ms: int) -> void:
	if not vibration_enabled:
		return
	if OS.has_feature("android") or OS.has_feature("ios"):
		Input.vibrate_handheld(duration_ms)


func get_loaded_sfx_count() -> int:
	return _sfx_streams.size()
