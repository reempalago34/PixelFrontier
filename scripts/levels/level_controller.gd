extends Node2D

@export_range(0, 4) var level_index: int = 0
@export var level_name: String = "Bosque Ancestral"
@export_range(0.2, 2.0) var gravity_scale: float = 1.0

signal level_ready(level_index: int, display_name: String)

func _ready() -> void:
	level_ready.emit(level_index, level_name)

func get_spawn(player_id: int) -> Vector2:
	return $Spawns/SpawnP1.global_position if player_id == 1 else $Spawns/SpawnP2.global_position
