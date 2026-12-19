class_name InputProvider
extends RefCounted

## Abstract intent source for a single runner.
## Shared by local human input, computer bot FSM, replay players and future network clients.


func get_intent(_snapshot: MatchTypes.SimulationSnapshot, _my_side: int) -> MatchTypes.PlayerIntent:
	return MatchTypes.PlayerIntent.new()


func reset() -> void:
	pass


func clear_inputs() -> void:
	pass
