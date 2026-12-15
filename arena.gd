extends Node3D

const PlayerScene := preload("res://player.tscn")

const SUBUNITS := 1000
const PLATFORM_RADIUS := 8 * SUBUNITS
const PLAYER_RADIUS := SUBUNITS / 2
const PLAYER_HEIGHT := 1800
const FALL_LIMIT := -8 * SUBUNITS
const DROP_HEIGHT := 3 * SUBUNITS
const RESPAWN_SPREAD := SUBUNITS
const SPAWNS: Array[Vector2i] = [
	Vector2i(5000, 0), Vector2i(3536, 3536), Vector2i(0, 5000), Vector2i(-3536, 3536),
	Vector2i(-5000, 0), Vector2i(-3536, -3536), Vector2i(0, -5000), Vector2i(3536, -3536),
]
const COLORS: Array[Color] = [
	Color("e05a5a"), Color("5a8ee0"), Color("5ac46b"), Color("e0c45a"),
	Color("b05ae0"), Color("5ad4d4"), Color("e08a3c"), Color("e8e8e8"),
]

var scores := PackedInt32Array()
#var last_hit_by := PackedInt32Array()
var players: Array[Player] = []

var world : PhysicsWorld

@export var stage : Array[FixedBody]

static func is_over_platform(point: Vector3i) -> bool:
	return point.x * point.x + point.z * point.z <= PLATFORM_RADIUS * PLATFORM_RADIUS


static func integer_sqrt(value: int) -> int:
	var root := 0
	var bit := 1 << 62
	while bit > value:
		bit >>= 2

	while bit != 0:
		if value >= root + bit:
			value -= root + bit
			root = (root >> 1) + bit
		else:
			root >>= 1
		bit >>= 2

	return root


func spawn_players(count: int) -> void:
	world = PhysicsWorld.new()
	scores.resize(count)
	scores.fill(0)
	#last_hit_by.resize(count)
	#last_hit_by.fill(-1)
	
	for col in stage:
		world.add_body(col)

	for index in count:
		var spot := SPAWNS[index * SPAWNS.size() / count]
		var player: Player = PlayerScene.instantiate() as Player
		player.name = "Player%d" % (index + 1)
		player.color = COLORS[index]
		player.spawn = Vector3i(spot.x, DROP_HEIGHT, spot.y)
		player.id = index
		player.last_hit_by = -1
		player.get_node("GekkoSync").player = index
		add_child(player)
		players.append(player)
		world.add_body(player.controller as FixedBody)


func _gekko_tick(_input: GekkoInput) -> void:
	world.simulate(60, 2)
	
	for index in players.size():
		if players[index].bumped:
			players[index].controller._move(players[index].bump_force)
			players[index].bumped = false


func _on_death_plane_body_collided(collided_with: FixedBody, _collision: CollisionResult) -> void:
	var player = collided_with.get_parent() as Player
	if player == null: return
	
	if player.last_hit_by >= 0:
		scores[player.last_hit_by] += 1
		player.last_hit_by = -1
	player.respawn(Gekko.randi_range(-RESPAWN_SPREAD, RESPAWN_SPREAD))
