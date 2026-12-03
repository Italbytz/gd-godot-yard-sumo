class_name CatapultTowerArena
extends "res://scripts/arenas/base_arena.gd"

## Catapult Tower Arena (inspiriert von Arena-Tower / CATAPULT + TURRET01..04)
## Zentrales Sprung-Katapult und 4 rotierende Eck-Türme.

var _turret_arms: Array[Node3D] = []
var _catapult_pad: MeshInstance3D
var _cooldowns: Dictionary = {}
var _time_s: float = 0.0

func _init() -> void:
	arena_name = "CATAPULT TOWER"
	arena_description = "Zentrales Katapult katapultiert Kugeln in die Luft — 4 Türme fegen über das Deck!"

func _ready() -> void:
	_build_platform()
	_build_catapult_and_turrets()

func _build_platform() -> void:
	var body = StaticBody3D.new()
	body.name = "TowerPlatform"
	body.position = Vector3(0, -RollConfig.ARENA_HEIGHT * 0.5, 0)

	var phys = PhysicsMaterial.new()
	phys.friction = RollConfig.ARENA_FRICTION
	phys.bounce = 0.3
	body.physics_material_override = phys

	var col = CollisionShape3D.new()
	var cyl_shape = CylinderShape3D.new()
	cyl_shape.radius = RollConfig.ARENA_RADIUS
	cyl_shape.height = RollConfig.ARENA_HEIGHT
	col.shape = cyl_shape
	body.add_child(col)

	var mesh_inst = MeshInstance3D.new()
	var cyl_mesh = CylinderMesh.new()
	cyl_mesh.top_radius = RollConfig.ARENA_RADIUS
	cyl_mesh.bottom_radius = RollConfig.ARENA_RADIUS
	cyl_mesh.height = RollConfig.ARENA_HEIGHT
	mesh_inst.mesh = cyl_mesh
	mesh_inst.material_override = get_surface_material("wood", Color(1.0, 0.90, 0.82))
	body.add_child(mesh_inst)

	var rim = MeshInstance3D.new()
	var torus = CylinderMesh.new()
	torus.top_radius = RollConfig.ARENA_RADIUS + 0.05
	torus.bottom_radius = RollConfig.ARENA_RADIUS + 0.05
	torus.height = RollConfig.ARENA_HEIGHT * 0.4
	rim.mesh = torus
	rim.position = Vector3(0, RollConfig.ARENA_HEIGHT * 0.35, 0)
	rim.material_override = get_surface_material("metal_rim")
	body.add_child(rim)
	add_child(body)

func _build_catapult_and_turrets() -> void:
	_turret_arms.clear()
	_catapult_pad = MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 1.45
	pm.bottom_radius = 1.65
	pm.height = 0.14
	_catapult_pad.mesh = pm
	_catapult_pad.position = Vector3(0, 0.07, 0)
	_catapult_pad.material_override = get_surface_material("hazard_rotor")
	add_child(_catapult_pad)

	var mat_tower := get_surface_material("pivot")
	var mat_arm := get_surface_material("accent_knob")
	for i in range(4):
		var ang := float(i) * (TAU / 4.0) + PI * 0.25
		var pos := Vector3(cos(ang) * 4.5, 0.0, sin(ang) * 4.5)
		var turret := StaticBody3D.new()
		turret.position = pos + Vector3(0, 0.65, 0)
		var tcol := CollisionShape3D.new()
		var tcs := CylinderShape3D.new()
		tcs.radius = 0.48
		tcs.height = 1.3
		tcol.shape = tcs
		turret.add_child(tcol)

		var tm := MeshInstance3D.new()
		var tcm := CylinderMesh.new()
		tcm.top_radius = 0.45
		tcm.bottom_radius = 0.55
		tcm.height = 1.3
		tm.mesh = tcm
		tm.material_override = mat_tower
		turret.add_child(tm)
		add_child(turret)

		var arm_body := AnimatableBody3D.new()
		arm_body.sync_to_physics = false
		arm_body.position = pos + Vector3(0, 0.38, 0)
		var acol := CollisionShape3D.new()
		var abox := BoxShape3D.new()
		abox.size = Vector3(2.4, 0.35, 0.28)
		acol.shape = abox
		arm_body.add_child(acol)

		var amesh := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(2.4, 0.35, 0.28)
		amesh.mesh = am
		amesh.material_override = mat_arm
		arm_body.add_child(amesh)
		add_child(arm_body)
		_turret_arms.append(arm_body)

func reset_arena() -> void:
	_cooldowns.clear()
	_time_s = 0.0

func update_arena(delta: float, players: Array = []) -> void:
	_time_s += delta
	for i in range(_turret_arms.size()):
		var arm: Node3D = _turret_arms[i]
		if is_instance_valid(arm):
			var dir := 1.0 if (i % 2 == 0) else -1.0
			arm.rotate_y(1.65 * dir * delta)

	for id in _cooldowns.keys():
		_cooldowns[id] = maxf(0.0, float(_cooldowns[id]) - delta)

	if _catapult_pad:
		_catapult_pad.position.y = 0.07 + absf(sin(_time_s * 3.0)) * 0.05

	for p in players:
		if not is_instance_valid(p) or not (p is RigidBody3D):
			continue
		var rb := p as RigidBody3D
		var pid := rb.get_instance_id()
		if float(_cooldowns.get(pid, 0.0)) > 0.0:
			continue
		var flat := Vector2(rb.global_position.x, rb.global_position.z)
		if flat.length() < 1.45 and rb.global_position.y >= -0.2 and rb.global_position.y < 1.1:
			_cooldowns[pid] = 1.4
			var out_dir := flat.normalized() if flat.length() > 0.05 else Vector2(1.0, 0.0)
			rb.apply_central_impulse(Vector3(out_dir.x * 4.5, 9.2, out_dir.y * 4.5))
