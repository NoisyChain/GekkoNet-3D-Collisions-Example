class_name CharacterController extends FixedBody

@export var max_floor_angle : int = 45

var floor_index : int = -1
var floor_normal_dirty : FVector3

func on_floor() -> bool:
	return colliders[0].collision_flags & FixedCollider.FLAGS_BELOW

func on_walls() -> bool:
	return colliders[0].collision_flags & FixedCollider.FLAGS_WALLS

func floor_normal() -> FVector3:
	return floor_normal_dirty.correct()

func floor_angle() -> FixedGD:
	return FixedMath.rad2deg(FixedMath.get_angle_3d(FVector3.UP(), floor_normal()))

func _ready() -> void:
	floor_normal_dirty = FVector3.new()
	#body_collided.connect(_process_surfaces)

func _move(vel : FVector3) -> void:
	set_linear_velocity(vel)
	#floor_index = -1
	#floor_normal_dirty = FVector3.ZERO()


func _process_surfaces(collided_with: FixedBody, collision: CollisionResult) -> void:
	var err : FixedGD = FixedGD.new()
	err.from_float(0.1)
	var surface_dot : FixedGD = FixedMath.dot_3d(collision.get_normal(), FVector3.UP())
	var surface_angle : FixedGD = FixedMath.rad2deg(FixedMath.get_angle_3d(collision.get_normal(), FVector3.UP()))
	# Check floor
	var max_angle = FixedGD.new()
	max_angle.from_int(max_floor_angle)
	max_angle.add(FixedGD.ONE())
	if on_floor() and surface_dot.greater(err):
		if on_walls() and surface_angle.greater(max_angle):
			return
		floor_index = collided_with.get_body_id()
		floor_normal_dirty = collision.get_normal()
