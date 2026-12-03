class_name SkyPopupsArena
extends "res://scripts/arenas/base_arena.gd"

## Sky Pop-Ups Arena (inspiriert von Arena-Sky / EDGECYLINDER + POPCYLINDER)
## Rhythmisch ausfahrende Zylinder-Hindernisse und Rand-Puffer.

var _popups: Array[Dictionary] = []
var _time_s: float = 0.0

func _init() -> void:
	arena_name = "SKY POP-UPS"
	arena_description = "Ausfahrende Pop-Up-Zylinder in Wellen und Rand-Puffer auf der Himmelsplattform!"

func _ready() -> void:
	_build_platform()
	_build_popups()

func _build_platform() -> void:
	var body = StaticBody3D.new()
	body.name = "SkyPlatform"
	body.position = Vector3(0, -RollConfig.ARENA_HEIGHT * 0.5, 0)

	var phys = PhysicsMaterial.new()
	phys.friction = RollConfig.ARENA_FRICTION * 0.92
	phys.bounce = 0.35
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
	mesh_inst.material_override = get_surface_material("metal_rim", Color(0.75, 0.90, 1.05))
	body.add_child(mesh_inst)

	# 8 Edge Cylinders around the outer rim (leave gaps to knock opponents off!)
	var post_mat := get_surface_material("accent_knob")
	for i in range(8):
		var ang := float(i) * (TAU / 8.0)
		var post := StaticBody3D.new()
		post.position = Vector3(cos(ang) * (RollConfig.ARENA_RADIUS - 0.35), RollConfig.ARENA_HEIGHT * 0.5 + 0.45, sin(ang) * (RollConfig.ARENA_RADIUS - 0.35))
		var pcol := CollisionShape3D.new()
		var pcs := CylinderShape3D.new()
		pcs.radius = 0.35
		pcs.height = 0.9
		pcol.shape = pcs
		post.add_child(pcol)
		var pm := MeshInstance3D.new()
		var pcm := CylinderMesh.new()
		pcm.top_radius = 0.35
		pcm.bottom_radius = 0.35
		pcm.height = 0.9
		pm.mesh = pcm
		pm.material_override = post_mat
		post.add_child(pm)
		body.add_child(post)

	add_child(body)

func _build_popups() -> void:
	_popups.clear()
	var mat_pop := get_surface_material("hazard_rotor")
	for i in range(8):
		var ang := float(i) * (TAU / 8.0) + PI * 0.125
		var rad := 2.4 if (i % 2 == 0) else 4.3
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.position = Vector3(cos(ang) * rad, -0.5, sin(ang) * rad)

		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.55
		cs.height = 1.2
		col.shape = cs
		body.add_child(col)

		var mesh := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.55
		cm.bottom_radius = 0.55
		cm.height = 1.2
		mesh.mesh = cm
		mesh.material_override = mat_pop
		body.add_child(mesh)
		add_child(body)

		_popups.append({"node": body, "phase": float(i % 2) * PI})

func reset_arena() -> void:
	_time_s = 0.0

func update_arena(delta: float, _players: Array = []) -> void:
	_time_s += delta
	for entry in _popups:
		var node: AnimatableBody3D = entry["node"]
		if is_instance_valid(node):
			var wave := sin(_time_s * 2.2 + entry["phase"])
			node.position.y = lerpf(-0.62, 0.42, clampf(wave * 0.5 + 0.5, 0.0, 1.0))
