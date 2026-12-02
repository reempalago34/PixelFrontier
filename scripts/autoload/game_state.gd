extends Node

signal score_changed(player_id: int, new_score: int)
signal round_changed(round_index: int)

var scores: Array[int] = [0, 0]
var current_round: int = 0

func record_win(player_id: int) -> void:
	if player_id < 1 or player_id > 2:
		return
	scores[player_id - 1] += 1
	score_changed.emit(player_id, scores[player_id - 1])

func set_round(round_index: int) -> void:
	current_round = clampi(round_index, 0, 4)
	round_changed.emit(current_round)

func reset_match() -> void:
	scores = [0, 0]
	current_round = 0
	round_changed.emit(current_round)
	score_changed.emit(1, 0)
	score_changed.emit(2, 0)
