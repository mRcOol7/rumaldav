class_name ReplayLog
extends RefCounted

## RD-05: Deterministic replay recorder & verifier.
## Captures initial match config + per-tick input intents so any round can be replayed
## tick-for-tick and verified to produce the exact same winner, reason and finish tick.

var round_ticks := GameConfig.ROUND_MAX_TICKS
var round_number: int = 1
var left_participant_id: String = "aarav"
var right_participant_id: String = "kavya"
var preset_name: String = "phase2_tuned"
var seed_value: int = 0
var frames: Array = []  # Array of [left_compact_array, right_compact_array]
var expected_result: Dictionary = {}


func reset(p_round: int, left_id: String, right_id: String, p_preset: String = "phase2_tuned", p_seed: int = 0, limit: int = GameConfig.ROUND_MAX_TICKS) -> void:
	round_ticks = limit
	round_number = p_round
	left_participant_id = left_id
	right_participant_id = right_id
	preset_name = p_preset
	seed_value = p_seed
	frames.clear()
	expected_result = {}


func record_tick(left_intent: MatchTypes.PlayerIntent, right_intent: MatchTypes.PlayerIntent) -> void:
	var l_arr: Array = left_intent.to_compact_array() if left_intent != null else [0.0, 0.0, 0, 0]
	var r_arr: Array = right_intent.to_compact_array() if right_intent != null else [0.0, 0.0, 0, 0]
	frames.append([l_arr, r_arr])


func finalize(result: MatchTypes.RoundResult) -> void:
	if result != null:
		expected_result = result.to_dict()


func to_dict() -> Dictionary:
	return {
		"roundNumber": round_number,
		"roundTicks": round_ticks,
		"leftParticipantId": left_participant_id,
		"rightParticipantId": right_participant_id,
		"presetName": preset_name,
		"seed": seed_value,
		"expectedResult": expected_result,
		"frames": frames,
	}


static func from_dict(d: Dictionary) -> ReplayLog:
	var log := ReplayLog.new()
	log.round_number = int(d.get("roundNumber", 1))
	log.left_participant_id = str(d.get("leftParticipantId", "aarav"))
	log.right_participant_id = str(d.get("rightParticipantId", "kavya"))
	log.preset_name = str(d.get("presetName", "phase2_tuned"))
	log.round_ticks = int(d.get("roundTicks", GameConfig.ROUND_MAX_TICKS))
	log.seed_value = int(d.get("seed", 0))
	log.expected_result = d.get("expectedResult", {})
	log.frames = d.get("frames", [])
	return log


## Re-simulates the recorded frames against the given TuningConfig and checks exact match.
func verify(tuning: GameConfig.TuningConfig) -> Dictionary:
	var sim := RoundSimulation.new(tuning)
	sim.round_ticks = round_ticks
	sim.reset(round_number, left_participant_id, right_participant_id)
	var actual: MatchTypes.RoundResult = null
	for pair in frames:
		if pair is Array and pair.size() == 2:
			var li := MatchTypes.PlayerIntent.from_compact_array(pair[0])
			var ri := MatchTypes.PlayerIntent.from_compact_array(pair[1])
			actual = sim.step(li, ri)
			if actual != null:
				break
	if actual == null:
		return {"ok": false, "error": "Replay did not finish round", "expected": expected_result, "actual": {}}
	var actual_dict: Dictionary = actual.to_dict()
	var ok: bool = (
		actual_dict.get("winningSide") == expected_result.get("winningSide")
		and actual_dict.get("reason") == expected_result.get("reason")
		and int(actual_dict.get("simulationTick", -1)) == int(expected_result.get("simulationTick", -2))
	)
	return {"ok": ok, "expected": expected_result, "actual": actual_dict}
