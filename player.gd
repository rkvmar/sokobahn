extends Node2D

const CELL_SIZE := 16
const TRAIN_LENGTH := 3
const START_CELL := Vector2i(1, 1)
# The train tail extends in this direction from the head.
const TAIL_DIR := Vector2.DOWN

var _car_positions: Array[Vector2]
var _facing: Array[Vector2]
var _sprites: Array[Sprite2D]


func _ready() -> void:
	_cleanup_scene_sprites()
	_create_train_sprites()

	var walls := _get_walls()
	if walls != null:
		var head_pos := walls.map_to_local(START_CELL)
		position = head_pos
		for i in range(TRAIN_LENGTH):
			_car_positions.append(head_pos + TAIL_DIR * CELL_SIZE * i)
			_facing.append(TAIL_DIR)

	_update_sprites()


func _cleanup_scene_sprites() -> void:
	for child in get_children():
		if child is Sprite2D:
			remove_child(child)
			child.queue_free()


func _create_train_sprites() -> void:
	var tex := preload("res://train.png")
	for i in range(TRAIN_LENGTH):
		var sprite := Sprite2D.new()
		sprite.texture = tex
		add_child(sprite)
		_sprites.append(sprite)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_right"):
		try_move(Vector2.RIGHT)
	elif event.is_action_pressed(&"ui_left"):
		try_move(Vector2.LEFT)
	elif event.is_action_pressed(&"ui_down"):
		try_move(Vector2.DOWN)
	elif event.is_action_pressed(&"ui_up"):
		try_move(Vector2.UP)


func try_move(direction: Vector2) -> void:
	var target_pos := position + direction * CELL_SIZE

	if not _is_walkable(target_pos):
		return

	if _is_blocked_by_train(target_pos):
		return

	# Snake movement: shift each car forward.
	for i in range(TRAIN_LENGTH - 1, 0, -1):
		_car_positions[i] = _car_positions[i - 1]
	_car_positions[0] = target_pos

	# Update facing directions.
	_facing[0] = direction
	for i in range(1, TRAIN_LENGTH):
		var diff := _car_positions[i - 1] - _car_positions[i]
		if diff != Vector2.ZERO:
			_facing[i] = diff.normalized()
		# If still stacked (first move), leave previous facing.

	position = target_pos
	_update_sprites()


func _update_sprites() -> void:
	for i in range(TRAIN_LENGTH):
		_sprites[i].position = _car_positions[i] - position
		_sprites[i].rotation = _facing[i].angle()


func _is_blocked_by_train(target_pos: Vector2) -> bool:
	# The last car will vacate its position after the shift,
	# but every car ahead of it stays occupied.
	for i in range(TRAIN_LENGTH - 1):
		if _car_positions[i] == target_pos:
			return true
	return false


func _is_walkable(cell_pos: Vector2) -> bool:
	var walls := _get_walls()
	if walls == null:
		return true

	var tile_pos := walls.local_to_map(cell_pos)
	var tile_data := walls.get_cell_tile_data(tile_pos)
	return tile_data == null


func _get_walls() -> TileMapLayer:
	var board := get_parent().get_node_or_null("board") as Node2D
	if board == null:
		return null
	return board.get_node_or_null("walls") as TileMapLayer
