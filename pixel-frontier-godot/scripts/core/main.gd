extends Node2D

const W := 960.0
const H := 540.0
const FLOOR := 450.0
const ROUND_LENGTH := 2200.0
const LEVEL_SCENES := [
	preload("res://scenes/levels/level_1_forest.tscn"),
	preload("res://scenes/levels/level_2_cave.tscn"),
	preload("res://scenes/levels/level_3_city.tscn"),
	preload("res://scenes/levels/level_4_alien.tscn"),
	preload("res://scenes/levels/level_5_space.tscn")
]
const THEMES := [
	{"name":"BOSQUE ANCESTRAL", "sky":Color("101d35"), "far":Color("172d40"), "near":Color("214735"), "ground":Color("385b38"), "accent":Color("a4e26c"), "stars":false},
	{"name":"CUEVA CRISTALINA", "sky":Color("17122d"), "far":Color("33204a"), "near":Color("4a285c"), "ground":Color("39324c"), "accent":Color("ef79e8"), "stars":false},
	{"name":"CIUDAD FUTURISTA", "sky":Color("10162e"), "far":Color("1d2850"), "near":Color("28365c"), "ground":Color("333c54"), "accent":Color("36eaff"), "stars":false},
	{"name":"PLANETA DESCONOCIDO", "sky":Color("321e35"), "far":Color("542d48"), "near":Color("623e49"), "ground":Color("554341"), "accent":Color("ff9a48"), "stars":false},
	{"name":"ESTACIÓN ORBITAL", "sky":Color("080d21"), "far":Color("171d3b"), "near":Color("222945"), "ground":Color("394050"), "accent":Color("70dfff"), "stars":true}
]

var round_no := 0
var score := [0, 0]
var health := [100.0, 100.0]
var player_x := [200.0, 380.0]
var player_y := [FLOOR, FLOOR]
var player_vy := [0.0, 0.0]
var player_grounded := [true, true]
var facing := [1.0, -1.0]
var muzzle_flash := [0.0, 0.0]
var weapon := ["BLASTER", "BLASTER"]
var weapon_time := [0.0, 0.0]
var shot_cooldown := [0.0, 0.0]
var invincible := [0.0, 0.0]
var bullets: Array[Dictionary] = []
var drones: Array[Dictionary] = []
var crates: Array[Dictionary] = []
var world_scroll := 0.0
var time_left := 90.0
var round_pause := 0.0
var round_winner := 0
var game_over := false
var intro := true
var touch := {"p1_left":false,"p1_right":false,"p1_jump":false,"p1_fire":false,"p2_left":false,"p2_right":false,"p2_jump":false,"p2_fire":false}
var drone_spawn := 2.0
var crate_spawn := 7.0
var elapsed := 0.0

func _ready() -> void:
	get_window().title = "Pixel Frontier — Duelo Galáctico"
	GameState.reset_match()
	start_round(0)
	intro = true

func start_round(n: int) -> void:
	round_no = n
	world_scroll = 0.0
	GameState.set_round(n)
	var level_container: Node2D = $LevelContainer
	for child in level_container.get_children():
		child.queue_free()
	level_container.add_child(LEVEL_SCENES[n].instantiate())
	health = [100.0, 100.0]
	player_x = [world_scroll + 150.0, world_scroll + W - 150.0]
	player_y = [FLOOR, FLOOR]
	player_vy = [0.0, 0.0]
	player_grounded = [true, true]
	facing = [1.0, -1.0]
	muzzle_flash = [0.0, 0.0]
	bullets.clear()
	drones.clear()
	crates.clear()
	weapon = ["BLASTER", "BLASTER"]
	weapon_time = [0.0, 0.0]
	time_left = 90.0
	drone_spawn = 1.5
	crate_spawn = 5.0
	intro = false
	game_over = false
	round_pause = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	elapsed += dt
	if intro or game_over:
		queue_redraw()
		return
	if round_pause > 0.0:
		round_pause -= dt
		if round_pause <= 0.0:
			if round_no >= 4:
				game_over = true
			else:
				start_round(round_no + 1)
		queue_redraw()
		return
	world_scroll += 23.0 * dt
	time_left -= dt
	for p in range(2):
		shot_cooldown[p] = maxf(0.0, shot_cooldown[p] - dt)
		muzzle_flash[p] = maxf(0.0, muzzle_flash[p] - dt)
		invincible[p] = maxf(0.0, invincible[p] - dt)
		weapon_time[p] = maxf(0.0, weapon_time[p] - dt)
		if weapon_time[p] == 0.0:
			weapon[p] = "BLASTER"
		var left := Input.is_key_pressed(KEY_A) if p == 0 else Input.is_key_pressed(KEY_LEFT)
		var right := Input.is_key_pressed(KEY_D) if p == 0 else Input.is_key_pressed(KEY_RIGHT)
		var jump := Input.is_key_pressed(KEY_W) if p == 0 else Input.is_key_pressed(KEY_UP)
		var fire := Input.is_key_pressed(KEY_SPACE) if p == 0 else Input.is_key_pressed(KEY_ENTER)
		left = left or touch["p1_left" if p == 0 else "p2_left"]
		right = right or touch["p1_right" if p == 0 else "p2_right"]
		jump = jump or touch["p1_jump" if p == 0 else "p2_jump"]
		fire = fire or touch["p1_fire" if p == 0 else "p2_fire"]
		var move := float(int(right) - int(left))
		if move != 0.0: facing[p] = signf(move)
		player_x[p] = clampf(player_x[p] + (move * 260.0 + 23.0) * dt, world_scroll + 42.0, world_scroll + ROUND_LENGTH - 40.0)
		if jump and player_grounded[p]:
			player_vy[p] = -550.0 if round_no < 3 else -430.0
			player_grounded[p] = false
		var previous_y: float = player_y[p]
		player_vy[p] += 850.0 * _active_gravity_scale() * dt
		player_y[p] += player_vy[p] * dt
		var landed := false
		if player_vy[p] > 0.0:
			var first_platform: int = int(floor((player_x[p] - 175.0) / 250.0)) - 1
			for platform_i in range(first_platform, first_platform + 3):
				var platform: Dictionary = _platform_data(platform_i)
				if player_x[p] >= platform.x and player_x[p] <= platform.x + platform.width and previous_y <= platform.y and player_y[p] >= platform.y:
					player_y[p] = platform.y
					player_vy[p] = 0.0
					landed = true
					break
		if not landed and player_y[p] > FLOOR:
			player_y[p] = FLOOR
			player_vy[p] = 0.0
			landed = true
		player_grounded[p] = landed
		if fire and shot_cooldown[p] <= 0.0:
			fire_weapon(p)
			muzzle_flash[p] = 0.09
			shot_cooldown[p] = 0.32 if weapon[p] == "BLASTER" else 0.18

	_update_bullets(dt)
	_update_drones(dt)
	_update_crates(dt)
	if time_left <= 0.0:
		var winner := 0 if health[0] >= health[1] else 1
		finish_round(winner)
	elif health[0] <= 0.0:
		finish_round(1)
	elif health[1] <= 0.0:
		finish_round(0)
	if player_x[0] - world_scroll > ROUND_LENGTH - 150.0 and player_x[1] - world_scroll > ROUND_LENGTH - 150.0:
		finish_round(0 if health[0] >= health[1] else 1)
	queue_redraw()

func fire_weapon(p: int) -> void:
	var direction: float = facing[p]
	var power: String = weapon[p]
	var spread := [-7.0, 0.0, 7.0] if power == "SHOTGUN" else [0.0]
	for offset in spread:
		bullets.append({"x":player_x[p] + direction * 35.0,"y":player_y[p] - 33.0 + offset,"vx":direction * 610.0,"vy":0.0,"owner":p,"damage":17.0 if power == "SHOTGUN" else 12.0,"life":2.6,"enemy":false})

func _platform_data(index: int) -> Dictionary:
	return {"x":175.0 + float(index * 250), "y":330.0 if index % 2 == 0 else 285.0, "width":118.0}

func _update_bullets(dt: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		b.x += b.vx * dt
		b.y += b.vy * dt
		b.life -= dt
		var remove: bool = b.life <= 0.0 or b.y < 40.0 or b.y > H + 100.0
		if not remove and b.enemy:
			for p in range(2):
				if absf(b.x - player_x[p]) < 20.0 and absf(b.y - (player_y[p] - 24.0)) < 28.0 and invincible[p] <= 0.0:
					health[p] -= 12.0
					invincible[p] = 0.65
					remove = true
					break
		elif not remove:
			if absf(b.x - player_x[1 - b.owner]) < 23.0 and absf(b.y - (player_y[1 - b.owner] - 24.0)) < 29.0 and invincible[1 - b.owner] <= 0.0:
				health[1 - b.owner] -= b.damage
				invincible[1 - b.owner] = 0.42
				remove = true
			for j in range(drones.size() - 1, -1, -1):
				if j >= drones.size(): continue
				var d: Dictionary = drones[j]
				if absf(b.x - d.x) < 22.0 and absf(b.y - d.y) < 22.0:
					d.hp -= b.damage
					if d.hp <= 0.0: drones.remove_at(j)
					remove = true
					break
		if remove: bullets.remove_at(i)
		else: bullets[i] = b

func _update_drones(dt: float) -> void:
	drone_spawn -= dt
	if drone_spawn <= 0.0 and drones.size() < 4:
		drones.append({"x":world_scroll + 680.0 + randf_range(0.0, 250.0),"y":randf_range(245.0, 390.0),"base":randf_range(250.0, 380.0),"hp":36.0,"phase":randf() * TAU,"fire":randf_range(1.0, 2.2)})
		drone_spawn = randf_range(3.0, 5.0)
	for i in range(drones.size() - 1, -1, -1):
		var d: Dictionary = drones[i]
		d.phase += dt * 2.6
		d.y = d.base + sin(d.phase) * 36.0
		d.x -= 58.0 * dt
		d.fire -= dt
		if d.fire <= 0.0:
			var target: int = 0 if absf(d.x - player_x[0]) < absf(d.x - player_x[1]) else 1
			var dir: float = -1.0 if d.x > player_x[target] else 1.0
			bullets.append({"x":d.x,"y":d.y,"vx":dir * 320.0,"vy":randf_range(-55.0,55.0),"owner":-1,"damage":12.0,"life":3.0,"enemy":true})
			d.fire = randf_range(1.4, 2.3)
		if d.x < world_scroll - 70.0: drones.remove_at(i)
		else: drones[i] = d

func _update_crates(dt: float) -> void:
	crate_spawn -= dt
	if crate_spawn <= 0.0 and crates.size() < 2:
		var kinds := ["SHOTGUN", "RAPID", "MEDKIT"]
		crates.append({"x":world_scroll + 640.0 + randf_range(0.0, 260.0),"kind":kinds[randi() % kinds.size()],"bob":randf() * TAU})
		crate_spawn = randf_range(8.0, 12.0)
	for i in range(crates.size() - 1, -1, -1):
		var c: Dictionary = crates[i]
		c.bob += dt * 2.5
		var collected: bool = false
		for p in range(2):
			if absf(c.x - player_x[p]) < 26.0 and absf((FLOOR - 22.0 + sin(c.bob) * 5.0) - (player_y[p] - 24.0)) < 36.0:
				if c.kind == "MEDKIT":
					health[p] = minf(100.0, health[p] + 35.0)
				else:
					weapon[p] = c.kind
					weapon_time[p] = 12.0
				collected = true
				break
		if collected:
			crates.remove_at(i)
		else:
			crates[i] = c

func finish_round(winner: int) -> void:
	if round_pause > 0.0 or game_over: return
	round_winner = winner
	score[winner] += 1
	GameState.record_win(winner + 1)
	round_pause = 2.4

func _active_gravity_scale() -> float:
	var levels: Node = get_node_or_null("LevelContainer")
	if levels != null and not levels.get_children().is_empty():
		return float(levels.get_child(0).get("gravity_scale"))
	return 1.0

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if game_over: score = [0, 0]; GameState.reset_match(); start_round(0)
			else: intro = true
			return
		if intro and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
			intro = false
			return
		if game_over and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
			score = [0, 0]
			GameState.reset_match()
			world_scroll = 0.0
			start_round(0)
	if event is InputEventScreenTouch:
		if not event.pressed:
			for key in touch.keys(): touch[key] = false
		_set_touch(event.position, event.pressed)
	if event is InputEventScreenDrag:
		_set_touch(event.position, true)

func _set_touch(pos: Vector2, pressed: bool) -> void:
	var p: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * pos
	var keys := ["p1_left","p1_right","p1_jump","p1_fire","p2_left","p2_right","p2_jump","p2_fire"]
	var centers := [Vector2(48,492),Vector2(112,492),Vector2(184,492),Vector2(260,492),Vector2(700,492),Vector2(764,492),Vector2(836,492),Vector2(910,492)]
	for i in range(keys.size()):
		if p.distance_to(centers[i]) < 31.0: touch[keys[i]] = pressed

func _draw() -> void:
	var theme: Dictionary = THEMES[round_no]
	_draw_backdrop(theme)
	_draw_world(theme)
	_draw_hud(theme)
	if intro: _draw_intro()
	elif game_over: _draw_end()
	elif round_pause > 0.0: _draw_round_result()

func _draw_backdrop(theme: Dictionary) -> void:
	draw_rect(Rect2(0,0,W,H), theme.sky)
	if theme.stars:
		for i in range(90):
			var x: float = fposmod(float(i * 127) - world_scroll * (0.12 + float(i % 5) * 0.02), W)
			var y: float = float((i * 71) % 390)
			draw_rect(Rect2(x,y,2,2), Color(0.7,0.86,1.0,0.55 + 0.4 * sin(elapsed + i)))
	elif round_no == 0:
		draw_circle(Vector2(790,120),32,Color("d8dc9b"))
		draw_circle(Vector2(804,108),30,theme.sky)
	elif round_no == 3:
		draw_circle(Vector2(760,115),68,Color("e68156"))
		for i in range(4): draw_arc(Vector2(760,115),80+i*5,PI*1.05,PI*1.9,32,Color("ffb878"),2.0)
	for i in range(13):
		var x: float = fposmod(float(i * 151) - world_scroll * 0.16, W)
		var bh: float = 95.0 + float((i * 41) % 115)
		draw_rect(Rect2(x, FLOOR - bh - 22.0, 80.0, bh), theme.far)
		if round_no == 2 or round_no == 4:
			for j in range(4):
				draw_rect(Rect2(x + 12 + (j%2)*31, FLOOR - bh + j*23, 9, 7), theme.accent.darkened(0.2))
	for i in range(8):
		var x: float = fposmod(float(i * 193) - world_scroll * 0.38, W)
		if round_no == 0:
			draw_rect(Rect2(x+22, FLOOR-125, 18, 125), theme.near.darkened(0.12))
			for br in range(3): draw_circle(Vector2(x+30, FLOOR-100-br*28), 32.0-br*4, theme.near)
		elif round_no == 1:
			for j in range(4): draw_colored_polygon(PackedVector2Array([Vector2(x+j*19,FLOOR),Vector2(x+18+j*19,FLOOR),Vector2(x+9+j*19,FLOOR-70-j%2*34)]), theme.near)
		else:
			draw_rect(Rect2(x, FLOOR-72, 115, 72), theme.near)

func _draw_world(theme: Dictionary) -> void:
	# Ruins, crystals, conduits, alien rocks and station panels cycle with each arena.
	draw_rect(Rect2(0,FLOOR,W,H-FLOOR),theme.ground)
	draw_rect(Rect2(0,FLOOR,W,8),theme.accent)
	for i in range(26):
		var x: float = fposmod(float(i*83)-world_scroll,W)
		draw_rect(Rect2(x,FLOOR+18,42,4),theme.ground.lightened(0.13))
		if i%3==0: draw_rect(Rect2(x+12,FLOOR+37,3,3),theme.accent.darkened(0.3))
	# Platforms are tied to the scrolling world, so all five arenas use the same playable route.
	var first_platform: int = int(floor((world_scroll - 175.0) / 250.0)) - 1
	for i in range(first_platform, first_platform + 7):
		var platform: Dictionary = _platform_data(i)
		var sx: float = platform.x - world_scroll
		draw_rect(Rect2(sx,platform.y,platform.width,13),theme.ground.lightened(0.25))
		draw_rect(Rect2(sx,platform.y,platform.width,4),theme.accent)
	for i in range(crates.size()):
		var c: Dictionary = crates[i]; var x: float = c.x-world_scroll
		if x > -40 and x < W+40:
			draw_rect(Rect2(x-13,FLOOR-36+sin(c.bob)*5,26,26),Color("ffc857"))
			draw_rect(Rect2(x-9,FLOOR-32+sin(c.bob)*5,18,18),Color("7d542e"))
			var label := "S" if c.kind=="SHOTGUN" else ("R" if c.kind=="RAPID" else "+")
			draw_string(ThemeDB.fallback_font,Vector2(x-6,FLOOR-18+sin(c.bob)*5),label,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
	for i in range(drones.size()):
		var d: Dictionary = drones[i]; var p := Vector2(d.x-world_scroll,d.y)
		if p.x > -40 and p.x < W+40:
			draw_rect(Rect2(p.x-18,p.y-9,36,18),Color("553880"))
			draw_rect(Rect2(p.x-9,p.y-15,18,6),Color("7651a8"))
			draw_circle(p,5,Color("ff435c"))
			draw_rect(Rect2(p.x-15,p.y+12,30,3),Color("3a253f"))
			draw_rect(Rect2(p.x-15,p.y+12,30*d.hp/36.0,3),Color("ff5268"))
	for p in range(2): _draw_player(p,theme)
	for b in bullets:
		var pos := Vector2(b.x-world_scroll,b.y)
		if pos.x > -15 and pos.x < W+15:
			var c := Color("ff554c") if b.enemy else (Color("52e8ff") if b.owner==0 else Color("ff5574"))
			var direction := Vector2(b.vx,b.vy).normalized()
			draw_line(pos-direction*13.0,pos+direction*5.0,c,4.0,true)
			draw_circle(pos,2.5,Color.WHITE)

func _draw_player(p: int, theme: Dictionary) -> void:
	var x: float = player_x[p]-world_scroll
	# player_y stores the feet position; the sprite art extends 22 px below its origin.
	var y: float = player_y[p] - 22.0
	if x < -35 or x > W+35: return
	if invincible[p] > 0.0 and int(elapsed*16.0)%2==0: return
	var suit := Color("38c8ff") if p==0 else Color("ff4965")
	var dark := Color("17618b") if p==0 else Color("8c263d")
	var face := Color("ffe889") if p==0 else Color("8efffb")
	var direction: float = facing[p]
	# Chunky pixel commando: jet pack, boots, armored body, helmet, visor and blaster.
	draw_rect(Rect2(x-direction*17- (8.0 if direction < 0.0 else 0.0),y-21,8,18),dark)
	draw_rect(Rect2(x-direction*19- (5.0 if direction < 0.0 else 0.0),y-17,5,7),theme.accent)
	draw_rect(Rect2(x-8,y-14,18,21),suit)
	draw_rect(Rect2(x-10,y-27,17,15),dark)
	draw_rect(Rect2(x-8,y-27,17,12),suit)
	draw_rect(Rect2(x+(3.0 if direction > 0.0 else -9.0),y-22,12,5),face)
	draw_rect(Rect2(x-5,y+5,7,13),dark)
	draw_rect(Rect2(x+3,y+5,7,13),suit)
	draw_rect(Rect2(x-9,y+17,12,5),Color("242b3c"))
	draw_rect(Rect2(x+2,y+17,13,5),Color("242b3c"))
	var arm_x: float = x+8.0 if direction > 0.0 else x-26.0
	var barrel_x: float = x+21.0 if direction > 0.0 else x-35.0
	draw_rect(Rect2(arm_x,y-11,18,5),suit)
	draw_rect(Rect2(barrel_x,y-13,14,4),Color("bac9dc"))
	if muzzle_flash[p] > 0.0:
		var muzzle := Vector2(x+direction*36.0,y-11.0)
		draw_rect(Rect2(muzzle.x-4.0,muzzle.y-4.0,8.0,8.0),Color("fff59a"))
	if player_y[p] < FLOOR-4:
		draw_colored_polygon(PackedVector2Array([Vector2(x-direction*14,y-4),Vector2(x-direction*20,y+7),Vector2(x-direction*12,y+3)]),Color("ff8f42"))
		draw_colored_polygon(PackedVector2Array([Vector2(x-direction*13,y-1),Vector2(x-direction*16,y+5),Vector2(x-direction*12,y+2)]),Color("ffe777"))
	draw_string(ThemeDB.fallback_font,Vector2(x-10,y-38),"P1" if p==0 else "P2",HORIZONTAL_ALIGNMENT_LEFT,-1,12,suit)

func _draw_hud(theme: Dictionary) -> void:
	var hud: Control = get_node_or_null("UI/HUD")
	if hud != null:
		hud.call("update_hud", score[0], int(health[0]), score[1], int(health[1]), round_no + 1, int(time_left), weapon[0], weapon[1])
	draw_string(ThemeDB.fallback_font,Vector2(W/2,95),theme.name,HORIZONTAL_ALIGNMENT_CENTER,-1,13,theme.accent)
	# Compact touch controls for tablets and phones.
	for i in range(8):
		var labels := ["◀","▶","↑","F","◀","▶","↑","F"]
		var centers := [Vector2(48,492),Vector2(112,492),Vector2(184,492),Vector2(260,492),Vector2(700,492),Vector2(764,492),Vector2(836,492),Vector2(910,492)]
		var active: bool = touch[["p1_left","p1_right","p1_jump","p1_fire","p2_left","p2_right","p2_jump","p2_fire"][i]]
		var tint := Color("39c8f0") if i<4 else Color("ff536e")
		draw_circle(centers[i],24,Color(tint,0.75 if active else 0.3))
		draw_arc(centers[i],25,0,TAU,20,tint,2)
		draw_string(ThemeDB.fallback_font,centers[i]+Vector2(-7,6),labels[i],HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)

func _draw_intro() -> void:
	draw_rect(Rect2(100,118,760,315),Color(0.025,0.035,0.08,0.94))
	draw_rect(Rect2(100,118,760,4),Color("52deff"))
	draw_string(ThemeDB.fallback_font,Vector2(W/2,170),"PIXEL FRONTIER",HORIZONTAL_ALIGNMENT_CENTER,-1,38,Color("67e7ff"))
	draw_string(ThemeDB.fallback_font,Vector2(W/2,207),"DUELO GALÁCTICO  ·  2 JUGADORES",HORIZONTAL_ALIGNMENT_CENTER,-1,18,Color.WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(170,260),"AZUL: A/D mover · W saltar · ESPACIO disparar hacia donde mira",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("65dfff"))
	draw_string(ThemeDB.fallback_font,Vector2(170,292),"ROJO: ←/→ mover · ↑ saltar · ENTER disparar hacia donde mira",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("ff7186"))
	draw_string(ThemeDB.fallback_font,Vector2(170,333),"Recoge S (triple), R (ráfaga) y + (botiquín).",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("f5e5c2"))
	draw_string(ThemeDB.fallback_font,Vector2(170,358),"Supera 5 arenas: bosque, cueva, neón, planeta y órbita.",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("f5e5c2"))
	draw_string(ThemeDB.fallback_font,Vector2(W/2,397),"PULSA ESPACIO O ENTER PARA JUGAR",HORIZONTAL_ALIGNMENT_CENTER,-1,19,Color("ffd565"))

func _draw_round_result() -> void:
	draw_rect(Rect2(330,112,300,76),Color(0.025,0.035,0.08,0.94))
	draw_rect(Rect2(330,112,300,3),Color("ffd565"))
	draw_string(ThemeDB.fallback_font,Vector2(W/2,145),"RONDA %d · %s" % [round_no+1,"AZUL" if round_winner==0 else "ROJO"],HORIZONTAL_ALIGNMENT_CENTER,-1,19,Color("ffe078"))
	draw_string(ThemeDB.fallback_font,Vector2(W/2,173),"AZUL  %d  —  %d  ROJO" % [score[0],score[1]],HORIZONTAL_ALIGNMENT_CENTER,-1,15,Color.WHITE)

func _draw_end() -> void:
	draw_rect(Rect2(220,175,520,200),Color(0.025,0.035,0.08,0.96))
	draw_rect(Rect2(220,175,520,4),Color("ffd565"))
	var winner := "EMPATE" if score[0]==score[1] else ("¡GANA AZUL!" if score[0]>score[1] else "¡GANA ROJO!")
	draw_string(ThemeDB.fallback_font,Vector2(W/2,242),"CAMPEÓN DE LA FRONTERA",HORIZONTAL_ALIGNMENT_CENTER,-1,25,Color("ffd565"))
	draw_string(ThemeDB.fallback_font,Vector2(W/2,291),winner,HORIZONTAL_ALIGNMENT_CENTER,-1,32,Color("ffffff"))
	draw_string(ThemeDB.fallback_font,Vector2(W/2,335),"Marcador final  %d  —  %d    ·    ENTER para revancha" % [score[0],score[1]],HORIZONTAL_ALIGNMENT_CENTER,-1,16,Color("cbd8e6"))
