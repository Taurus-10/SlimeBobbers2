extends Node

func burst(pos: Vector3, color: Color, count: int = 16, speed: float = 6.0, life: float = 0.5) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = count
	p.lifetime = life
	p.explosiveness = 1.0
	p.spread = 180.0
	p.direction = Vector3.UP
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, -14.0, 0.0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.mesh = _droplet_mesh(0.09, color)
	scene.add_child(p)
	p.global_position = pos
	p.emitting = true
	_free_later(p, life + 0.4)


func flash(pos: Vector3, color: Color, energy: float = 4.0, rng: float = 6.0, time: float = 0.25) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = rng
	scene.add_child(light)
	light.global_position = pos
	var t := create_tween()
	t.tween_property(light, "light_energy", 0.0, time)
	t.tween_callback(light.queue_free)


func _droplet_mesh(radius: float, color: Color) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.5
	mesh.material = mat
	return mesh


func _free_later(node: Node, delay: float) -> void:
	var timer := get_tree().create_timer(delay)
	timer.timeout.connect(node.queue_free)
