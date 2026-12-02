extends Control

var blue_rounds := 0
var red_rounds := 0

func update_hud(score_blue: int, hp_blue: int, score_red: int, hp_red: int, round_number: int, seconds_left: int, weapon_blue: String, weapon_red: String) -> void:
	blue_rounds = score_blue
	red_rounds = score_red
	$Blue.text = "AZUL  %02d\n%s · %d HP" % [score_blue, weapon_blue, hp_blue]
	$Center.text = "RONDA %d / 5\n%02d:%02d" % [round_number, seconds_left / 60, seconds_left % 60]
	$Red.text = "%02d  ROJO\n%s · %d HP" % [score_red, weapon_red, hp_red]
	queue_redraw()

func _draw() -> void:
	for round_index in range(5):
		var blue_color := Color("45d6ff") if round_index < blue_rounds else Color("314553")
		var red_color := Color("ff5975") if round_index < red_rounds else Color("54353f")
		draw_rect(Rect2(20.0 + round_index * 15.0, 63.0, 11.0, 4.0), blue_color)
		draw_rect(Rect2(size.x - 31.0 - round_index * 15.0, 63.0, 11.0, 4.0), red_color)
