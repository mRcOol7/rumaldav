class_name PlaytestStats
extends RefCounted

## Local development-only playtest statistics recorder.
## Stores anonymous match telemetry strictly under user://playtest_report.json
## with zero network or external API calls.

const REPORT_PATH: String = "user://playtest_report.json"

var total_rounds: int = 0
var human_first_pickups: int = 0
var cpu_first_pickups: int = 0
var human_escapes: int = 0
var cpu_escapes: int = 0
var human_catches: int = 0
var cpu_catches: int = 0
var missed_grabs: int = 0
var fake_grabs: int = 0
var total_pickup_ticks: int = 0
var pickup_count: int = 0
var active_ticks: int = 0
var waiting_ticks: int = 0
var difficulty: String = "Medium"


func reset(diff_name: String) -> void:
	total_rounds = 0
	human_first_pickups = 0
	cpu_first_pickups = 0
	human_escapes = 0
	cpu_escapes = 0
	human_catches = 0
	cpu_catches = 0
	missed_grabs = 0
	fake_grabs = 0
	total_pickup_ticks = 0
	pickup_count = 0
	active_ticks = 0
	waiting_ticks = 0
	difficulty = diff_name


func record_tick(is_active: bool) -> void:
	if is_active:
		active_ticks += 1
	else:
		waiting_ticks += 1


func record_first_pickup(is_human: bool, round_tick: int) -> void:
	pickup_count += 1
	total_pickup_ticks += round_tick
	if is_human:
		human_first_pickups += 1
	else:
		cpu_first_pickups += 1


func record_missed_grab() -> void:
	missed_grabs += 1


func record_fake_grab() -> void:
	fake_grabs += 1


func record_round_result(result: MatchTypes.RoundResult) -> void:
	total_rounds += 1
	var is_human: bool = (result.winning_participant_id == MatchController.PARTICIPANT_A_ID)
	if result.reason == MatchTypes.RoundReason.ESCAPE:
		if is_human:
			human_escapes += 1
		else:
			cpu_escapes += 1
	elif result.reason == MatchTypes.RoundReason.TAG:
		if is_human:
			human_catches += 1
		else:
			cpu_catches += 1


func to_dict() -> Dictionary:
	var avg_pickup_sec: float = (float(total_pickup_ticks) / float(maxi(1, pickup_count))) * GameConfig.FIXED_DT
	return {
		"timestamp": Time.get_datetime_string_from_system(true),
		"difficulty": difficulty,
		"totalRounds": total_rounds,
		"humanFirstPickups": human_first_pickups,
		"cpuFirstPickups": cpu_first_pickups,
		"humanEscapes": human_escapes,
		"cpuEscapes": cpu_escapes,
		"humanCatches": human_catches,
		"cpuCatches": cpu_catches,
		"missedGrabs": missed_grabs,
		"fakeGrabs": fake_grabs,
		"avgPickupSeconds": snappedf(avg_pickup_sec, 0.01),
		"activeGameplaySeconds": snappedf(float(active_ticks) * GameConfig.FIXED_DT, 0.01),
		"waitingSeconds": snappedf(float(waiting_ticks) * GameConfig.FIXED_DT, 0.01),
	}


func save_local_report() -> bool:
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	return true
