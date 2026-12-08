extends Control

const DESIGN := Vector2(540, 960)
const PATH := [Vector2(270, 150), Vector2(270, 290), Vector2(120, 390), Vector2(120, 540), Vector2(410, 650), Vector2(410, 760)]
const SLOTS := [Vector2(105, 270), Vector2(425, 300), Vector2(75, 475), Vector2(455, 520), Vector2(255, 610), Vector2(105, 700), Vector2(455, 700)]
const COLORS := {"PULSE": Color("#00dfff"), "CRYO": Color("#78dfff"), "PLASMA": Color("#a35cff")}
const COSTS := {"PULSE": 100, "CRYO": 150, "PLASMA": 180}

var state := "menu"
var paused := false
var credits := 260
var core_hp := 100.0
var wave := 0
var wave_running := false
var selected := "PULSE"
var towers: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var spawn_left := 0
var spawn_timer := 0.0
var clock := 0.0
var kills := 0
var banner := "DEFEND THE LAST LIGHT"
var banner_time := 3.0

func _ready() -> void:
	get_viewport().content_scale_size = Vector2i(540, 960)
	set_process(true)
	set_process_input(true)

func _process(delta: float) -> void:
	clock += delta
	banner_time = maxf(0.0, banner_time - delta)
	if state == "battle" and not paused:
		_tick(delta)
	queue_redraw()

func _tick(delta: float) -> void:
	if spawn_left > 0:
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			_spawn_enemy()
			spawn_left -= 1
			spawn_timer = maxf(0.45, 1.1 - wave * 0.04)
	for enemy in enemies:
		if enemy.hp <= 0.0:
			continue
		enemy.progress += enemy.speed * delta * (0.55 if enemy.slow > 0.0 else 1.0)
		enemy.slow = maxf(0.0, enemy.slow - delta)
		if enemy.progress >= _path_length():
			core_hp -= enemy.damage
			enemy.hp = 0.0
	for tower in towers:
		tower.cooldown -= delta
		if tower.cooldown <= 0.0:
			var target = _target_for(tower)
			if target != null:
				shots.append({"from": tower.pos, "target": target, "damage": tower.damage, "color": tower.color, "ttl": 0.18})
				tower.cooldown = tower.rate
	for shot in shots:
		shot.ttl -= delta
		if shot.ttl <= 0.0 and shot.target.hp > 0.0:
			shot.target.hp -= shot.damage
			if shot.color == COLORS.CRYO:
				shot.target.slow = 1.2
			if shot.target.hp <= 0.0:
				credits += shot.target.reward
				kills += 1
	enemies = enemies.filter(func(e): return e.hp > 0.0)
	shots = shots.filter(func(s): return s.ttl > 0.0)
	if core_hp <= 0.0:
		state = "game_over"
		paused = false
	elif wave_running and spawn_left == 0 and enemies.is_empty():
		wave_running = false
		if wave >= 10:
			state = "victory"
		else:
			credits += 65 + wave * 8
			banner = "WAVE CLEARED  +%d CREDITS" % (65 + wave * 8)
			banner_time = 2.5

func _path_length() -> float:
	var total := 0.0
	for i in range(PATH.size() - 1):
		total += PATH[i].distance_to(PATH[i + 1])
	return total

func _path_pos(distance: float) -> Vector2:
	var d := distance
	for i in range(PATH.size() - 1):
		var segment_length: float = PATH[i].distance_to(PATH[i + 1])
		if d <= segment_length:
			return PATH[i].lerp(PATH[i + 1], d / segment_length)
		d -= segment_length
	return PATH[-1]

func _spawn_enemy() -> void:
	var boss := wave == 10
	var hp := 35.0 + wave * 12.0
	var speed := 72.0 + wave * 2.5
	if boss:
		hp = 1150.0
		speed = 42.0
	enemies.append({"progress": 0.0, "hp": hp, "max_hp": hp, "speed": speed, "reward": 18 + wave * 2, "damage": 24.0 if boss else 8.0, "slow": 0.0, "boss": boss})

func _target_for(tower: Dictionary):
	var best = null
	var furthest := -1.0
	for enemy in enemies:
		if enemy.hp <= 0.0:
			continue
		if tower.pos.distance_to(_path_pos(enemy.progress)) <= tower.range and enemy.progress > furthest:
			best = enemy
			furthest = enemy.progress
	return best

func _start() -> void:
	state = "battle"
	paused = false
	credits = 260
	core_hp = 100.0
	wave = 0
	kills = 0
	towers.clear()
	enemies.clear()
	shots.clear()
	spawn_left = 0
	wave_running = false
	_build(SLOTS[0], "PULSE", true)
	_build(SLOTS[3], "PULSE", true)
	banner = "BUILD YOUR DEFENSES"
	banner_time = 3.0

func _build(pos: Vector2, kind: String, free := false) -> void:
	for tower in towers:
		if tower.pos.distance_to(pos) < 8.0:
			return
	var cost: int = COSTS[kind]
	if not free and credits < cost:
		banner = "NOT ENOUGH CREDITS"
		banner_time = 1.5
		return
	if not free:
		credits -= cost
	var damage := 13.0 if kind == "PULSE" else (7.0 if kind == "CRYO" else 35.0)
	var rate := 0.62 if kind == "PULSE" else (0.85 if kind == "CRYO" else 1.25)
	var radius := 155.0 if kind == "PULSE" else (145.0 if kind == "CRYO" else 175.0)
	towers.append({"pos": pos, "kind": kind, "damage": damage, "rate": rate, "range": radius, "cooldown": 0.2, "color": COLORS[kind]})

func _start_wave() -> void:
	if spawn_left > 0 or not enemies.is_empty() or wave >= 10:
		return
	wave += 1
	wave_running = true
	spawn_left = 1 if wave == 10 else 5 + wave * 2
	spawn_timer = 0.2
	banner = "BOSS INBOUND" if wave == 10 else "INCOMING WAVE %02d" % wave
	banner_time = 2.0

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_tap(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tap(event.position)

func _tap(raw: Vector2) -> void:
	var size := get_viewport_rect().size
	var scale_factor := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	var offset := (size - DESIGN * scale_factor) * 0.5
	var p := (raw - offset) / scale_factor
	if state == "menu" or state == "victory" or state == "game_over":
		if Rect2(80, 640, 380, 100).has_point(p):
			_start()
		return
	if Rect2(455, 25, 65, 65).has_point(p):
		paused = not paused
		return
	if paused:
		if Rect2(80, 455, 380, 80).has_point(p):
			paused = false
		elif Rect2(80, 555, 380, 80).has_point(p):
			_start()
		return
	if p.y >= 800.0 and p.y < 895.0:
		selected = "PULSE" if p.x < 180.0 else ("CRYO" if p.x < 355.0 else "PLASMA")
		return
	if Rect2(80, 900, 380, 55).has_point(p):
		_start_wave()
		return
	for slot in SLOTS:
		if p.distance_to(slot) <= 36.0:
			_build(slot, selected)
			return

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color("#050914"))
	for y in range(0, 960, 48):
		draw_line(Vector2(0, y), Vector2(540, y), Color(0.0, 0.35, 0.48, 0.18))
	for x in range(0, 540, 48):
		draw_line(Vector2(x, 0), Vector2(x, 960), Color(0.0, 0.35, 0.48, 0.18))
	for i in range(22):
		var p := Vector2(fposmod(i * 97.0 + clock * 7.0, 540.0), fposmod(i * 151.0 + clock * 9.0, 960.0))
		draw_circle(p, 1.5, Color(0.0, 0.85, 1.0, 0.35))
	if state == "menu":
		_text("NEXUS DEFENSE SYSTEM", 80, 16, Color("#8199b5"), HORIZONTAL_ALIGNMENT_CENTER, 540)
		_text("NEON", 260, 72, Color("#e7f7ff"), HORIZONTAL_ALIGNMENT_CENTER, 540)
		_text("SIEGE", 335, 72, Color("#00dfff"), HORIZONTAL_ALIGNMENT_CENTER, 540)
		_core(Vector2(270, 500))
		_button(Rect2(80, 640, 380, 100), "START", Color("#00dfff"))
		_text("TOWER DEFENSE  •  MOBILE WEB", 800, 14, Color("#8199b5"), HORIZONTAL_ALIGNMENT_CENTER, 540)
	elif state == "battle":
		_draw_battle()
	elif state == "victory" or state == "game_over":
		_text("MISSION COMPLETE" if state == "victory" else "CORE BREACHED", 340, 34, Color("#00ffa3") if state == "victory" else Color("#ff416d"), HORIZONTAL_ALIGNMENT_CENTER, 540)
		_core(Vector2(270, 475))
		_text("WAVES %d / 10     HOSTILES %d" % [wave, kills], 590, 18, Color("#e7f7ff"), HORIZONTAL_ALIGNMENT_CENTER, 540)
		_button(Rect2(80, 640, 380, 100), "PLAY AGAIN", Color("#00dfff"))

func _draw_battle() -> void:
	draw_rect(Rect2(0, 0, 540, 120), Color("#081426"))
	_text("WAVE %02d" % wave, 48, 22, Color("#00dfff"), HORIZONTAL_ALIGNMENT_LEFT, 160)
	_text("CREDITS  %d" % credits, 48, 22, Color("#ffc857"), HORIZONTAL_ALIGNMENT_CENTER, 540)
	_text("CORE  %d%%" % int(maxf(0.0, core_hp)), 88, 16, Color("#00ffa3"), HORIZONTAL_ALIGNMENT_CENTER, 540)
	draw_rect(Rect2(458, 28, 54, 54), Color("#122c42"), true)
	_text("Ⅱ", 67, 28, Color("#00dfff"), HORIZONTAL_ALIGNMENT_CENTER, 540)
	for i in range(PATH.size() - 1):
		draw_line(PATH[i], PATH[i + 1], Color("#12344a"), 34.0, true)
		draw_line(PATH[i], PATH[i + 1], Color("#00dfff"), 2.0, true)
	for slot in SLOTS:
		var occupied := false
		for tower in towers:
			if tower.pos.distance_to(slot) < 5.0:
				occupied = true
		if not occupied:
			draw_circle(slot, 28, Color(0.0, 0.85, 1.0, 0.08))
			draw_arc(slot, 28, 0, TAU, 32, Color("#00dfff"), 2.0)
	for tower in towers:
		draw_circle(tower.pos, 20, Color(0.0, 0.85, 1.0, 0.12))
		draw_circle(tower.pos, 12, tower.color)
		draw_arc(tower.pos, 18, 0, TAU, 32, Color("#e7f7ff"), 2.0)
	for enemy in enemies:
		var p := _path_pos(enemy.progress)
		var c := Color("#ff416d") if enemy.boss else Color("#ff8a4c")
		draw_circle(p, 15 if enemy.boss else 10, c)
		draw_rect(Rect2(p.x - 18, p.y - 25, 36, 4), Color("#44202b"))
		draw_rect(Rect2(p.x - 18, p.y - 25, 36.0 * enemy.hp / enemy.max_hp, 4), Color("#00ffa3"))
	for shot in shots:
		if shot.target.hp > 0.0:
			draw_line(shot.from, _path_pos(shot.target.progress), shot.color, 3.0)
	_core(Vector2(410, 760))
	draw_rect(Rect2(0, 790, 540, 170), Color("#081426"))
	_card(Rect2(20, 810, 155, 78), "PULSE", 100, COLORS.PULSE)
	_card(Rect2(192, 810, 155, 78), "CRYO", 150, COLORS.CRYO)
	_card(Rect2(365, 810, 155, 78), "PLASMA", 180, COLORS.PLASMA)
	_button(Rect2(80, 900, 380, 48), "START WAVE", Color("#00ffa3"))
	if banner_time > 0.0:
		_text(banner, 775, 14, Color("#e7f7ff"), HORIZONTAL_ALIGNMENT_CENTER, 540)
	if paused:
		draw_rect(Rect2(0, 0, 540, 960), Color(0.0, 0.02, 0.06, 0.82))
		_text("SYSTEM PAUSED", 370, 34, Color("#00dfff"), HORIZONTAL_ALIGNMENT_CENTER, 540)
		_button(Rect2(80, 455, 380, 80), "RESUME", Color("#00ffa3"))
		_button(Rect2(80, 555, 380, 80), "RESTART", Color("#a35cff"))

func _card(r: Rect2, label: String, cost: int, color: Color) -> void:
	draw_rect(r, Color("#10243a"))
	draw_rect(r, color if selected == label else Color("#29445c"), false, 2.0)
	draw_circle(Vector2(r.position.x + 24, r.position.y + 25), 8, color)
	_text(label, r.position.y + 30, 14, Color("#e7f7ff"), HORIZONTAL_ALIGNMENT_CENTER, r.position.x + r.size.x)
	_text("%d C" % cost, r.position.y + 58, 12, Color("#ffc857"), HORIZONTAL_ALIGNMENT_CENTER, r.position.x + r.size.x)

func _core(p: Vector2) -> void:
	draw_circle(p, 54.0 + sin(clock * 3.0) * 3.0, Color(0.0, 0.8, 1.0, 0.08))
	draw_arc(p, 40, clock * 0.4, clock * 0.4 + 4.8, 48, Color("#00dfff"), 3.0)
	draw_arc(p, 30, -clock * 0.6, -clock * 0.6 + 4.2, 48, Color("#a35cff"), 2.0)
	draw_circle(p, 18, Color("#00dfff"))
	draw_circle(p, 7, Color("#e7f7ff"))

func _button(r: Rect2, label: String, color: Color) -> void:
	draw_rect(r, Color(color.r, color.g, color.b, 0.12))
	draw_rect(r, color, false, 2.0)
	_text(label, r.position.y + r.size.y * 0.62, 22, Color("#e7f7ff"), HORIZONTAL_ALIGNMENT_CENTER, 540)

func _text(value: String, y: float, size: int, color: Color, align, width: float) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(0, y), value, align, width, size, color)
