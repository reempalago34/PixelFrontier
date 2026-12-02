extends CharacterBody2D

signal health_changed(player_id: int, new_hp: int)
signal died(player_id: int)

@export_range(1, 2) var player_id: int = 1
@export var max_health: int = 100

var health: int
var move_speed := 260.0
var jump_speed := -550.0
var gravity := 850.0
var facing := 1.0

func _ready() -> void:
	health = max_health
	facing = 1.0 if player_id == 1 else -1.0
	add_to_group("players")

func _physics_process(delta: float) -> void:
	var left_key := KEY_A if player_id == 1 else KEY_LEFT
	var right_key := KEY_D if player_id == 1 else KEY_RIGHT
	var jump_key := KEY_W if player_id == 1 else KEY_UP
	var direction := float(int(Input.is_key_pressed(right_key)) - int(Input.is_key_pressed(left_key)))
	if direction != 0.0:
		facing = signf(direction)
	velocity.x = direction * move_speed
	if Input.is_key_pressed(jump_key) and is_on_floor():
		velocity.y = jump_speed
	if not is_on_floor():
		velocity.y += gravity * delta
	move_and_slide()

func apply_damage(amount: int) -> void:
	health = maxi(0, health - amount)
	health_changed.emit(player_id, health)
	if health == 0:
		died.emit(player_id)

func heal(amount: int) -> void:
	health = mini(max_health, health + amount)
	health_changed.emit(player_id, health)

func apply_powerup(kind: int) -> void:
	if kind == 2:
		heal(35)
	else:
		$WeaponTimer.start(12.0)

func _draw() -> void:
	var armor := Color("38c8ff") if player_id == 1 else Color("ff4965")
	var visor_x := 3.0 if facing > 0.0 else -9.0
	var arm_x := 8.0 if facing > 0.0 else -26.0
	var barrel_x := 21.0 if facing > 0.0 else -35.0
	draw_rect(Rect2(-8, -14, 18, 21), armor)
	draw_rect(Rect2(-8, -27, 17, 13), armor.darkened(0.18))
	draw_rect(Rect2(visor_x, -22, 12, 5), Color("ffe889") if player_id == 1 else Color("8efffb"))
	draw_rect(Rect2(arm_x, -11, 18, 5), armor)
	draw_rect(Rect2(barrel_x, -13, 14, 4), Color("bac9dc"))
