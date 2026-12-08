extends Control

const DESIGN := Vector2(540, 960)
const MAX_EFFECTS := 360
const MAP_PATHS := [
	[Vector2(270, 142), Vector2(270, 258), Vector2(128, 360), Vector2(128, 510), Vector2(410, 615), Vector2(410, 755)],
	[Vector2(270, 142), Vector2(270, 250), Vector2(405, 350), Vector2(405, 500), Vector2(140, 610), Vector2(140, 755)],
	[Vector2(270, 142), Vector2(130, 260), Vector2(130, 430), Vector2(410, 520), Vector2(410, 650), Vector2(410, 755)],
	[Vector2(270, 142), Vector2(420, 260), Vector2(420, 420), Vector2(120, 540), Vector2(120, 680), Vector2(410, 755)],
	[Vector2(270, 142), Vector2(270, 300), Vector2(120, 400), Vector2(120, 580), Vector2(410, 650), Vector2(410, 755)]
]
const MAP_NAMES := ["NEXUS CITY", "IRON DISTRICT", "VOID WASTELAND", "FROST SECTOR", "ORBITAL CORE"]
const MAP_ACCENTS := [Color("#32e6ff"), Color("#ff9b55"), Color("#c18aff"), Color("#7be8ff"), Color("#8bffbf")]
const SLOTS := [Vector2(100, 245), Vector2(430, 260), Vector2(65, 430), Vector2(205, 555), Vector2(475, 545), Vector2(300, 690), Vector2(105, 700), Vector2(485, 690)]
const TOWER_ORDER := ["PULSE", "CRYO", "PLASMA", "RAIL", "TESLA", "ARTILLERY", "SINGULARITY", "DRONE"]
const CATALOG = preload("res://scripts/data/catalog.gd")
const SAVES = preload("res://scripts/systems/save_manager.gd")
const AUDIO_SCRIPT = preload("res://scripts/systems/audio_director.gd")
const ARENA_SCRIPT = preload("res://scripts/visuals/arena_3d.gd")
const ENEMY_ATLAS: Texture2D = preload("res://assets/sprites/enemy_atlas.svg")
const BOSS_ATLAS: Texture2D = preload("res://assets/sprites/boss_atlas.svg")
const TOWER_ATLAS: Texture2D = preload("res://assets/sprites/tower_atlas.svg")
const ENEMY_ROWS := {"RUNNER": 0, "CRAWLER": 1, "BRUTE": 2, "PHANTOM": 3, "WRAITH": 4, "LEECH": 5, "SPLITTER": 6, "SHIELDBEARER": 7, "FRAGMENT": 8}
const BOSS_ROWS := {"HARVESTER": 0, "IRON_DEVOURER": 1, "NULL_EMPRESS": 2, "FROST_COLOSSUS": 3, "VOID_TITAN": 4}
const BG := Color("#050a16")
const PANEL := Color("#0b192b")
const CYAN := Color("#32e6ff")
const WHITE := Color("#eaf8ff")
const GOLD := Color("#ffcf70")

var state := "menu"
var mode := "CAMPAIGN"
var paused := false
var credits := 420
var core_hp := 100.0
var wave := 0
var wave_running := false
var selected_tower := "PULSE"
var selected_unit: Dictionary = {}
var towers: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var projectile_pool: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var effect_pool: Array[Dictionary] = []
var spawn_queue: Array[String] = []
var spawn_timer := 0.0
var clock := 0.0
var kills := 0
var best_wave := 0
var total_kills := 0
var runs_played := 0
var bosses_defeated := 0
var audio_director: Node
var hazard_timer := 8.0
var active_hazard: Dictionary = {}
var wave_core_hp_start := 100.0
var banner := "DEFEND THE LAST LIGHT"
var banner_time := 3.0
var boss_intro := 0.0
var boss_name := ""
var boss_defeat_flash := 0.0
var speed_scale := 1.0
var core_flash := 0.0
var selected_slot := -1
var last_shot_angle := 0.0
var next_visual_id := 1
var emp_cooldown := 0.0
var strike_cooldown := 0.0
var overclock_cooldown := 0.0
var overclock_time := 0.0
var arena_viewport: SubViewport
var arena_renderer: Node3D

func _ready() -> void:
	get_viewport().content_scale_size = Vector2i(540, 960)
	var career: Dictionary = SAVES.load_data()
	best_wave = int(career.get("best_wave", 0))
	total_kills = int(career.get("total_kills", 0))
	runs_played = int(career.get("runs_played", 0))
	bosses_defeated = int(career.get("bosses_defeated", 0))
	audio_director = AUDIO_SCRIPT.new()
	add_child(audio_director)
	arena_viewport = SubViewport.new()
	arena_viewport.size = Vector2i(540, 960)
	arena_viewport.own_world_3d = true
	arena_viewport.transparent_bg = false
	arena_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(arena_viewport)
	arena_renderer = ARENA_SCRIPT.new()
	arena_viewport.add_child(arena_renderer)
	arena_renderer.initialize(self)
	set_process(true)
	set_process_input(true)

func _process(delta: float) -> void:
	clock += delta
	banner_time = maxf(0.0, banner_time - delta)
	boss_intro = maxf(0.0, boss_intro - delta)
	boss_defeat_flash = maxf(0.0, boss_defeat_flash - delta)
	core_flash = maxf(0.0, core_flash - delta)
	if state == "battle" and not paused:
		_tick(delta * speed_scale)
	for i in range(effects.size() - 1, -1, -1):
		var effect: Dictionary = effects[i]
		effect.time -= delta
		if effect.time <= 0.0:
			effects.remove_at(i)
			_recycle_effect(effect)
	queue_redraw()

func _tick(delta: float) -> void:
	emp_cooldown = maxf(0.0, emp_cooldown - delta)
	strike_cooldown = maxf(0.0, strike_cooldown - delta)
	overclock_cooldown = maxf(0.0, overclock_cooldown - delta)
	overclock_time = maxf(0.0, overclock_time - delta)
	if not spawn_queue.is_empty():
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			_spawn_enemy(spawn_queue.pop_front())
			spawn_timer = maxf(0.30, 0.86 - float(wave) * 0.012)
	_tick_hazard(delta)
	for enemy in enemies:
		if enemy.dead:
			enemy.death_time = maxf(0.0, float(enemy.get("death_time", 0.0)) - delta)
			continue
		enemy.anim += delta
		enemy.hit_flash = maxf(0.0, float(enemy.hit_flash) - delta)
		enemy.phase_flash = maxf(0.0, float(enemy.phase_flash) - delta)
		enemy.enter_time = maxf(0.0, float(enemy.get("enter_time", 0.0)) - delta)
		enemy.attack_flash = maxf(0.0, float(enemy.get("attack_flash", 0.0)) - delta)
		enemy.stagger = maxf(0.0, float(enemy.get("stagger", 0.0)) - delta)
		enemy.slow = maxf(0.0, enemy.slow - delta)
		enemy.stun = maxf(0.0, enemy.stun - delta)
		var move_factor := 0.0 if enemy.stun > 0.0 or enemy.stagger > 0.0 else (0.55 if enemy.slow > 0.0 else 1.0)
		if enemy.boss:
			_update_boss_phase(enemy)
			enemy.special -= delta
			if enemy.special <= 1.15 and enemy.telegraph <= 0.0:
				enemy.telegraph = 1.15
				_boss_telegraph(enemy)
			if enemy.telegraph > 0.0:
				enemy.telegraph = maxf(0.0, enemy.telegraph - delta)
				if enemy.telegraph <= 0.0:
					_boss_special(enemy)
					enemy.special = maxf(3.2, 7.0 - float(enemy.phase) * 0.8)
		if enemy.attacking:
			enemy.attack_timer -= delta
			if enemy.attack_timer <= 0.0:
				_damage_core(enemy.damage)
				enemy.dead = true
				enemy.death_time = 0.24
				_sfx("impact")
		else:
			enemy.progress += enemy.speed * move_factor * delta
			var attack_start := _path_length() - maxf(20.0, enemy.radius * 0.8)
			if enemy.progress >= attack_start:
				enemy.progress = attack_start
				enemy.attacking = true
				enemy.attack_timer = 0.42
				_sfx("warning")
	for tower in towers:
		var cooling_factor := 2.0 if overclock_time > 0.0 else 1.0
		tower.cooldown = maxf(0.0, tower.cooldown - delta * cooling_factor)
		tower.anim += delta
		tower.muzzle = maxf(0.0, tower.muzzle - delta)
		tower.recoil = maxf(0.0, float(tower.get("recoil", 0.0)) - delta)
		tower.disabled = maxf(0.0, tower.disabled - delta)
		if tower.disabled <= 0.0 and tower.cooldown <= 0.0:
			var target = _target_for(tower)
			if target != null:
				_fire(tower, target)
				var rate_boost := 1.75 if overclock_time > 0.0 else 1.0
				tower.cooldown = tower.rate / (1.0 + float(tower.level - 1) * 0.12) / rate_boost
				tower.cooldown_max = tower.cooldown
	for shot in projectiles:
		if shot.target.dead:
			shot.time = 0.0
			continue
		shot.time -= delta
		var target_pos: Vector2 = _path_pos(shot.target.progress)
		var direction: Vector2 = (target_pos - shot.pos).normalized()
		shot.pos += direction * shot.speed * delta
		if shot.pos.distance_to(target_pos) <= maxf(12.0, shot.speed * delta):
			_hit_target(shot)
			shot.time = 0.0
	for i in range(projectiles.size() - 1, -1, -1):
		var expired: Dictionary = projectiles[i]
		if expired.time <= 0.0:
			projectiles.remove_at(i)
			_recycle_projectile(expired)
	enemies = enemies.filter(func(e): return not e.dead or float(e.get("death_time", 0.0)) > 0.0)
	if core_hp <= 0.0:
		state = "game_over"
		paused = false
		best_wave = maxi(best_wave, wave)
		_save_progress()
	elif wave_running and spawn_queue.is_empty() and enemies.is_empty():
		wave_running = false
		credits += 70 + wave * 12
		if mode == "CAMPAIGN" and core_hp >= wave_core_hp_start:
			credits += 55
			banner = "PERFECT DEFENSE  //  +55 BONUS CREDITS"
		else:
			banner = "SECTOR CLEARED  +%d CREDITS" % (70 + wave * 12)
		banner_time = 2.5
		if mode == "CAMPAIGN" and wave >= 30:
			state = "victory"
		elif mode == "BOSS_RUSH" and wave >= 5:
			state = "victory"
		elif mode == "CHALLENGE" and wave >= 15:
			state = "victory"
		best_wave = maxi(best_wave, wave)
		_save_progress()

func _save_progress() -> void:
	SAVES.save_data({"best_wave": best_wave, "total_kills": total_kills + kills, "runs_played": runs_played, "bosses_defeated": bosses_defeated})
	total_kills += kills
	kills = 0


func _activate_ability(index: int) -> void:
	match index:
		0:
			if emp_cooldown > 0.0:
				return
			for enemy in enemies:
				if enemy.dead:
					continue
				enemy.stun = maxf(enemy.stun, 1.05 if enemy.boss else 2.25)
				enemy.hit_flash = 0.16
				_add_ring(_path_pos(enemy.progress), Color("#58eaff"), 8.0, 76.0, 0.62)
			emp_cooldown = 24.0
			banner = "EMP BURST // HOSTILES DISRUPTED"
			banner_time = 2.0
			_sfx("boss")
		1:
			if strike_cooldown > 0.0:
				return
			var anchor: Dictionary = {}
			for enemy in enemies:
				if not enemy.dead and (anchor.is_empty() or enemy.progress > anchor.progress):
					anchor = enemy
			if anchor.is_empty():
				banner = "ORBITAL STRIKE // NO HOSTILE TARGET"
				banner_time = 1.5
				return
			var center: Vector2 = _path_pos(anchor.progress)
			var defeated: Array[Dictionary] = []
			for enemy in enemies:
				if enemy.dead or _path_pos(enemy.progress).distance_to(center) > 148.0:
					continue
				var damage := 245.0 if not enemy.boss else 190.0
				damage *= (1.0 - float(enemy.armor)) * (0.72 if enemy.shield else 1.0)
				enemy.hp -= damage
				enemy.hit_flash = 0.22
				enemy.stagger = maxf(enemy.stagger, 0.24)
				if enemy.hp <= 0.0:
					defeated.append(enemy)
			for enemy in defeated:
				_kill_enemy(enemy)
			_add_ring(center, Color("#ffb36b"), 18.0, 210.0, 0.95)
			_add_effect(center, Color("#ffb36b"), 48, 0.9)
			strike_cooldown = 30.0
			banner = "ORBITAL STRIKE // IMPACT CONFIRMED"
			banner_time = 2.0
			_sfx("impact")
		2:
			if overclock_cooldown > 0.0:
				return
			overclock_time = 8.0
			overclock_cooldown = 34.0
			for tower in towers:
				_add_ring(tower.pos, tower.color, 8.0, 54.0, 0.55)
			banner = "OVERDRIVE // WEAPON SYSTEMS AT 175%"
			banner_time = 2.0
			_sfx("wave")

func _damage_core(amount: float) -> void:
	core_hp = maxf(0.0, core_hp - amount)
	core_flash = 0.65
	_add_effect(Vector2(410, 755), Color("#ff496f"), 18, 0.65)
	_sfx("impact")

func _map_index() -> int:
	if mode == "BOSS_RUSH":
		return clampi(wave - 1, 0, 4)
	return posmod(int(maxi(wave - 1, 0) / 6), MAP_PATHS.size())

func _map_path() -> Array:
	return MAP_PATHS[_map_index()]

func _path_length() -> float:
	var path: Array = _map_path()
	var total := 0.0
	for i in range(path.size() - 1):
		total += path[i].distance_to(path[i + 1])
	return total

func _path_pos(distance: float) -> Vector2:
	var path: Array = _map_path()
	var d := distance
	for i in range(path.size() - 1):
		var segment_length: float = path[i].distance_to(path[i + 1])
		if d <= segment_length:
			return path[i].lerp(path[i + 1], d / segment_length)
		d -= segment_length
	return path[-1]

func _spawn_enemy(kind: String) -> void:
	var data: Dictionary = CATALOG.BOSSES[kind] if CATALOG.BOSSES.has(kind) else CATALOG.ENEMIES[kind]
	var scale_hp := 1.0 + maxf(0.0, float(wave - 1)) * (0.045 if mode == "ENDLESS" else 0.018)
	if mode == "CHALLENGE":
		scale_hp *= 1.28
	var hp: float = float(data.hp) * scale_hp
	var boss := CATALOG.BOSSES.has(kind)
	enemies.append({
		"visual_id": next_visual_id, "kind": kind, "progress": 0.0, "hp": hp, "max_hp": hp,
		"speed": float(data.speed) * (1.0 + maxf(0.0, float(wave - 1)) * 0.004),
		"reward": int(data.reward), "damage": float(data.damage),
		"radius": float(data.radius), "color": Color(data.color),
		"armor": float(data.get("armor", 0.0)), "slow": 0.0, "stun": 0.0,
		"boss": boss, "phase": 1, "phase_flash": 0.0, "special": 5.0, "telegraph": 0.0, "anim": randf() * 5.0,
		"enter_time": 1.35 if boss else 0.0, "attack_flash": 0.0, "hit_flash": 0.0,
		"dead": false, "death_time": 0.0, "stagger": 0.0, "attacking": false, "attack_timer": 0.0, "stealth": bool(data.get("stealth", false)),
		"flying": bool(data.get("flying", false)), "split": bool(data.get("split", false)),
		"shield": bool(data.get("shield", false)), "split_done": false
	})
	next_visual_id += 1
	if boss:
		boss_name = kind
		boss_intro = 2.8
		_add_ring(_path_pos(0.0), _boss_accent(kind), 14.0, 112.0, 1.25)
		_add_effect(_path_pos(0.0), _boss_accent(kind), 34, 0.9)
		banner = "BOSS DETECTED  //  " + kind.replace("_", " ")
		banner_time = 3.0

func _target_for(tower: Dictionary):
	var best = null
	var furthest := -1.0
	for enemy in enemies:
		if enemy.dead:
			continue
		if enemy.stealth and tower.kind != "DRONE" and tower.kind != "TESLA":
			continue
		if tower.pos.distance_to(_path_pos(enemy.progress)) <= tower.range and enemy.progress > furthest:
			best = enemy
			furthest = enemy.progress
	return best

func _fire(tower: Dictionary, target: Dictionary) -> void:
	var target_pos := _path_pos(target.progress)
	tower.angle = tower.pos.angle_to_point(target_pos)
	var color: Color = tower.color
	_add_effect(tower.pos + Vector2.RIGHT.rotated(tower.angle) * 16.0, color, 9, 0.22)
	var speed: float = tower.projectile_speed
	var travel := maxf(0.08, tower.pos.distance_to(target_pos) / speed)
	var projectile := _take_projectile()
	projectile.merge({
		"visual_id": next_visual_id,
		"pos": tower.pos + Vector2.RIGHT.rotated(tower.angle) * 16.0,
		"target": target, "damage": tower.damage * (1.0 + float(tower.level - 1) * 0.35),
		"color": color, "speed": speed, "time": travel + 0.4,
		"splash": tower.splash, "slow": tower.slow, "chain": tower.chain,
		"pierce": tower.pierce, "kind": tower.kind
	})
	projectiles.append(projectile)
	next_visual_id += 1
	tower.muzzle = 0.12
	tower.recoil = 0.14
	_sfx("fire")

func _hit_target(shot: Dictionary) -> void:
	var target: Dictionary = shot.target
	var damage: float = shot.damage * (1.0 - float(target.armor))
	if target.shield:
		damage *= 0.72
	target.hp -= damage
	target.hit_flash = 0.16
	target.stagger = maxf(float(target.get("stagger", 0.0)), 0.07 if damage < 30.0 else 0.15)
	_sfx("hit")
	if shot.slow > 0.0:
		target.slow = maxf(target.slow, shot.slow)
	if shot.kind == "TESLA":
		target.stun = maxf(target.stun, 0.18)
	var collateral: Array[Dictionary] = []
	if shot.splash > 0.0:
		var center := _path_pos(target.progress)
		for other in enemies:
			if other == target or other.dead:
				continue
			if center.distance_to(_path_pos(other.progress)) <= shot.splash:
				other.hp -= damage * 0.48
				other.hit_flash = 0.12
				other.stagger = maxf(float(other.get("stagger", 0.0)), 0.06)
				if shot.slow > 0.0:
					other.slow = maxf(other.slow, shot.slow * 0.55)
				if other.hp <= 0.0:
					collateral.append(other)
	if shot.chain > 0:
		var chained := 0
		for other in enemies:
			if other == target or other.dead or chained >= shot.chain:
				continue
			if _path_pos(other.progress).distance_to(_path_pos(target.progress)) <= 105.0:
				other.hp -= damage * 0.62
				other.hit_flash = 0.12
				other.stagger = maxf(float(other.get("stagger", 0.0)), 0.06)
				_add_effect(_path_pos(other.progress), shot.color, 7, 0.22)
				if other.hp <= 0.0:
					collateral.append(other)
				chained += 1
	if shot.pierce > 0:
		var pierced := 0
		for other in enemies:
			if other == target or other.dead or pierced >= shot.pierce:
				continue
			if absf(other.progress - target.progress) <= 72.0:
				other.hp -= damage * 0.58
				other.hit_flash = 0.12
				other.stagger = maxf(float(other.get("stagger", 0.0)), 0.06)
				if other.hp <= 0.0:
					collateral.append(other)
				pierced += 1
	_add_effect(_path_pos(target.progress), shot.color, 13, 0.35)
	if target.hp <= 0.0:
		_kill_enemy(target)
	for defeated in collateral:
		_kill_enemy(defeated)

func _kill_enemy(enemy: Dictionary) -> void:
	if enemy.dead:
		return
	enemy.dead = true
	enemy.death_time = 0.38
	_sfx("death")
	credits += enemy.reward
	kills += 1
	_add_effect(_path_pos(enemy.progress), enemy.color, 30 if enemy.boss else 16, 0.72)
	_add_ring(_path_pos(enemy.progress), enemy.color, 18.0 if enemy.boss else 10.0, 92.0 if enemy.boss else 48.0, 0.48)
	if enemy.boss:
		bosses_defeated += 1
		var defeat_pos := _path_pos(enemy.progress)
		var boss_color := _boss_accent(enemy.kind)
		_add_ring(defeat_pos, boss_color, 26.0, 188.0, 0.92)
		_add_ring(defeat_pos, Color("#ffffff"), 8.0, 112.0, 0.62)
		_add_effect(defeat_pos, boss_color, 72, 1.15)
		boss_defeat_flash = 0.42
		boss_intro = 0.0
		banner = enemy.kind.replace("_", " ") + " // THREAT NEUTRALIZED"
		banner_time = 2.4
	if enemy.split and not enemy.split_done:
		enemy.split_done = true
		for i in range(2):
			var child := enemy.duplicate(true)
			child.kind = "FRAGMENT"
			child.boss = false
			child.hp = 34.0
			child.max_hp = 34.0
			child.speed = enemy.speed * 1.25
			child.radius = 7.0
			child.reward = 7
			child.progress = enemy.progress
			child.dead = false
			child.death_time = 0.0
			child.attacking = false
			child.attack_timer = 0.0
			child.split = false
			enemies.append(child)

func _update_boss_phase(enemy: Dictionary) -> void:
	var ratio: float = enemy.hp / enemy.max_hp
	var phase := 1 if ratio > 0.66 else (2 if ratio > 0.32 else 3)
	if phase > enemy.phase:
		enemy.phase = phase
		enemy.speed *= 1.18
		_sfx("boss")
		enemy.phase_flash = 1.0
		var phase_color := _boss_accent(enemy.kind)
		_add_ring(_path_pos(enemy.progress), phase_color, 28.0, 152.0, 0.82)
		_add_ring(_path_pos(enemy.progress), Color("#ffffff"), 10.0, 88.0, 0.52)
		_add_effect(_path_pos(enemy.progress), phase_color, 58, 1.0)
		banner = "BOSS PHASE %d  //  %s" % [phase, enemy.kind.replace("_", " ")]
		banner_time = 2.5

func _boss_accent(kind: String) -> Color:
	match kind:
		"HARVESTER": return Color("#ff5c83")
		"IRON_DEVOURER": return Color("#ff9b55")
		"NULL_EMPRESS": return Color("#c18aff")
		"FROST_COLOSSUS": return Color("#7be8ff")
		_: return Color("#ff496f")

func _boss_telegraph(enemy: Dictionary) -> void:
	var pos := _path_pos(enemy.progress)
	var accent := _boss_accent(enemy.kind)
	enemy.attack_flash = 1.15
	_add_ring(pos, accent, 24.0, 76.0 if enemy.kind != "VOID_TITAN" else 220.0, 1.15)
	_add_effect(pos, accent, 18, 0.55)
	match enemy.kind:
		"HARVESTER": banner = "HARVESTER // MATRIX CHARGE"
		"IRON_DEVOURER": banner = "IRON DEVOURER // IMPACT WARNING"
		"NULL_EMPRESS": banner = "NULL EMPRESS // JAM FIELD CHARGING"
		"FROST_COLOSSUS": banner = "FROST COLOSSUS // FREEZE WARNING"
		_: banner = "VOID TITAN // REALITY BREACH IMMINENT"
	banner_time = 1.15

func _boss_special(enemy: Dictionary) -> void:
	var pos := _path_pos(enemy.progress)
	match enemy.kind:
		"HARVESTER":
			for other in enemies:
				if not other.boss and other != enemy:
					other.hp = minf(other.max_hp, other.hp + 24.0)
			_add_effect(pos, Color("#ff5c83"), 34, 0.9)
			banner = "HARVESTER // SPAWN MATRIX"
		"IRON_DEVOURER":
			for tower in towers:
				if tower.pos.distance_to(pos) < 175.0:
					tower.disabled = 1.8
			_add_effect(pos, Color("#ff9b55"), 38, 1.0)
			banner = "IRON DEVOURER // SHOCKWAVE"
		"NULL_EMPRESS":
			for tower in towers:
				if tower.pos.distance_to(pos) < 190.0:
					tower.disabled = 1.25
			_add_effect(pos, Color("#c18aff"), 42, 1.0)
			banner = "NULL EMPRESS // SIGNAL JAM"
		"FROST_COLOSSUS":
			for tower in towers:
				tower.disabled = maxf(float(tower.disabled), 0.8)
			_add_effect(pos, Color("#7be8ff"), 42, 1.1)
			banner = "FROST COLOSSUS // FREEZE PULSE"
		_:
			_damage_core(7.0)
			for tower in towers:
				tower.disabled = maxf(float(tower.disabled), 1.0)
			_add_effect(pos, Color("#ff496f"), 54, 1.2)
			banner = "VOID TITAN // REALITY BREACH"
	banner_time = 2.0

func _add_ring(pos: Vector2, color: Color, start_radius: float, end_radius: float, duration: float) -> void:
	if effects.size() >= MAX_EFFECTS:
		_recycle_effect(effects.pop_front())
	var ring := _take_effect()
	ring.merge({"visual_id": next_visual_id, "pos": pos, "color": color, "time": duration, "max_time": duration, "ring": true, "start_radius": start_radius, "end_radius": end_radius})
	next_visual_id += 1
	effects.append(ring)

func _add_effect(pos: Vector2, color: Color, amount: int, duration: float) -> void:
	for i in range(amount):
		if effects.size() >= MAX_EFFECTS:
			_recycle_effect(effects.pop_front())
		var angle := randf() * TAU
		var speed := randf_range(28.0, 145.0)
		var particle := _take_effect()
		particle.merge({"pos": pos, "velocity": Vector2.RIGHT.rotated(angle) * speed, "color": color, "time": duration * randf_range(0.55, 1.0), "max_time": duration, "size": randf_range(1.5, 4.0)})
		effects.append(particle)

func _take_effect() -> Dictionary:
	if effect_pool.is_empty():
		return {}
	var item: Dictionary = effect_pool.pop_back()
	item.clear()
	return item

func _recycle_effect(item: Dictionary) -> void:
	item.clear()
	if effect_pool.size() < MAX_EFFECTS:
		effect_pool.append(item)

func _take_projectile() -> Dictionary:
	if projectile_pool.is_empty():
		return {}
	var item: Dictionary = projectile_pool.pop_back()
	item.clear()
	return item

func _recycle_projectile(item: Dictionary) -> void:
	item.clear()
	if projectile_pool.size() < 180:
		projectile_pool.append(item)

func _start_game(selected_mode: String) -> void:
	mode = selected_mode
	state = "battle"
	paused = false
	speed_scale = 1.0
	hazard_timer = 8.0
	active_hazard.clear()
	credits = 300 if selected_mode == "CHALLENGE" else 420
	core_hp = 75.0 if selected_mode == "CHALLENGE" else 100.0
	wave = 0
	kills = 0
	towers.clear()
	enemies.clear()
	projectiles.clear()
	effects.clear()
	spawn_queue.clear()
	wave_running = false
	runs_played += 1
	_build(SLOTS[0], "PULSE", true)
	_build(SLOTS[4], "CRYO", true)
	banner = mode.replace("_", " ") + " // DEFEND THE CORE"
	banner_time = 3.0

func _build(pos: Vector2, kind: String, free := false) -> void:
	for tower in towers:
		if tower.pos.distance_to(pos) < 8.0:
			return
	var data: Dictionary = CATALOG.TOWERS[kind]
	if not free and credits < int(data.cost):
		banner = "INSUFFICIENT CREDITS"
		banner_time = 1.5
		return
	if not free:
		credits -= int(data.cost)
	towers.append({
		"visual_id": next_visual_id, "pos": pos, "kind": kind, "damage": float(data.damage),
		"rate": float(data.rate), "range": float(data.range),
		"cooldown": 0.25, "color": Color(data.color),
		"projectile_speed": float(data.projectile_speed),
		"splash": float(data.get("splash", 0.0)), "slow": float(data.get("slow", 0.0)),
		"chain": int(data.get("chain", 0)), "pierce": int(data.get("pierce", 0)),
		"level": 1, "anim": 0.0, "angle": -PI / 2.0, "muzzle": 0.0, "disabled": 0.0, "cooldown_max": 0.25
	})
	next_visual_id += 1

func _start_wave() -> void:
	if wave_running or not spawn_queue.is_empty() or not enemies.is_empty():
		return
	if mode == "CAMPAIGN" and wave >= 30:
		return
	if mode == "BOSS_RUSH" and wave >= 5:
		return
	if mode == "CHALLENGE" and wave >= 15:
		return
	wave += 1
	wave_core_hp_start = core_hp
	wave_running = true
	spawn_queue = _make_wave(wave)
	spawn_timer = 0.15
	_sfx("wave")
	banner = "BOSS INBOUND" if _is_boss_wave(wave) else "INCOMING WAVE %02d" % wave
	banner_time = 2.0

func _is_boss_wave(number: int) -> bool:
	return number % 5 == 0

func _make_wave(number: int) -> Array[String]:
	var result: Array[String] = []
	if mode == "BOSS_RUSH":
		result.append(CATALOG.BOSS_NAMES[number - 1])
		return result
	var count := 5 + number * 2 if mode != "ENDLESS" else 7 + number * 2
	if mode == "CHALLENGE":
		count = 7 + number * 2
	var pool := ["RUNNER", "CRAWLER"]
	if number >= (2 if mode == "CHALLENGE" else 3): pool.append("BRUTE")
	if number >= (4 if mode == "CHALLENGE" else 5): pool.append("PHANTOM")
	if number >= (5 if mode == "CHALLENGE" else 7): pool.append("WRAITH")
	if number >= (6 if mode == "CHALLENGE" else 9): pool.append("LEECH")
	if number >= (8 if mode == "CHALLENGE" else 11): pool.append("SPLITTER")
	if number >= (10 if mode == "CHALLENGE" else 13): pool.append("SHIELDBEARER")
	for i in range(count):
		result.append(pool[randi_range(0, pool.size() - 1)])
	if _is_boss_wave(number):
		var boss_index := mini(int(number / 5) - 1, CATALOG.BOSS_NAMES.size() - 1)
		if boss_index >= 0:
			result.append(CATALOG.BOSS_NAMES[boss_index])
	return result

func _upgrade_selected() -> void:
	if selected_slot < 0 or selected_slot >= towers.size():
		return
	var tower: Dictionary = towers[selected_slot]
	if tower.level >= 3:
		return
	var cost: int = 125 * int(tower.level)
	if credits < cost:
		banner = "INSUFFICIENT CREDITS"
		banner_time = 1.5
		return
	credits -= cost
	tower.level += 1
	tower.damage *= 1.42
	tower.range += 18.0
	tower.rate *= 0.91
	_add_effect(tower.pos, tower.color, 26, 0.6)
	banner = "%s // UPGRADED TO MK.%d" % [tower.kind, tower.level]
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
	if state == "menu":
		if Rect2(45, 500, 215, 74).has_point(p): _start_game("CAMPAIGN")
		elif Rect2(280, 500, 215, 74).has_point(p): _start_game("ENDLESS")
		elif Rect2(45, 590, 215, 74).has_point(p): _start_game("BOSS_RUSH")
		elif Rect2(280, 590, 215, 74).has_point(p): _start_game("CHALLENGE")
		return
	if state == "victory" or state == "game_over":
		if Rect2(80, 690, 380, 86).has_point(p): state = "menu"
		return
	if Rect2(310, 20, 65, 65).has_point(p):
		if speed_scale < 1.2:
			speed_scale = 1.5
		elif speed_scale < 1.8:
			speed_scale = 2.0
		else:
			speed_scale = 1.0
		return
	if Rect2(380, 20, 65, 65).has_point(p):
		audio_director.set_muted(not audio_director.is_muted())
		return
	if Rect2(455, 20, 65, 65).has_point(p):
		paused = not paused
		return
	if paused:
		if Rect2(80, 455, 380, 76).has_point(p): paused = false
		elif Rect2(80, 550, 380, 76).has_point(p): _start_game(mode)
		elif Rect2(80, 645, 380, 76).has_point(p): state = "menu"
		return
	if p.y >= 795.0 and p.y < 900.0:
		var index := clampi(int(p.x / 67.5), 0, TOWER_ORDER.size() - 1)
		selected_tower = TOWER_ORDER[index]
		selected_slot = -1
		return
	if Rect2(80, 902, 380, 48).has_point(p):
		_start_wave()
		return
	if Rect2(345, 690, 175, 38).has_point(p):
		_upgrade_selected()
		return
	if Rect2(18, 738, 160, 48).has_point(p):
		_activate_ability(0)
		return
	if Rect2(190, 738, 160, 48).has_point(p):
		_activate_ability(1)
		return
	if Rect2(362, 738, 160, 48).has_point(p):
		_activate_ability(2)
		return
	var world_p: Vector2 = arena_renderer.call("screen_to_game", p)
	for i in range(towers.size()):
		if world_p.distance_to(towers[i].pos) <= 27.0:
			selected_slot = i
			return
	for i in range(SLOTS.size()):
		if world_p.distance_to(SLOTS[i]) <= 31.0:
			_build(SLOTS[i], selected_tower)
			selected_slot = -1
			return

func _draw() -> void:
	if arena_viewport != null:
		draw_texture_rect(arena_viewport.get_texture(), Rect2(Vector2.ZERO, DESIGN), false)
	if state == "menu":
		_draw_menu()
	elif state == "battle":
		_draw_battle()
	elif state == "victory" or state == "game_over":
		_draw_result()
	if boss_intro > 0.0:
		var alpha := minf(1.0, boss_intro / 1.4)
		draw_rect(Rect2(0, 320, 540, 180), Color(0.025, 0.015, 0.06, 0.72 * alpha))
		draw_line(Vector2(40, 342), Vector2(500, 342), Color("#ff6a8e", alpha), 2.0)
		_text("WARNING // ELITE HOSTILE", 378, 12, Color("#ff9cb4", alpha), HORIZONTAL_ALIGNMENT_CENTER, 540)
		_text("THREAT CLASS // " + boss_name.replace("_", " "), 420, 23, Color("#ff6a8e", alpha), HORIZONTAL_ALIGNMENT_CENTER, 540)
		draw_line(Vector2(40, 438), Vector2(500, 438), Color("#ff6a8e", alpha), 2.0)
	if boss_defeat_flash > 0.0:
		draw_rect(Rect2(0, 0, 540, 790), Color(0.72, 0.9, 1.0, boss_defeat_flash * 0.16))

func _draw_background() -> void:
	var accent: Color = MAP_ACCENTS[_map_index()]
	var base := Color("#050a16")
	match _map_index():
		1: base = Color("#100d12")
		2: base = Color("#0c081b")
		3: base = Color("#071521")
		4: base = Color("#061711")
	draw_rect(Rect2(0, 0, 540, 960), base)
	for y in range(0, 960, 48):
		draw_line(Vector2(0, y), Vector2(540, y), Color(accent, 0.045), 1.0)
	for x in range(0, 540, 48):
		draw_line(Vector2(x, 0), Vector2(x, 960), Color(accent, 0.045), 1.0)
	for i in range(28):
		var px := fposmod(float(i * 97) + clock * (5.0 + float(i % 3)), 540.0)
		var py := fposmod(float(i * 151) + clock * (7.0 + float(i % 4)), 960.0)
		draw_circle(Vector2(px, py), 1.2 + float(i % 2), Color(accent, 0.24))
	for i in range(8):
		var x := float(i) * 72.0 - 8.0
		var h := 48.0 + float((i * 43 + _map_index() * 17) % 105)
		var building := Color("#0a1a2c")
		match _map_index():
			1: building = Color("#21171b")
			2: building = Color("#17122b")
			3: building = Color("#102536")
			4: building = Color("#10251f")
		draw_rect(Rect2(x, 112.0 - h, 58.0, h), building)
		draw_rect(Rect2(x, 112.0 - h, 58.0, 3.0), Color(accent, 0.5))
		for wy in range(0, int(h) - 10, 18):
			draw_rect(Rect2(x + 8.0, 112.0 - h + float(wy), 4, 5), Color(accent, 0.28))
		draw_rect(Rect2(x + 19.0, 112.0 - h + 8.0, 3, maxf(8.0, h - 18.0)), Color(accent, 0.08))
	match _map_index():
		2:
			for i in range(5):
				var r := 24.0 + float(i) * 14.0
				draw_arc(Vector2(270, 355), r, clock * 0.12, clock * 0.12 + 4.8, 48, Color(accent, 0.10), 2.0)
		3:
			for i in range(9):
				var sx := fposmod(float(i * 83) + clock * 11.0, 560.0) - 10.0
				draw_line(Vector2(sx, 120), Vector2(sx - 18.0, 760), Color("#b8f5ff", 0.10), 1.0)
		4:
			for i in range(4):
				var orbit := clock * 0.18 + float(i) * PI / 2.0
				draw_arc(Vector2(270, 390), 110.0 + float(i) * 34.0, orbit, orbit + 1.8, 48, Color(accent, 0.10), 1.5)

func _draw_menu() -> void:
	# Premium command screen: the live 3D core remains visible behind the interface.
	draw_rect(Rect2(14, 24, 512, 438), Color("#061326", 0.62))
	draw_rect(Rect2(14, 24, 512, 438), Color("#32e6ff", 0.22), false, 1.2)
	draw_line(Vector2(34, 86), Vector2(506, 86), Color("#32e6ff", 0.48), 1.0)
	_text("فرماندهی شبکه دفاعی", 61, 17, Color("#a9c5d9"), HORIZONTAL_ALIGNMENT_CENTER, 540)
	_text("NEON SIEGE", 166, 54, WHITE, HORIZONTAL_ALIGNMENT_CENTER, 540)
	_text("صعود | دفاع از آخرین هسته", 211, 17, CYAN, HORIZONTAL_ALIGNMENT_CENTER, 540)
	_text("چهار مسیر عملیاتی؛ یک مأموریت: بقا", 444, 14, Color("#c4d7e8"), HORIZONTAL_ALIGNMENT_CENTER, 540)
	_menu_button(Rect2(35, 500, 225, 76), "آغاز پویش داستانی", CYAN)
	_menu_button(Rect2(280, 500, 225, 76), "بقای بی‌پایان", Color("#8bffbf"))
	_menu_button(Rect2(35, 590, 225, 76), "یورش غول‌ها", Color("#ff718f"))
	_menu_button(Rect2(280, 590, 225, 76), "چالش تاکتیکی", Color("#bd83ff"))
	draw_rect(Rect2(35, 698, 470, 1), Color("#52708a", 0.42))
	_text("نسخه وب | میدان نبرد سه‌بعدی", 744, 12, Color("#91a9c1"), HORIZONTAL_ALIGNMENT_CENTER, 540)
	_text("برای تجربه بهتر، حالت تمام‌صفحه را فعال کنید", 838, 11, Color("#718ba5"), HORIZONTAL_ALIGNMENT_CENTER, 540)

func _draw_battle() -> void:
	draw_rect(Rect2(0, 0, 540, 116), Color("#071426", 0.94))
	draw_line(Vector2(14, 115), Vector2(526, 115), Color(MAP_ACCENTS[_map_index()], 0.62), 1.5)
	_text_at("%s  /  %s" % [MAP_NAMES[_map_index()], mode.replace("_", " ")], 18, 30, 12, MAP_ACCENTS[_map_index()], HORIZONTAL_ALIGNMENT_LEFT, 240)
	_text_at("WAVE %02d" % wave, 18, 72, 26, CYAN, HORIZONTAL_ALIGNMENT_LEFT, 140)
	_text_at("%d CR" % credits, 174, 56, 16, GOLD, HORIZONTAL_ALIGNMENT_LEFT, 112)
	_text_at("CORE  %d%%" % int(core_hp), 174, 83, 12, Color("#8bffbf"), HORIZONTAL_ALIGNMENT_LEFT, 112)
	if mode == "CAMPAIGN":
		_text_at("PERFECT DEFENSE BONUS ACTIVE", 18, 101, 9, Color("#8bffbf", 0.78), HORIZONTAL_ALIGNMENT_LEFT, 220)
	for item in [{"x": 310.0, "label": "%.1fx" % speed_scale, "color": GOLD}, {"x": 380.0, "label": "♪", "color": CYAN if not audio_director.is_muted() else GOLD}, {"x": 455.0, "label": "Ⅱ", "color": CYAN}]:
		var button_rect := Rect2(float(item.x), 20, 65, 65)
		draw_rect(button_rect, Color("#122b43", 0.96))
		draw_rect(button_rect, Color(item.color, 0.72), false, 1.4)
		_text_at(str(item.label), button_rect.position.x, 61, 19, item.color, HORIZONTAL_ALIGNMENT_CENTER, button_rect.size.x)
		if item.label == "♪":
			_text_at("AUDIO", button_rect.position.x, 77, 8, WHITE, HORIZONTAL_ALIGNMENT_CENTER, button_rect.size.x)
		elif item.label == "Ⅱ":
			_text_at("PAUSE", button_rect.position.x, 77, 8, WHITE, HORIZONTAL_ALIGNMENT_CENTER, button_rect.size.x)
		else:
			_text_at("SPEED", button_rect.position.x, 77, 8, WHITE, HORIZONTAL_ALIGNMENT_CENTER, button_rect.size.x)
	if banner_time > 0.0:
		draw_rect(Rect2(18, 692, 312, 34), Color("#071426", 0.92))
		draw_rect(Rect2(18, 692, 312, 34), Color(MAP_ACCENTS[_map_index()], 0.38), false, 1.0)
		_text_at(banner, 22, 714, 9, WHITE, HORIZONTAL_ALIGNMENT_CENTER, 304)
	if selected_slot >= 0 and selected_slot < towers.size():
		var selected: Dictionary = towers[selected_slot]
		_menu_button(Rect2(345, 690, 175, 38), "UPGRADE  %d CR" % (125 * int(selected.level)), GOLD)
	_draw_ability_bar()
	draw_rect(Rect2(0, 792, 540, 168), Color("#071426", 0.98))
	draw_line(Vector2(0, 792), Vector2(540, 792), Color("#34536e"), 1.0)
	_draw_tower_bar()
	_menu_button(Rect2(80, 902, 380, 48), "DEPLOY NEXT WAVE", Color("#8bffbf"))
	if paused:
		draw_rect(Rect2(0, 0, 540, 960), Color(0.01, 0.025, 0.06, 0.84))
		draw_rect(Rect2(48, 340, 444, 350), Color("#0a1a2c", 0.98))
		draw_rect(Rect2(48, 340, 444, 350), Color("#32e6ff", 0.45), false, 2.0)
		_text("SYSTEM PAUSED", 404, 30, CYAN, HORIZONTAL_ALIGNMENT_CENTER, 540)
		_menu_button(Rect2(80, 455, 380, 76), "RESUME", Color("#8bffbf"))
		_menu_button(Rect2(80, 550, 380, 76), "RESTART RUN", Color("#bd83ff"))
		_menu_button(Rect2(80, 645, 380, 45), "MAIN MENU", Color("#ff718f"))

func _tick_hazard(delta: float) -> void:
	if not wave_running and enemies.is_empty():
		return
	if active_hazard.is_empty():
		hazard_timer -= delta
		if hazard_timer <= 0.0:
			var distance := randf_range(_path_length() * 0.36, _path_length() * 0.78)
			active_hazard = {"pos": _path_pos(distance), "kind": _map_index(), "radius": 112.0 if _map_index() == 4 else 94.0, "phase": "warning", "time": 1.55, "max_time": 1.55}
			banner = "ENVIRONMENTAL ANOMALY // TAKE COVER"
			banner_time = 1.55
			_sfx("warning")
		return
	active_hazard.time = maxf(0.0, float(active_hazard.time) - delta)
	if active_hazard.time > 0.0:
		return
	if active_hazard.phase == "warning":
		_resolve_hazard()
		active_hazard.phase = "impact"
		active_hazard.time = 0.62
	else:
		active_hazard.clear()
		hazard_timer = randf_range(12.0, 17.0)

func _resolve_hazard() -> void:
	var pos: Vector2 = active_hazard.pos
	var radius: float = active_hazard.radius
	var accent: Color = MAP_ACCENTS[int(active_hazard.kind)]
	for enemy in enemies:
		if enemy.dead or _path_pos(enemy.progress).distance_to(pos) > radius:
			continue
		match int(active_hazard.kind):
			0:
				enemy.hp -= 28.0
				enemy.stun = maxf(enemy.stun, 0.38)
			1:
				enemy.hp -= 42.0
			2:
				enemy.slow = maxf(enemy.slow, 2.4)
			3:
				enemy.slow = maxf(enemy.slow, 2.8)
			4:
				enemy.hp -= 96.0
		enemy.hit_flash = 0.2
		if enemy.hp <= 0.0:
			_kill_enemy(enemy)
	if int(active_hazard.kind) == 1 or int(active_hazard.kind) == 3 or int(active_hazard.kind) == 4:
		for tower in towers:
			if tower.pos.distance_to(pos) <= radius:
				tower.disabled = maxf(tower.disabled, 0.55 if int(active_hazard.kind) == 4 else 1.1)
	_add_ring(pos, accent, 18.0, radius * 1.65, 0.62)
	_add_effect(pos, accent, 46, 0.8)
	_sfx("impact")
	match int(active_hazard.kind):
		0: banner = "NEXUS // ARC PULSE"
		1: banner = "IRON DISTRICT // ORBITAL BOMBARDMENT"
		2: banner = "VOID // GRAVITIC SURGE"
		3: banner = "FROST // WHITEOUT FRONT"
		4: banner = "ORBITAL CORE // SATELLITE STRIKE"
	banner_time = 1.8

func _draw_hazard() -> void:
	if active_hazard.is_empty():
		return
	var pos: Vector2 = active_hazard.pos
	var accent: Color = MAP_ACCENTS[int(active_hazard.kind)]
	var ratio := clampf(float(active_hazard.time) / float(active_hazard.max_time), 0.0, 1.0)
	if active_hazard.phase == "warning":
		var pulse_radius := float(active_hazard.radius) * (0.72 + (1.0 - ratio) * 0.28)
		draw_circle(pos, pulse_radius, Color(accent, 0.075))
		draw_arc(pos, pulse_radius, 0.0, TAU, 56, Color(accent, 0.45 + (1.0 - ratio) * 0.45), 3.0)
		draw_arc(pos, pulse_radius * 0.72, clock * 2.0, clock * 2.0 + 4.4, 40, Color("#ffffff", 0.5), 1.5)
		_text("HAZARD LOCK", int(pos.y - pulse_radius - 10.0), 10, accent, HORIZONTAL_ALIGNMENT_CENTER, pos.x + 90.0)
	else:
		draw_circle(pos, float(active_hazard.radius), Color(accent, 0.20 * ratio))
		draw_arc(pos, float(active_hazard.radius) * (1.0 + (1.0 - ratio) * 0.45), 0.0, TAU, 56, Color(accent, ratio), 4.0)

func _sfx(kind: String) -> void:
	if audio_director != null:
		audio_director.play_sfx(kind)

func _draw_path() -> void:
	var path: Array = _map_path()
	var accent: Color = MAP_ACCENTS[_map_index()]
	for i in range(path.size() - 1):
		draw_line(path[i] + Vector2(0, 7), path[i + 1] + Vector2(0, 7), Color(0.0, 0.0, 0.0, 0.48), 46.0, true)
		draw_line(path[i], path[i + 1], Color("#101f34"), 40.0, true)
		draw_line(path[i], path[i + 1], Color(accent, 0.12), 31.0, true)
		draw_line(path[i], path[i + 1], Color(accent, 0.68), 2.0, true)
	for i in range(18):
		var d := fposmod(clock * 38.0 + float(i) * (_path_length() / 18.0), _path_length())
		draw_circle(_path_pos(d), 2.2, Color(accent, 0.72))
	for i in range(path.size() - 1):
		var mid: Vector2 = path[i].lerp(path[i + 1], 0.5)
		var direction: Vector2 = (path[i + 1] - path[i]).normalized()
		var side := Vector2(-direction.y, direction.x) * 5.0
		draw_line(mid - direction * 6.0 + side, mid + direction * 6.0, Color(accent, 0.4), 1.5)
		draw_line(mid - direction * 6.0 - side, mid + direction * 6.0, Color(accent, 0.4), 1.5)

func _draw_tower(tower: Dictionary, active: bool) -> void:
	var p: Vector2 = tower.pos
	var color: Color = tower.color
	if active:
		draw_arc(p, tower.range, 0, TAU, 72, Color(color, 0.22), 1.2)
	draw_circle(p, 24, Color(color, 0.08))
	draw_circle(p, 17, Color("#102a40"))
	draw_arc(p, 19, 0, TAU, 40, color, 2.0)
	var reload_ratio := 1.0 - clampf(float(tower.cooldown) / maxf(0.01, float(tower.get("cooldown_max", tower.rate))), 0.0, 1.0)
	draw_arc(p, 27.0, -PI / 2.0, -PI / 2.0 + TAU * reload_ratio, 40, Color(color, 0.72), 2.2)
	var charge_glow := 0.12 + reload_ratio * 0.55
	draw_circle(p, 7.0, Color(color, charge_glow))
	var barrel := Vector2.RIGHT.rotated(tower.angle)
	var recoil_offset := float(tower.get("recoil", 0.0)) / 0.14 * 5.0
	var muzzle_pos := p + barrel * (22.0 - recoil_offset)
	draw_line(p - barrel * recoil_offset, p + barrel * (19.0 - recoil_offset), color, 7.0, true)
	draw_circle(p, 8, color)
	draw_circle(p, 3, WHITE)
	if tower.muzzle > 0.0:
		draw_circle(muzzle_pos, 8.0 * tower.muzzle / 0.12, Color(color, 0.8))
	if tower.disabled > 0.0:
		draw_arc(p, 25, 0, TAU, 32, Color("#ff496f"), 3.0)
	var tower_row: int = TOWER_ORDER.find(tower.kind)
	var tower_frame := int(floor(tower.anim * 7.0)) % 4
	draw_texture_rect_region(TOWER_ATLAS, Rect2(p - Vector2(31, 31), Vector2(62, 62)), Rect2(tower_frame * 96, tower_row * 96, 96, 96), color)
	_text("M%d" % tower.level, p.y + 34, 10, WHITE, HORIZONTAL_ALIGNMENT_CENTER, p.x + 24)

func _draw_enemy(enemy: Dictionary) -> void:
	var p := _path_pos(enemy.progress)
	var color: Color = enemy.color
	if enemy.dead:
		var death_ratio := 1.0 - clampf(float(enemy.get("death_time", 0.0)) / 0.38, 0.0, 1.0)
		draw_arc(p, enemy.radius * (1.0 + death_ratio * 2.4), 0.0, TAU, 36, Color(color, 1.0 - death_ratio), 2.5)
		draw_circle(p, enemy.radius * (1.0 - death_ratio) * 0.8, Color(color, (1.0 - death_ratio) * 0.24))
		return
	var pulse := 1.0 + sin(enemy.anim * 5.0) * 0.06
	if enemy.attacking:
		p += Vector2(sin(clock * 32.0) * 2.0, -absf(sin(clock * 18.0)) * 5.0)
	elif enemy.stagger > 0.0:
		p.x += sin(clock * 65.0) * 2.2
	var radius: float = enemy.radius * pulse
	if enemy.flying:
		p.y -= 19.0 + sin(enemy.anim * 3.0) * 6.0
	if enemy.stealth:
		color.a = 0.42 + absf(sin(clock * 2.0)) * 0.32
	draw_circle(p + Vector2(0, 4), radius * 1.35, Color(0.0, 0.0, 0.0, 0.28))
	draw_circle(p, radius * 1.9, Color(color, 0.08))
	if enemy.hit_flash > 0.0:
		var hit_alpha: float = clampf(enemy.hit_flash / 0.16, 0.0, 1.0)
		draw_circle(p, radius * 1.55, Color(1.0, 0.94, 0.88, hit_alpha * 0.72))
	var sprite_frame := int(floor(enemy.anim * 8.0)) % 4
	if enemy.attacking:
		sprite_frame = 2
	elif enemy.stagger > 0.0:
		sprite_frame = 3
	if enemy.boss:
		var boss_row: int = BOSS_ROWS.get(enemy.kind, 0)
		var boss_size: float = radius * 3.25
		var entrance := float(enemy.get("enter_time", 0.0))
		var entrance_t := 1.0 - clampf(entrance / 1.35, 0.0, 1.0)
		var entrance_scale := lerpf(0.58, 1.0, ease(entrance_t, -1.6))
		boss_size *= entrance_scale
		var boss_accent := _boss_accent(enemy.kind)
		var phase_ratio := float(enemy.phase) / 3.0
		draw_arc(p, radius * (1.55 + phase_ratio * 0.18), clock * 0.35, clock * 0.35 + 5.4, 56, Color(boss_accent, 0.28 + phase_ratio * 0.18), 2.0 + float(enemy.phase) * 0.45)
		if enemy.phase >= 2:
			draw_arc(p, radius * 1.28, -clock * 0.8, -clock * 0.8 + 4.6, 48, Color(boss_accent, 0.58), 2.0)
		if enemy.phase >= 3:
			draw_circle(p, radius * 0.38, Color(boss_accent, 0.12 + absf(sin(clock * 5.0)) * 0.12))
		if entrance > 0.0:
			draw_arc(p, radius * (2.0 + entrance_t), 0.0, TAU, 56, Color(boss_accent, entrance / 1.35), 3.0)
		draw_texture_rect_region(BOSS_ATLAS, Rect2(p - Vector2(boss_size, boss_size) * 0.5, Vector2(boss_size, boss_size)), Rect2(sprite_frame * 128, boss_row * 128, 128, 128), color)
	else:
		var enemy_row: int = ENEMY_ROWS.get(enemy.kind, 8)
		var enemy_size: float = maxf(38.0, radius * 2.65)
		draw_texture_rect_region(ENEMY_ATLAS, Rect2(p - Vector2(enemy_size, enemy_size) * 0.5, Vector2(enemy_size, enemy_size)), Rect2(sprite_frame * 96, enemy_row * 96, 96, 96), color)
	if enemy.attacking:
		draw_arc(p, radius * 1.9, clock * 5.0, clock * 5.0 + 3.8, 28, Color("#ff8b70", 0.82), 2.5)
		draw_line(p + Vector2(-radius, -radius), p + Vector2(radius, radius), Color("#ffb08a", 0.65), 2.0)
	if enemy.stagger > 0.0:
		draw_arc(p, radius * 1.7, 0.0, TAU, 28, Color("#ffffff", 0.65), 1.4)
	if enemy.shield:
		draw_arc(p, radius * 1.65, clock * 0.5, clock * 0.5 + 4.8, 32, Color("#75baff"), 2.0)
	if enemy.slow > 0.0:
		draw_arc(p, radius * 1.85, 0, TAU, 32, Color("#9beaff"), 2.0)
	var bar_width := 64.0 if enemy.boss else radius * 2.8
	var bar_y := p.y - radius - 14.0
	draw_rect(Rect2(p.x - bar_width / 2.0, bar_y, bar_width, 5), Color("#401e35"))
	draw_rect(Rect2(p.x - bar_width / 2.0, bar_y, bar_width * clampf(enemy.hp / enemy.max_hp, 0.0, 1.0), 5), Color("#ff6589") if enemy.boss else Color("#8bffbf"))
	if enemy.boss:
		if enemy.phase_flash > 0.0:
			var phase_alpha: float = clampf(enemy.phase_flash, 0.0, 1.0)
			draw_arc(p, radius * (2.0 + (1.0 - phase_alpha) * 1.1), 0.0, TAU, 56, Color(_boss_accent(enemy.kind), phase_alpha), 4.0)
			_text("PHASE %d // ASCENDED" % enemy.phase, int(p.y + radius + 24), 12, Color(_boss_accent(enemy.kind), phase_alpha), HORIZONTAL_ALIGNMENT_CENTER, p.x + 70)
		if float(enemy.get("telegraph", 0.0)) > 0.0:
			var charge := clampf(float(enemy.telegraph) / 1.15, 0.0, 1.0)
			var telegraph_color := _boss_accent(enemy.kind)
			var pulse_radius := radius * (2.0 + (1.0 - charge) * 0.9)
			draw_arc(p, pulse_radius, clock * 2.2, clock * 2.2 + TAU * (1.0 - charge * 0.18), 64, Color(telegraph_color, 0.35 + (1.0 - charge) * 0.6), 2.0 + (1.0 - charge) * 3.0)
			_text("WARNING // CHARGING", int(bar_y - 22), 10, Color(telegraph_color, 0.65 + (1.0 - charge) * 0.35), HORIZONTAL_ALIGNMENT_CENTER, p.x + 90)
		_text(enemy.kind.replace("_", " "), int(bar_y - 8), 11, Color("#ff9cb4"), HORIZONTAL_ALIGNMENT_CENTER, p.x + 80)

func _draw_shape(center: Vector2, points: PackedVector2Array, color: Color, rotation: float = 0.0) -> void:
	var transformed := PackedVector2Array()
	for point in points:
		transformed.append(center + point.rotated(rotation))
	draw_colored_polygon(transformed, color)
	if transformed.size() > 2:
		var outline := transformed.duplicate()
		outline.append(transformed[0])
		draw_polyline(outline, color.lightened(0.38), 1.4, true)

func draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(16):
		var angle := float(i) * TAU / 16.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
	draw_polyline(points + PackedVector2Array([points[0]]), color.lightened(0.35), 1.2, true)

func _draw_boss_silhouette(enemy: Dictionary, p: Vector2, radius: float, color: Color) -> void:
	var phase_glow := 1.0 + sin(clock * 4.0) * 0.08
	match enemy.kind:
		"HARVESTER":
			draw_circle(p, radius * 0.72, color)
			for i in range(4):
				var a := clock * 0.4 + float(i) * TAU / 4.0
				var limb := Vector2.RIGHT.rotated(a)
				draw_line(p + limb * radius * 0.45, p + limb * radius * 1.65, color, 7.0, true)
				draw_circle(p + limb * radius * 1.7, 5.0, Color("#ffb5c5"))
			draw_arc(p, radius * 1.35, clock, clock + 5.1, 48, Color("#ffc0d0"), 2.0)
		"IRON_DEVOURER":
			_draw_shape(p, PackedVector2Array([Vector2(-radius, -radius * 0.5), Vector2(-radius * 0.7, -radius), Vector2(radius * 0.7, -radius), Vector2(radius, -radius * 0.5), Vector2(radius * 0.85, radius), Vector2(-radius * 0.85, radius)]), color)
			draw_rect(Rect2(p.x - radius * 0.48, p.y - radius * 0.22, radius * 0.96, radius * 0.55), Color("#3b2020"))
			draw_circle(p, radius * 0.26 * phase_glow, Color("#ffcf70"))
			for side in [-1.0, 1.0]:
				draw_line(p + Vector2(side * radius * 0.65, 0), p + Vector2(side * radius * 1.35, radius * 0.7), Color("#ffb16f"), 8.0, true)
		"NULL_EMPRESS":
			draw_arc(p, radius * 1.25, clock * 0.25, clock * 0.25 + 5.2, 48, Color("#e0baff"), 3.0)
			_draw_shape(p, PackedVector2Array([Vector2(0, -radius * 1.25), Vector2(radius * 0.72, -radius * 0.2), Vector2(radius * 0.5, radius), Vector2(-radius * 0.5, radius), Vector2(-radius * 0.72, -radius * 0.2)]), color, sin(clock) * 0.06)
			for i in range(5):
				var cx := p.x - radius * 0.75 + float(i) * radius * 0.38
				draw_line(Vector2(cx, p.y - radius * 0.9), Vector2(cx + sin(clock + float(i)) * 5.0, p.y - radius * 1.55), Color("#d8aaff"), 3.0)
			draw_circle(p + Vector2(0, -radius * 0.15), radius * 0.2, WHITE)
		"FROST_COLOSSUS":
			_draw_shape(p, PackedVector2Array([Vector2(0, -radius * 1.3), Vector2(radius * 0.9, -radius * 0.55), Vector2(radius, radius * 0.65), Vector2(radius * 0.35, radius), Vector2(-radius * 0.35, radius), Vector2(-radius, radius * 0.65), Vector2(-radius * 0.9, -radius * 0.55)]), color)
			for i in range(6):
				var a := float(i) * TAU / 6.0 + clock * 0.08
				draw_line(p, p + Vector2.RIGHT.rotated(a) * radius * 1.5, Color("#d9fbff"), 3.0)
			draw_circle(p, radius * 0.25, WHITE)
		_:
			draw_circle(p, radius * 0.82, color)
			for i in range(8):
				var a := clock * 0.3 + float(i) * TAU / 8.0
				var ray := Vector2.RIGHT.rotated(a)
				draw_line(p + ray * radius * 0.65, p + ray * radius * 1.75, color, 6.0, true)
				draw_circle(p + ray * radius * 1.8, 4.0, Color("#ffb2c5"))
			draw_arc(p, radius * 1.45 * phase_glow, clock, clock + 5.6, 64, Color("#ff8ca8"), 3.0)
			draw_circle(p, radius * 0.3, Color("#260b24"))
			draw_circle(p, radius * 0.12, WHITE)


func _draw_projectile(shot: Dictionary) -> void:
	var p: Vector2 = shot.pos
	var target_pos: Vector2 = _path_pos(shot.target.progress)
	var direction := (target_pos - p).normalized()
	var tail := p - direction * 16.0
	var color: Color = shot.color
	match shot.kind:
		"PLASMA":
			draw_line(tail, p, Color(color, 0.42), 7.0, true)
			draw_circle(p, 7.0, Color(color, 0.22))
			draw_circle(p, 4.5, color)
			draw_circle(p, 1.8, WHITE)
		"RAIL":
			draw_line(p - direction * 28.0, p + direction * 7.0, Color(color, 0.25), 8.0, true)
			draw_line(p - direction * 22.0, p + direction * 5.0, color, 3.0, true)
			draw_circle(p, 2.5, WHITE)
		"TESLA":
			var side := Vector2(-direction.y, direction.x)
			var zig := PackedVector2Array([p - direction * 18.0, p - direction * 12.0 + side * 5.0, p - direction * 6.0 - side * 4.0, p])
			draw_polyline(zig, Color(color, 0.85), 3.0, true)
			draw_circle(p, 4.0, WHITE)
		"CRYO":
			draw_line(tail, p, Color(color, 0.35), 5.0, true)
			draw_circle(p, 5.0, color)
			draw_line(p + Vector2(-5, 0), p + Vector2(5, 0), WHITE, 1.5)
			draw_line(p + Vector2(0, -5), p + Vector2(0, 5), WHITE, 1.5)
		"ARTILLERY":
			draw_line(tail, p, Color("#ff9b55", 0.4), 5.0, true)
			draw_circle(p, 5.5, Color("#ff9b55"))
			draw_circle(p, 2.2, Color("#fff0c8"))
		"SINGULARITY":
			draw_circle(p, 7.0, Color("#26103f"))
			draw_arc(p, 9.0, clock * 4.0, clock * 4.0 + 4.6, 24, color, 2.0)
			draw_circle(p, 2.5, Color("#f4d9ff"))
		"DRONE":
			draw_line(tail, p, Color(color, 0.3), 3.0, true)
			_draw_shape(p, PackedVector2Array([Vector2(5, 0), Vector2(-3, -3), Vector2(-1, 0), Vector2(-3, 3)]), color, direction.angle())
		_:
			draw_line(tail, p, Color(color, 0.5), 3.0, true)
			draw_circle(p, 4.0, color)
			draw_circle(p, 1.5, WHITE)

func _draw_ability_bar() -> void:
	var abilities := [
		{"x": 18.0, "name": "EMP", "cooldown": emp_cooldown, "color": Color("#58eaff"), "detail": "STUN"},
		{"x": 190.0, "name": "ORBITAL", "cooldown": strike_cooldown, "color": Color("#ffb36b"), "detail": "STRIKE"},
		{"x": 362.0, "name": "OVERDRIVE", "cooldown": overclock_cooldown, "color": Color("#bd83ff"), "detail": "8 SEC"}
	]
	for ability in abilities:
		var x := float(ability.x)
		var ready := float(ability.cooldown) <= 0.0
		var tint: Color = ability.color if ready else Color("#52677b")
		var rect := Rect2(x, 738, 160, 48)
		draw_rect(rect, Color("#0c1e32", 0.98))
		draw_rect(rect, Color(tint, 0.72 if ready else 0.35), false, 1.5)
		_text_at(str(ability.name), x + 7.0, 758, 11, tint, HORIZONTAL_ALIGNMENT_LEFT, 92)
		_text_at(str(ability.detail), x + 7.0, 776, 8, Color("#a6bacd"), HORIZONTAL_ALIGNMENT_LEFT, 92)
		_text_at("READY" if ready else "%ds" % ceili(float(ability.cooldown)), x + 96.0, 768, 12, WHITE if ready else Color("#9aabba"), HORIZONTAL_ALIGNMENT_RIGHT, 56)

func _draw_tower_bar() -> void:
	for i in range(TOWER_ORDER.size()):
		var kind: String = TOWER_ORDER[i]
		var data: Dictionary = CATALOG.TOWERS[kind]
		var x := float(i) * 67.5 + 2.0
		var r := Rect2(x, 802, 64, 86)
		draw_rect(r, Color("#10243a", 0.98))
		draw_rect(r, Color(data.color) if selected_tower == kind else Color("#29445c"), false, 2.0 if selected_tower == kind else 1.0)
		draw_circle(Vector2(x + 32, 824), 9, Color(data.color))
		draw_circle(Vector2(x + 32, 824), 3, WHITE)
		_text_at(kind, x, 852, 8, WHITE, HORIZONTAL_ALIGNMENT_CENTER, 64)
		_text_at("%d CR" % int(data.cost), x, 874, 9, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 64)

func _draw_core(p: Vector2, scale: float) -> void:
	var pulse := 1.0 + sin(clock * 3.0) * 0.06
	draw_circle(p, 60.0 * scale * pulse, Color(0.0, 0.75, 1.0, 0.07))
	draw_arc(p, 45.0 * scale, clock * 0.4, clock * 0.4 + 4.8, 64, CYAN, 3.0)
	draw_arc(p, 34.0 * scale, -clock * 0.6, -clock * 0.6 + 4.2, 64, Color("#bd83ff"), 2.0)
	draw_arc(p, 25.0 * scale, clock * 0.8, clock * 0.8 + 4.5, 48, Color("#8bffbf"), 2.0)
	draw_circle(p, 18.0 * scale, Color("#168cb0") if core_flash <= 0.0 else Color("#ff496f"))
	draw_circle(p, 8.0 * scale, WHITE)
	for i in range(4):
		var a := clock * 0.7 + float(i) * PI / 2.0
		draw_circle(p + Vector2.RIGHT.rotated(a) * 54.0 * scale, 3.5, Color("#8befff"))

func _draw_result() -> void:
	_text("MISSION COMPLETE" if state == "victory" else "CORE BREACHED", 330, 34, Color("#8bffbf") if state == "victory" else Color("#ff496f"), HORIZONTAL_ALIGNMENT_CENTER, 540)
	_text("WAVE %d  //  RUN ELIMINATIONS %d" % [wave, total_kills], 580, 19, WHITE, HORIZONTAL_ALIGNMENT_CENTER, 540)
	_text("BEST DEFENSE  //  WAVE %d" % best_wave, 620, 14, Color("#91a9c1"), HORIZONTAL_ALIGNMENT_CENTER, 540)
	_text("CAREER RUNS %d  //  TOTAL ELIMINATIONS %d" % [runs_played, total_kills], 650, 12, Color("#718ba5"), HORIZONTAL_ALIGNMENT_CENTER, 540)
	_menu_button(Rect2(80, 690, 380, 86), "RETURN TO COMMAND", CYAN)

func _menu_button(rect: Rect2, label: String, color: Color) -> void:
	draw_rect(rect, Color("#07182b", 0.97))
	draw_rect(Rect2(rect.position.x, rect.position.y, 4.0, rect.size.y), color)
	draw_rect(Rect2(rect.position.x + 5.0, rect.position.y + 1.0, rect.size.x - 6.0, rect.size.y - 2.0), Color(color, 0.075))
	draw_rect(rect, Color(color, 0.82), false, 1.5)
	draw_circle(Vector2(rect.position.x + rect.size.x - 16.0, rect.position.y + 15.0), 3.0, color)
	_text_at(label, rect.position.x + 7.0, rect.position.y + rect.size.y * 0.62, 15, WHITE, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 14.0)

func _fa(value: String) -> String:
	var output := value
	var translations := {
		"NEXUS DEFENSE NETWORK": "فرماندهی شبکه دفاعی",
		"ASCENSION // DEFEND THE LAST LIGHT": "صعود // دفاع از آخرین روشنایی",
		"TACTICAL DEFENSE SYSTEM  //  WEB EDITION": "سامانه دفاع تاکتیکی // نسخه وب",
		"MISSION COMPLETE": "مأموریت با موفقیت انجام شد",
		"CORE BREACHED": "هسته مرکزی سقوط کرد",
		"RETURN TO COMMAND": "بازگشت به فرماندهی",
		"PERFECT DEFENSE BONUS ACTIVE": "پاداش دفاع بی‌نقص فعال است",
		"PERFECT DEFENSE  //  +55 BONUS CREDITS": "دفاع بی‌نقص // ۵۵ اعتبار پاداش",
		"EMP BURST // HOSTILES DISRUPTED": "موج الکترومغناطیسی // دشمنان مختل شدند",
		"ORBITAL STRIKE // NO HOSTILE TARGET": "حمله مداری // هدفی یافت نشد",
		"ORBITAL STRIKE // IMPACT CONFIRMED": "حمله مداری // اصابت تأیید شد",
		"OVERDRIVE // WEAPON SYSTEMS AT 175%": "شتاب سامانه‌ها // قدرت آتش ۱۷۵٪",
		"ENVIRONMENTAL ANOMALY // TAKE COVER": "ناهنجاری محیطی // پناه بگیرید",
		"WARNING // ELITE HOSTILE": "هشدار // دشمن ویژه",
		"WARNING // CHARGING": "هشدار // در حال شارژ",
		"HAZARD LOCK": "قفل خطر",
		"INSUFFICIENT CREDITS": "اعتبار کافی نیست",
		"DEPLOY NEXT WAVE": "آغاز موج بعدی",
		"SYSTEM PAUSED": "بازی متوقف شد",
		"RESTART RUN": "شروع دوباره نبرد",
		"RESUME": "ادامه بازی",
		"MAIN MENU": "منوی اصلی",
		"PERFECT DEFENSE": "دفاع بی‌نقص",
		"SECTOR CLEARED": "بخش پاک‌سازی شد",
		"INCOMING WAVE": "موج ورودی",
		"BOSS INBOUND": "غول در راه است",
		"BOSS DETECTED": "غول شناسایی شد",
		"THREAT NEUTRALIZED": "تهدید نابود شد",
		"THREAT CLASS": "رده تهدید",
		"BOSS PHASE": "فاز غول",
		"BOSS": "غول",
		"PHASE": "فاز",
		"ASCENDED": "تکامل‌یافته",
		"WARNING": "هشدار",
		"CHARGING": "در حال شارژ",
		"MATRIX CHARGE": "شارژ ماتریس",
		"IMPACT WARNING": "هشدار برخورد",
		"JAM FIELD CHARGING": "میدان اخلال در حال شارژ",
		"FREEZE WARNING": "هشدار انجماد",
		"REALITY BREACH IMMINENT": "شکاف واقعیت در آستانه گشایش",
		"SPAWN MATRIX": "ماتریس تکثیر",
		"SHOCKWAVE": "موج ضربه‌ای",
		"SIGNAL JAM": "اختلال سیگنال",
		"FREEZE PULSE": "تپش انجماد",
		"REALITY BREACH": "شکاف واقعیت",
		"ARC PULSE": "تپش قوسی",
		"ORBITAL BOMBARDMENT": "بمباران مداری",
		"GRAVITIC SURGE": "موج گرانشی",
		"WHITEOUT FRONT": "توفان سفید",
		"SATELLITE STRIKE": "حمله ماهواره‌ای",
		"BEST DEFENSE": "بهترین دفاع",
		"CAREER RUNS": "تعداد نبردها",
		"TOTAL ELIMINATIONS": "مجموع نابودی‌ها",
		"RUN ELIMINATIONS": "نابودی‌های این نبرد",
		"DEFEND THE LAST LIGHT": "از آخرین روشنایی دفاع کن",
		"NEXUS CITY": "شهر نکسوس",
		"IRON DISTRICT": "منطقه آهن",
		"VOID WASTELAND": "برهوت خلأ",
		"FROST SECTOR": "بخش یخبندان",
		"ORBITAL CORE": "هسته مداری",
		"BOSS RUSH": "یورش غول‌ها",
		"CAMPAIGN": "پویش داستانی",
		"ENDLESS": "بقای بی‌پایان",
		"CHALLENGE": "چالش تاکتیکی",
		"PULSE": "پالس",
		"CRYO": "سرما",
		"PLASMA": "پلاسما",
		"RAIL": "ریل",
		"TESLA": "تسلا",
		"ARTILLERY": "توپخانه",
		"SINGULARITY": "تکینگی",
		"DRONE": "پهپاد",
		"HARVESTER": "دروگر",
		"IRON_DEVOURER": "بلعنده آهن",
		"IRON DEVOURER": "بلعنده آهن",
		"NULL EMPRESS": "ملکه خلأ",
		"FROST COLOSSUS": "غول یخی",
		"VOID TITAN": "تایتان خلأ",
		"HARVESTER": "دروگر",
		"NULL_EMPRESS": "ملکه خلأ",
		"FROST_COLOSSUS": "غول یخی",
		"VOID_TITAN": "تایتان خلأ",
		"RUNNER": "شتاب‌گر",
		"CRAWLER": "خزنده",
		"BRUTE": "سنگین‌وزن",
		"PHANTOM": "شبح",
		"WRAITH": "روح سرگردان",
		"LEECH": "مکنده",
		"SPLITTER": "شکافنده",
		"SHIELDBEARER": "سپر‌دار",
		"FRAGMENT": "پاره‌تن",
		"OVERDRIVE": "شتاب",
		"UPGRADE": "ارتقا",
		"UPGRADED TO": "به سطح ارتقا یافت",
		"CREDITS": "اعتبار",
		"NEXUS": "نکسوس",
		"VOID": "خلأ",
		"FROST": "یخ",
		"ORBITAL": "مداری",
		"EMP": "اختلال",
		"STUN": "اختلال",
		"8 SEC": "۸ ثانیه",
		"STRIKE": "حمله",
		"READY": "آماده",
		"PAUSE": "مکث",
		"AUDIO": "صدا",
		"SPEED": "سرعت",
		"CORE": "هسته",
		"WAVE": "موج",
		"CR": "اعتبار",
		"MK.": "سطح ",
		"ELITE HOSTILE": "دشمن ویژه",
		"HOSTILES": "دشمنان",
		"HOSTILE": "دشمن",
		"DEFENSE": "دفاع",
		"COMMAND": "فرماندهی",
		"MENU": "منو"
	}
	for source in translations.keys():
		output = output.replace(str(source), str(translations[source]))
	if output.begins_with("M") and output.length() <= 3 and output.substr(1).is_valid_int():
		output = "سطح " + output.substr(1)
	var persian_digits := ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"]
	for digit in range(10):
		output = output.replace(str(digit), persian_digits[digit])
	return output

func _text(value: String, y: float, size: int, color: Color, align: HorizontalAlignment, width: float) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(0, y), _fa(value), align, width, size, color)

func _text_at(value: String, x: float, y: float, size: int, color: Color, align: HorizontalAlignment, width: float) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y), _fa(value), align, width, size, color)
