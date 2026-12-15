class_name Player extends Node3D

const Arena := preload("res://arena.gd")

const ACCELERATION := 12 * 60
const FRICTION := 5 * 60
const MAX_SPEED := 6000
const MAX_FALL_SPEED := 400
const GRAVITY := 10 * 60
const JUMP_SPEED := 9000

@export var id : int
@export var last_hit_by : int

@export var controller : CharacterController

@export var color := Color.WHITE
@export var spawn := Vector3i.ZERO

var on_ground : bool  = false;
var bumped : bool = false;
var bump_force : FVector3

func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	controller.body_collided.connect(_on_body_collided)
	$Graphics/Armature/Skeleton3D/Sphere.material_override = material
	respawn()
	

func respawn(offset := 0) -> void:
	var fixed_spawn : FVector3 = FVector3.new()
	fixed_spawn.from_int(spawn.x, spawn.y, spawn.z)
	fixed_spawn.add_int(offset, 0, 0)
	fixed_spawn.divide_single_int(Arena.SUBUNITS)
	controller.set_fixed_position(fixed_spawn)
	controller.set_linear_velocity(FVector3.ZERO())
	on_ground = false
	bumped = false
	bump_force = FVector3.new()
	var final_pos = Vector3(controller.get_fixed_position().x_to_float(), controller.get_fixed_position().y_to_float(), controller.get_fixed_position().z_to_float())	
	position = final_pos
	
	Gekko.teleport(self)


func _gekko_tick(input: GekkoInput) -> void:
	on_ground = controller.on_floor()
	var acc : FixedGD = FixedGD.new()
	acc.add_int(ACCELERATION)
	acc.divide_int(Arena.SUBUNITS)
	
	var fri : FixedGD = FixedGD.new()
	fri.add_int(FRICTION)
	fri.divide_int(Arena.SUBUNITS)
	
	var grav : FixedGD = FixedGD.new()
	grav.add_int(GRAVITY)
	grav.divide_int(Arena.SUBUNITS)
	
	var dir : FVector2 = FVector2.new()
	dir.from_int(input.get_axis(&"move_x"), input.get_axis(&"move_z"))
	var scaled_dir : FVector2 = FVector2.new()
	scaled_dir.from_int(input.get_axis(&"move_x"), input.get_axis(&"move_z"))
	scaled_dir = scaled_dir.normalized()
	scaled_dir.multiply_single_int(MAX_SPEED)
	scaled_dir.divide_single_int(Arena.SUBUNITS)
	
	var vel : FVector2 = FVector2.new()
	vel.set_x(controller.get_linear_velocity().get_x())
	vel.set_y(controller.get_linear_velocity().get_z())
	if FixedMath.length_2d(dir).greater(FixedGD.ZERO()):
		vel = FixedMath.move_towards_2d(vel, scaled_dir, acc)
	else:
		vel = FixedMath.move_towards_2d(vel, FVector2.ZERO(), fri)
	var y_vel : FixedGD = controller.get_linear_velocity().get_y()

	if on_ground:
		y_vel.from_int(-100)
		y_vel.divide_int(Arena.SUBUNITS)
		if input.is_just_pressed(&"jump"):
			y_vel.from_int(JUMP_SPEED)
			y_vel.divide_int(Arena.SUBUNITS)
	else:
		y_vel.subtract(grav)
	
	var final_vel : FVector3 = FVector3.new()
	final_vel.set_value(vel.get_x(), y_vel, vel.get_y())
	controller._move(final_vel)
	
	var rot : FixedGD = FixedGD.new()
	if FixedMath.length_2d(dir).greater(FixedGD.ZERO()):
		var vel_nor = vel.normalized()
		rot = FixedMath.atan2(vel_nor.get_x(), vel_nor.get_y())
		controller.get_fixed_rotation().set_y(FixedMath.rad2deg(rot))
	
	var final_pos = Vector3(controller.get_fixed_position().x_to_float(), controller.get_fixed_position().y_to_float(), controller.get_fixed_position().z_to_float())
	var final_rot = Vector3(0.0, controller.get_fixed_rotation().y_to_float(), 0.0)
	position = final_pos
	rotation_degrees = final_rot

func _on_body_collided(collided_with: FixedBody, collision: CollisionResult) -> void:
	var collided_parent = collided_with.get_parent() as Player
	if collided_parent == null: return
	
	var dir = collision.get_normal()
	dir.set_y(FixedGD.ZERO())
	dir = dir.normalized()
	var vel = FixedMath.length_3d(controller.get_linear_velocity())
	dir.multiply_single(vel)
	dir.multiply_single(FixedGD.MINUS_ONE())
	collided_parent.bumped = true
	collided_parent.bump_force = dir
	last_hit_by = collided_parent.id
	pass

func get_sync_state() -> PackedInt64Array:
	var lin_vel = controller.get_linear_velocity()
	var fx_pos = controller.get_fixed_position()
	var fx_rot = controller.get_fixed_rotation()
	return [
		lin_vel.x_raw_value(),
		lin_vel.y_raw_value(),
		lin_vel.z_raw_value(),
		fx_pos.x_raw_value(),
		fx_pos.y_raw_value(),
		fx_pos.z_raw_value(),
		bump_force.x_raw_value(),
		bump_force.y_raw_value(),
		bump_force.z_raw_value(),
		fx_rot.y_raw_value()
	]

func set_sync_state(value: PackedInt64Array) -> void:
	var new_vec = FVector3.new()
	new_vec.from_raw_value(value[0], value[1], value[2])
	controller.set_linear_velocity(new_vec)
	new_vec.from_raw_value(value[3], value[4], value[5])
	controller.set_fixed_position(new_vec)
	bump_force.from_raw_value(value[6], value[7], value[8])
	new_vec.from_raw_value(0, value[9], 0)
	controller.set_fixed_rotation(new_vec)

func _gekko_save(state: Dictionary) -> void:
	state.controller = get_sync_state()
	state.last_hit = last_hit_by
	state.grounded = on_ground
	state.bumped = bumped
	pass

func _gekko_load(state: Dictionary) -> void:
	set_sync_state(state.controller)
	last_hit_by = state.last_hit
	on_ground = state.grounded
	bumped = state.bumped
	pass
