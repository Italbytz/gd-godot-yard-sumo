class_name ElevatorLifterArena
extends "res://scripts/arenas/base_arena.gd"

## Elevator Lifter Arena (inspiriert von Arena-Up / LIFTER86 + 4 PLATFORM)
## Zwei gegenläufige Hebebühnen verändern laufend die Höhe und Kanten im Ring.

var _lifters: Array[Dictionary] = []
var _time_s: float = 0.0

func _init() -> void:
	arena_name = "ELEVATOR LIFTER"
	arena_description = "Gegenläufige Hebebühnen erzeugen wechselnde Rampen und Abbruchkanten!"

func _ready() -> void:
	_build_base_deck()
	_build_lifters()

func _build_base_deck() -> void:
	var body = StaticBody3D.new()
	body.name = "LifterBaseDeck"
	body.position = Vector3(0, -RollConfig.ARENA_HEIGHT * 0.5, 0)

	var phys = PhysicsMaterial.new()
	phys.friction = RollConfig.ARENA_FRICTION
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
	mesh_inst.material_override = get_surface_material("wood", Color(0.86, 0.92, 0.98))
	body.add_child(mesh_inst)
	add_child(body)

func _build_lifters() -> void:
	_lifters.clear()
	var mat_lift := get_surface_material("hazard_rotor")
	var offsets := [Vector3(-3.0, 0.0, 0.0), Vector3(3.0, 0.0, 0.0)]
	for i in range(offsets.size()):
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.position = offsets[i] + Vector3(0, -0.25, 0)

		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 2.15
		cs.height = 0.65
		col.shape = cs
		body.add_child(col)

		var mesh := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.15
		cm.bottom_radius = 2.25
		cm.height = 0.65
		mesh.mesh = cm
		mesh.material_override = mat_lift
		body.add_child(mesh)
		add_child(body)

		_lifters.append({"node": body, "phase": float(i) * PI})

func reset_arena() -> void:
	_time_s = 0.0

func update_arena(delta: float, _players: Array = []) -> void:
	_time_s += delta
	for entry in _lifters:
		var node: AnimatableBody3D = entry["node"]
		if is_instance_valid(node):
			var wave := sin(_time_s * 1.45 + entry["phase"])
			node.position.y = lerpf(-0.22, 0.85, wave * 0.5 + 0.5)
