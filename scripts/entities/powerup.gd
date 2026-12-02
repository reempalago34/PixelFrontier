extends Area2D

signal collected(powerup: Area2D, collector: Node2D)

enum Kind { SHOTGUN, RAPID, MEDKIT }
@export var kind: Kind = Kind.SHOTGUN

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("apply_powerup"):
		body.apply_powerup(kind)
		collected.emit(self, body)
		queue_free()
	elif body.has_method("heal") and kind == Kind.MEDKIT:
		body.heal(35)
		collected.emit(self, body)
		queue_free()

func _draw() -> void:
	draw_rect(Rect2(-13, -13, 26, 26), Color("ffc857"))
	draw_rect(Rect2(-9, -9, 18, 18), Color("7d542e"))
	var mark := "+" if kind == Kind.MEDKIT else ("R" if kind == Kind.RAPID else "S")
	draw_string(ThemeDB.fallback_font, Vector2(-5, 5), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
