extends Node3D
class_name NeonSiegeArena3D

const WORLD_SCALE := 45.0
const FLOOR_SIZE := Vector2(12.0, 21.34)

var game: Node
var camera: Camera3D
var environment: WorldEnvironment
var accent := Color("#32e6ff")
var active_map := -1
var tower_nodes: Dictionary = {}
var enemy_nodes: Dictionary = {}
var projectile_nodes: Dictionary = {}
var effect_nodes: Dictionary = {}
var slot_nodes: Array[Node3D] = []
var core_node: Node3D
var hazard_node: Node3D
var clock := 0.0

func initialize(owner: Node) -> void:
	game = owner
	_build_world()

func _process(delta: float) -> void:
	clock += delta
	if game == null:
		return
	var map_index := int(game.call("_map_index"))
	if map_index != active_map:
		active_map = map_index
		_build_map(map_index)
	_sync_towers()
	_sync_enemies()
	_sync_projectiles()
	_sync_effects()
	_sync_core()
	_sync_hazard()

func screen_to_game(screen_position: Vector2) -> Vector2:
	if camera == null:
		return screen_position
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	if absf(direction.y) < 0.0001:
		return Vector2(-10000.0, -10000.0)
	var distance := -origin.y / direction.y
	if distance < 0.0:
		return Vector2(-10000.0, -10000.0)
	var point := origin + direction * distance
	return Vector2(270.0 + point.x * WORLD_SCALE, 480.0 + point.z * WORLD_SCALE)

func _world_position(point: Vector2, height: float = 0.0) -> Vector3:
	return Vector3((point.x - 270.0) / WORLD_SCALE, height, (point.y - 480.0) / WORLD_SCALE)

func _material(color: Color, glow: float = 0.0, metallic: float = 0.15, roughness: float = 0.38) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material

func _mesh(parent: Node3D, mesh: Mesh, material: Material, position: Vector3 = Vector3.ZERO, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	instance.scale = scale
	parent.add_child(instance)
	return instance

func _box(size: Vector3, color: Color, glow: float = 0.0) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

func _build_world() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#050a16")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#7696c5")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.48
	env.glow_bloom = 0.08
	world.environment = env
	add_child(world)
	environment = world

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-54.0, -28.0, 0.0)
	key_light.light_color = Color("#b7d8ff")
	key_light.light_energy = 1.15
	key_light.shadow_enabled = false
	add_child(key_light)

	camera = Camera3D.new()
	camera.position = Vector3(0.0, 27.0, 14.0)
	camera.fov = 44.0
	camera.near = 0.1
	camera.far = 120.0
	camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	add_child(camera)
	camera.current = true

	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = FLOOR_SIZE
	floor.mesh = plane
	floor.material_override = _material(Color("#081426"), 0.0, 0.28, 0.72)
	floor.position.y = -0.10
	add_child(floor)

	_build_grid()
	_build_city()
	_build_core()
	_build_map(0)
	active_map = 0

func _build_grid() -> void:
	var grid_material := _material(Color("#1a4562"), 0.45, 0.1, 0.7)
	for x in range(-6, 7):
		var line := _mesh(self, _box(Vector3(0.012, 0.012, 21.0), Color.WHITE), grid_material, Vector3(float(x), -0.045, 0.0))
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for z in range(-10, 11):
		var line := _mesh(self, _box(Vector3(12.0, 0.012, 0.012), Color.WHITE), grid_material, Vector3(0.0, -0.044, float(z)))
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_city() -> void:
	for i in range(18):
		var side := -1.0 if i % 2 == 0 else 1.0
		var depth := -9.0 + float(i / 2) * 2.0
		var width := 0.45 + float((i * 7) % 4) * 0.18
		var height := 1.1 + float((i * 13) % 7) * 0.34
		var building := Node3D.new()
		building.position = Vector3(side * (5.0 + width * 0.55), height * 0.5 - 0.02, depth)
		add_child(building)
		_mesh(building, _box(Vector3(width, height, 0.85), Color.WHITE), _material(Color("#101e35"), 0.0, 0.45, 0.5))
		var stripe := _mesh(building, _box(Vector3(width * 0.82, 0.035, 0.88), Color.WHITE), _material(accent, 1.2, 0.15, 0.3), Vector3(0.0, height * 0.27, 0.0))
		stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for floor_index in range(1, 4):
			var window := _mesh(building, _box(Vector3(0.07, 0.10, 0.025), Color.WHITE), _material(Color("#5fdfff"), 0.9, 0.0, 0.3), Vector3(0.0, -height * 0.35 + float(floor_index) * 0.18, 0.44))
			window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_map(map_index: int) -> void:
	slot_nodes.clear()
	for child in get_children():
		if child.name.begins_with("MapVisual"):
			child.queue_free()
	var map_paths := [
		[Vector2(270, 142), Vector2(270, 258), Vector2(128, 360), Vector2(128, 510), Vector2(410, 615), Vector2(410, 755)],
		[Vector2(270, 142), Vector2(270, 250), Vector2(405, 350), Vector2(405, 500), Vector2(140, 610), Vector2(140, 755)],
		[Vector2(270, 142), Vector2(130, 260), Vector2(130, 430), Vector2(410, 520), Vector2(410, 650), Vector2(410, 755)],
		[Vector2(270, 142), Vector2(420, 260), Vector2(420, 420), Vector2(120, 540), Vector2(120, 680), Vector2(410, 755)],
		[Vector2(270, 142), Vector2(270, 300), Vector2(120, 400), Vector2(120, 580), Vector2(410, 650), Vector2(410, 755)]
	]
	var accents := [Color("#32e6ff"), Color("#ff9b55"), Color("#c18aff"), Color("#7be8ff"), Color("#8bffbf")]
	accent = accents[map_index % accents.size()]
	var path: Array = map_paths[map_index % map_paths.size()]
	var track_material := _material(Color("#152b43"), 0.12, 0.32, 0.62)
	var edge_material := _material(accent, 1.5, 0.1, 0.3)
	for i in range(path.size() - 1):
		var a: Vector3 = _world_position(path[i], -0.012)
		var b: Vector3 = _world_position(path[i + 1], -0.012)
		var delta := b - a
		var middle := (a + b) * 0.5
		var segment := _mesh(self, _box(Vector3(0.82, 0.045, delta.length()), Color.WHITE), track_material, middle)
		segment.name = "MapVisualTrack%d" % i
		segment.rotation.y = atan2(delta.x, delta.z)
		var side := Vector3(-delta.z, 0.0, delta.x).normalized() * 0.39
		var rail := _mesh(self, _box(Vector3(0.035, 0.055, delta.length()), Color.WHITE), edge_material, middle + side + Vector3(0.0, 0.035, 0.0))
		rail.name = "MapVisualRail%d" % i
		rail.rotation.y = segment.rotation.y
		var rail_b := _mesh(self, _box(Vector3(0.035, 0.055, delta.length()), Color.WHITE), edge_material, middle - side + Vector3(0.0, 0.035, 0.0))
		rail_b.name = "MapVisualRailB%d" % i
		rail_b.rotation.y = segment.rotation.y

	var slot_positions := [Vector2(100, 245), Vector2(430, 260), Vector2(65, 430), Vector2(205, 555), Vector2(475, 545), Vector2(300, 690), Vector2(105, 700), Vector2(485, 690)]
	for i in range(slot_positions.size()):
		var pad := Node3D.new()
		pad.name = "MapVisualSlot%d" % i
		pad.position = _world_position(slot_positions[i], 0.015)
		add_child(pad)
		var base := CylinderMesh.new()
		base.top_radius = 0.31
		base.bottom_radius = 0.35
		base.height = 0.055
		_mesh(pad, base, _material(Color("#17324b"), 0.15), Vector3.ZERO)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.29
		ring.outer_radius = 0.315
		var ring_node := _mesh(pad, ring, _material(accent, 1.3), Vector3(0.0, 0.045, 0.0))
		ring_node.rotation.x = PI * 0.5
		slot_nodes.append(pad)

func _build_core() -> void:
	core_node = Node3D.new()
	add_child(core_node)
	var plinth := CylinderMesh.new()
	plinth.top_radius = 0.62
	plinth.bottom_radius = 0.72
	plinth.height = 0.24
	_mesh(core_node, plinth, _material(Color("#132f4d"), 0.35), Vector3(0.0, 0.10, 0.0))
	var orb := SphereMesh.new()
	orb.radius = 0.34
	orb.height = 0.68
	_mesh(core_node, orb, _material(Color("#35dfff"), 2.8, 0.15, 0.18), Vector3(0.0, 0.72, 0.0))
	for radius in [0.52, 0.72, 0.91]:
		var torus := TorusMesh.new()
		torus.inner_radius = float(radius) - 0.025
		torus.outer_radius = float(radius) + 0.025
		var ring := _mesh(core_node, torus, _material(Color("#8befff"), 2.0), Vector3(0.0, 0.62, 0.0))
		ring.rotation.x = PI * 0.5
		ring.name = "CoreRing%d" % int(radius * 100.0)

func _sync_core() -> void:
	if core_node == null:
		return
	var state_name := str(game.get("state"))
	var position := Vector2(270, 355) if state_name == "menu" or state_name == "victory" or state_name == "game_over" else Vector2(410, 755)
	core_node.position = _world_position(position)
	core_node.visible = true
	for child in core_node.get_children():
		if child.name.begins_with("CoreRing"):
			child.rotation.y += 0.006

func _sync_towers() -> void:
	var towers: Array = game.get("towers")
	var live_ids: Dictionary = {}
	for tower in towers:
		var uid := int(tower.get("visual_id", -1))
		live_ids[uid] = true
		if not tower_nodes.has(uid):
			tower_nodes[uid] = _create_tower(tower)
		var node: Node3D = tower_nodes[uid]
		node.position = _world_position(tower.pos)
		var turret: Node3D = node.get_node("Turret")
		turret.rotation.y = -float(tower.angle) - PI * 0.5
		var barrel: MeshInstance3D = turret.get_node("Barrel")
		barrel.position.z = -0.30 - float(tower.get("recoil", 0.0)) * 1.5
		var glow: MeshInstance3D = turret.get_node("Muzzle")
		glow.visible = float(tower.get("muzzle", 0.0)) > 0.0
		var range_ring: MeshInstance3D = node.get_node("RangeRing")
		var selected_index := int(game.get("selected_slot"))
		range_ring.visible = selected_index >= 0 and selected_index < towers.size() and towers[selected_index] == tower
	for uid in tower_nodes.keys():
		if not live_ids.has(uid):
			tower_nodes[uid].queue_free()
			tower_nodes.erase(uid)

func _create_tower(tower: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Tower_%d" % int(tower.get("visual_id", 0))
	add_child(root)
	var color: Color = tower.color
	var base := CylinderMesh.new()
	base.top_radius = 0.34
	base.bottom_radius = 0.43
	base.height = 0.20
	_mesh(root, base, _material(Color("#142b43"), 0.25, 0.65), Vector3(0.0, 0.12, 0.0))
	var collar := CylinderMesh.new()
	collar.top_radius = 0.24
	collar.bottom_radius = 0.31
	collar.height = 0.20
	_mesh(root, collar, _material(color, 1.1), Vector3(0.0, 0.29, 0.0))
	var turret := Node3D.new()
	turret.name = "Turret"
	turret.position.y = 0.52
	root.add_child(turret)
	var body := _mesh(turret, _box(Vector3(0.47, 0.28, 0.48), Color.WHITE), _material(Color("#213e5b"), 0.2, 0.72), Vector3(0.0, 0.0, 0.0))
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.075
	barrel.bottom_radius = 0.10
	barrel.height = 0.62
	var barrel_node := _mesh(turret, barrel, _material(color, 1.7, 0.45), Vector3(0.0, 0.0, -0.34))
	barrel_node.name = "Barrel"
	barrel_node.rotation.x = PI * 0.5
	var muzzle := _mesh(turret, SphereMesh.new(), _material(Color.WHITE, 2.5), Vector3(0.0, 0.0, -0.66), Vector3(0.13, 0.13, 0.13))
	muzzle.name = "Muzzle"
	muzzle.visible = false
	var torus := TorusMesh.new()
	torus.inner_radius = 0.78
	torus.outer_radius = 0.81
	var ring := _mesh(root, torus, _material(color, 0.9), Vector3(0.0, 0.035, 0.0))
	ring.name = "RangeRing"
	ring.rotation.x = PI * 0.5
	ring.scale = Vector3.ONE * (float(tower.range) / 45.0)
	return root

func _sync_enemies() -> void:
	var enemies: Array = game.get("enemies")
	var live_ids: Dictionary = {}
	for enemy in enemies:
		var uid := int(enemy.get("visual_id", -1))
		live_ids[uid] = true
		if not enemy_nodes.has(uid):
			enemy_nodes[uid] = _create_enemy(enemy)
		var root: Node3D = enemy_nodes[uid]
		var point: Vector2 = game.call("_path_pos", float(enemy.progress))
		root.position = _world_position(point, 0.0)
		var body: Node3D = root.get_node("Body")
		var pulse := 1.0 + sin(float(enemy.anim) * 5.0) * 0.055
		body.scale = Vector3.ONE * (1.0 if enemy.boss else 0.78) * pulse
		body.position.y = 0.48 + (0.24 if enemy.flying else 0.0) + sin(float(enemy.anim) * 3.0) * 0.035
		body.rotation.y += 0.012
		root.visible = not bool(enemy.dead) or float(enemy.get("death_time", 0.0)) > 0.08
		if bool(enemy.dead):
			body.scale *= maxf(0.05, float(enemy.get("death_time", 0.0)) / 0.38)
		var bar: MeshInstance3D = root.get_node("HealthBar")
		bar.scale.x = maxf(0.025, float(enemy.hp) / maxf(1.0, float(enemy.max_hp)))
		bar.visible = not bool(enemy.dead)
	for uid in enemy_nodes.keys():
		if not live_ids.has(uid):
			enemy_nodes[uid].queue_free()
			enemy_nodes.erase(uid)

func _create_enemy(enemy: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Hostile_%d" % int(enemy.get("visual_id", 0))
	add_child(root)
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var color: Color = enemy.color
	var boss := bool(enemy.boss)
	if boss:
		var core := _mesh(body, SphereMesh.new(), _material(color, 1.8, 0.25, 0.22), Vector3(0.0, 0.0, 0.0), Vector3(1.25, 1.55, 1.15))
		var armor := _mesh(body, _box(Vector3(1.35, 0.32, 1.05), Color.WHITE), _material(color.darkened(0.42), 0.6, 0.72), Vector3(0.0, 0.22, 0.0))
		for side in [-1.0, 1.0]:
			var spike := _mesh(body, _box(Vector3(0.18, 1.0, 0.18), Color.WHITE), _material(color, 1.4), Vector3(side * 0.78, 0.12, 0.0))
			spike.rotation.z = side * -0.38
		var crown := _mesh(body, SphereMesh.new(), _material(Color.WHITE, 2.0), Vector3(0.0, 0.12, 0.62), Vector3(0.24, 0.24, 0.18))
	else:
		var shape := CapsuleMesh.new()
		shape.radius = 0.34
		shape.height = 0.82
		_mesh(body, shape, _material(color, 1.0, 0.25, 0.32), Vector3.ZERO)
		var visor := _mesh(body, _box(Vector3(0.36, 0.10, 0.12), Color.WHITE), _material(Color("#eaf8ff"), 1.4), Vector3(0.0, 0.13, 0.27))
		var fin := _mesh(body, _box(Vector3(0.12, 0.42, 0.16), Color.WHITE), _material(color.darkened(0.3), 0.8), Vector3(0.0, -0.25, -0.26))
		fin.rotation.x = -0.35
	var health := _mesh(root, _box(Vector3(0.72 if boss else 0.42, 0.045, 0.055), Color.WHITE), _material(Color("#ff6688"), 1.2), Vector3(0.0, 1.65 if boss else 1.05, 0.0))
	health.name = "HealthBar"
	return root

func _sync_projectiles() -> void:
	var shots: Array = game.get("projectiles")
	var live_ids: Dictionary = {}
	for shot in shots:
		var uid := int(shot.get("visual_id", -1))
		live_ids[uid] = true
		if not projectile_nodes.has(uid):
			var projectile := MeshInstance3D.new()
			projectile.name = "Shot_%d" % uid
			projectile.mesh = SphereMesh.new()
			projectile.scale = Vector3.ONE * 0.10
			projectile.material_override = _material(shot.color, 2.5, 0.05, 0.18)
			add_child(projectile)
			projectile_nodes[uid] = projectile
		var node: MeshInstance3D = projectile_nodes[uid]
		node.position = _world_position(shot.pos, 0.58)
	for uid in projectile_nodes.keys():
		if not live_ids.has(uid):
			projectile_nodes[uid].queue_free()
			projectile_nodes.erase(uid)

func _sync_effects() -> void:
	var effects: Array = game.get("effects")
	var live_ids: Dictionary = {}
	for effect in effects:
		if not bool(effect.get("ring", false)):
			continue
		var uid := int(effect.get("visual_id", -1))
		live_ids[uid] = true
		if not effect_nodes.has(uid):
			var root := Node3D.new()
			root.name = "ShockRing_%d" % uid
			add_child(root)
			var torus := TorusMesh.new()
			torus.inner_radius = 0.94
			torus.outer_radius = 1.0
			var ring := _mesh(root, torus, _material(effect.color, 2.2, 0.05, 0.25), Vector3(0.0, 0.07, 0.0))
			ring.rotation.x = PI * 0.5
			effect_nodes[uid] = root
		var node: Node3D = effect_nodes[uid]
		var ratio := clampf(float(effect.time) / maxf(0.01, float(effect.max_time)), 0.0, 1.0)
		var radius := lerpf(float(effect.start_radius), float(effect.end_radius), 1.0 - ratio) / WORLD_SCALE
		node.position = _world_position(effect.pos)
		node.scale = Vector3.ONE * maxf(0.03, radius)
	for uid in effect_nodes.keys():
		if not live_ids.has(uid):
			effect_nodes[uid].queue_free()
			effect_nodes.erase(uid)

func _sync_hazard() -> void:
	var hazard: Dictionary = game.get("active_hazard")
	if hazard.is_empty():
		if hazard_node != null:
			hazard_node.visible = false
		return
	if hazard_node == null:
		hazard_node = Node3D.new()
		hazard_node.name = "HazardTelegraph"
		add_child(hazard_node)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.94
		ring.outer_radius = 1.0
		var mesh := _mesh(hazard_node, ring, _material(accent, 2.2), Vector3(0.0, 0.055, 0.0))
		mesh.rotation.x = PI * 0.5
	hazard_node.visible = true
	hazard_node.position = _world_position(hazard.pos)
	var hazard_mesh: MeshInstance3D = hazard_node.get_child(0)
	var ratio := clampf(float(hazard.time) / maxf(0.01, float(hazard.max_time)), 0.0, 1.0)
	hazard_node.scale = Vector3.ONE * (float(hazard.radius) / WORLD_SCALE) * (0.72 + (1.0 - ratio) * 0.28)
