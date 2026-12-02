extends CharacterBody2D

signal shot_requested(origin: Vector2, target: Node2D)

@export var health := 36
@export var patrol_speed := 58.0
@export var fire_interval := 1.8

var patrol_direction := -1.0
var fire_timer := 0.0
var home_y := 300.0
var phase := 0.0

func _physics_process(delta: float) -> void:
	phase += delta * 2.0
	position.y = home_y + sin(phase) * 28.0
	position.x += patrol_direction * patrol_speed * delta
	fire_timer -= delta
	if fire_timer <= 0.0:
		fire_timer = fire_interval
		var players := get_tree().get_nodes_in_group("players")
		if not players.is_empty():
			var target: Node2D = players[0]
			shot_requested.emit(global_position, target)

func apply_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		queue_free()

func _draw() -> void:
	draw_rect(Rect2(-18, -9, 36, 18), Color("553880"))
	draw_circle(Vector2.ZERO, 5.0, Color("ff435c"))
