extends Area2D

@export var speed := 610.0
@export var damage := 12
var velocity := Vector2.RIGHT
var owner_id := 0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	global_position += velocity.normalized() * speed * delta

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("apply_damage"):
		body.apply_damage(damage)
	queue_free()

func _draw() -> void:
	draw_rect(Rect2(-5, -2, 11, 4), Color("52e8ff"))
