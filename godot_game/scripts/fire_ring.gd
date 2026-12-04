extends Node3D

const RADIUS := 10.0
const DURATION := 4.0

var _t := 0.0
var _tick := 0.0
var _ring: MeshInstance3D


func _ready() -> void:
	_build()
	_damage_tick()


func _build() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.45, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1, 0.5, 0.12)
	mat.emission_energy_multiplier = 4.0
	var torus := TorusMesh.new()
	torus.inner_radius = RADIUS - 0.5
	torus.outer_radius = RADIUS + 0.3
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = mat
	_ring.position.y = 0.12
	add_child(_ring)

	var fire := CPUParticles3D.new()
	fire.amount = 150
	fire.lifetime = 0.9
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	fire.emission_ring_axis = Vector3.UP
	fire.emission_ring_radius = RADIUS
	fire.emission_ring_inner_radius = RADIUS - 1.2
	fire.emission_ring_height = 0.2
	fire.direction = Vector3.UP
	fire.spread = 12.0
	fire.initial_velocity_min = 2.0
	fire.initial_velocity_max = 4.5
	fire.gravity = Vector3(0, 2.5, 0)
	fire.scale_amount_min = 0.5
	fire.scale_amount_max = 1.3
	var fmesh := SphereMesh.new()
	fmesh.radius = 0.22
	fmesh.height = 0.44
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1, 0.5, 0.1)
	fmat.emission_enabled = true
	fmat.emission = Color(1, 0.4, 0.05)
	fmat.emission_energy_multiplier = 3.0
	fmesh.material = fmat
	fire.mesh = fmesh
	fire.emitting = true
	add_child(fire)

	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.5, 0.2)
	light.light_energy = 4.0
	light.omni_range = RADIUS + 2.0
	light.position.y = 1.5
	add_child(light)


func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 0.001)
	_t += dt
	_tick += dt
	if _ring:
		var pulse := 1.0 + 0.04 * sin(_t * 12.0)
		_ring.scale = Vector3(pulse, 1.0, pulse)
	if _tick >= 1.0:
		_tick -= 1.0
		_damage_tick()
	if _t >= DURATION:
		var tw := create_tween()
		tw.tween_callback(queue_free)


func _damage_tick() -> void:
	for s in get_tree().get_nodes_in_group("slimes"):
		if not is_instance_valid(s):
			continue
		var dx: float = s.global_position.x - global_position.x
		var dz: float = s.global_position.z - global_position.z
		if sqrt(dx * dx + dz * dz) <= RADIUS and s.has_method("damage"):
			var amount: int = maxi(1, int(ceil(float(s.max_hp) * 0.5)))
			var killed: bool = s.damage(amount)
			Fx.flash(s.global_position + Vector3.UP * 0.4, Color(1, 0.5, 0.1), 3.0, 4.0, 0.15)
			if killed:
				Game.add_kill(false)
