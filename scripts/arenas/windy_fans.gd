class_name WindyFansArena
extends "res://scripts/arenas/base_arena.gd"

## Windy Fans Arena (inspiriert von Arena-Expert / FAN01..03)
## 3 Ventilator-Türme erzeugen spürbare Windböen über dem Ring.

var _fan_blades: Array[Node3D] = []
var _fan_zones: Array[Dictionary] = []
var _time_s: float = 0.0

func _init() -> void:
	arena_name = "WINDY FANS"
	arena_description = "3 rotierende Wind-Turbinen drücken Kugeln gefährlich in Richtung Abgrund!"

func _ready() -> void:
	_build_platform()
	_build_fans()

func _build_platform() -> void:
	var body = StaticBody3D.new()
	body.name = "WindyPlatform"
	body.position = Vector3(0, -RollConfig.ARENA_HEIGHT * 0.5, 0)

	var phys = PhysicsMaterial.new()
	phys.friction = RollConfig.ARENA_FRICTION * 0.9
	phys.bounce = 0.25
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
	mesh_inst.material_override = get_surface_material("wood", Color(0.88, 0.96, 1.0))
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

func _build_fans() -> void:
	_fan_blades.clear()
	_fan_zones.clear()
	var mat_metal := get_surface_material("metal_rim")
	var mat_blade := get_surface_material("hazard_rotor")

	for i in range(3):
		var ang := float(i) * (TAU / 3.0) + PI * 0.16
		var pos := Vector3(cos(ang) * 4.1, 0.0, sin(ang) * 4.1)
		# Tangential + slightly outward wind direction
		var wind_dir := Vector3(-sin(ang) * 0.72 + cos(ang) * 0.69, 0.0, cos(ang) * 0.72 + sin(ang) * 0.69).normalized()

		var tower := StaticBody3D.new()
		tower.position = pos + Vector3(0, 0.6, 0)
		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.45
		cs.height = 1.2
		col.shape = cs
		tower.add_child(col)

		var base_m := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.42
		bm.bottom_radius = 0.52
		bm.height = 1.2
		base_m.mesh = bm
		base_m.material_override = mat_metal
		tower.add_child(base_m)

		var rotor := Node3D.new()
		rotor.position = Vector3(0, 0.45, 0)
		rotor.look_at_from_position(Vector3.ZERO, wind_dir, Vector3.UP)
		for b in range(2):
			var blade := MeshInstance3D.new()
			var bmesh := BoxMesh.new()
			bmesh.size = Vector3(1.5, 0.16, 0.06)
			blade.mesh = bmesh
			blade.rotation.z = float(b) * (PI * 0.5)
			blade.material_override = mat_blade
			rotor.add_child(blade)
		tower.add_child(rotor)
		add_child(tower)

		_fan_blades.append(rotor)
		_fan_zones.append({"pos": pos, "dir": wind_dir})

func update_arena(delta: float, players: Array = []) -> void:
	_time_s += delta
	for r in _fan_blades:
		if is_instance_valid(r):
			r.rotate_z(11.0 * delta)

	var gust := 1.0 + sin(_time_s * 2.1) * 0.3
	for p in players:
		if not is_instance_valid(p) or not (p is RigidBody3D):
			continue
		var rb := p as RigidBody3D
		if rb.global_position.y < -0.5:
			continue
		for fz in _fan_zones:
			var dist := Vector2(rb.global_position.x - fz["pos"].x, rb.global_position.z - fz["pos"].z).length()
			if dist < 4.8:
				var falloff := clampf(1.0 - dist / 4.8, 0.2, 1.0)
				rb.apply_central_force(fz["dir"] * 13.5 * falloff * gust)
