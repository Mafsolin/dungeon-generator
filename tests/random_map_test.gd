extends SceneTree

const RANDOM_MAP := preload("res://maps/random_map.tscn")
const RANDOM_MAP_SCRIPT := preload("res://maps/random_map.gd")

var failures: Array[String] = []

func _init() -> void:
	test_generate_map_clears_previous_state()
	test_default_generation_stays_valid()
	test_empty_configuration_returns_false()
	test_entrance_stays_inside_map()
	test_two_rooms_are_connected()
	test_collinear_rooms_are_connected()
	test_room_center_is_not_top_left()
	test_closest_connection_cell_is_global_minimum()
	test_invalid_room_configuration_returns_false()

	if failures.is_empty():
		print("PASS: random map regression tests")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func test_generate_map_clears_previous_state() -> void:
	var map = _new_map()
	map.max_rooms = 1
	map.max_romm_attemts = 30
	map.room_min_size = Vector2i(1, 1)
	map.room_max_size = Vector2i(1, 1)

	map.generate_map()
	map.generate_map()
	var expected_cells := {}
	for room in map.rooms:
		for cell in room.cells:
			expected_cells[cell] = true
	expected_cells[map.entrance] = true
	expected_cells[map.exit] = true
	var used_cells: Array[Vector2i] = map.get_used_cells(0)
	_expect(used_cells.size() == expected_cells.size(), "generate_map() should not retain cells from the previous map")
	for cell in used_cells:
		_expect(expected_cells.has(cell), "generate_map() should only contain cells from the current map")
	map.queue_free()

func test_empty_configuration_returns_false() -> void:
	var map = _new_map()
	map.max_rooms = 0
	var result = map.generate_map()
	_expect(result == false, "generate_map() should return false when max_rooms is zero")
	map.queue_free()

func test_default_generation_stays_valid() -> void:
	var map = _new_map()
	for seed_value in range(100):
		map.rng.seed = seed_value
		var result = map.generate_map()
		_expect(result == true, "default generation should produce at least one room")
		_expect(map.entrance in map.get_used_cells(0), "entrance should be part of the generated map")
		_expect(map.exit in map.get_used_cells(0), "exit should be part of the generated map")
		for cell in map.get_used_cells(0):
			_expect(Rect2i(Vector2i.ZERO, map.dungeon_size).has_point(cell), "generated cell should stay inside the dungeon bounds")
	map.queue_free()

func test_entrance_stays_inside_map() -> void:
	var map = _new_map()
	map.max_rooms = 1
	map.max_romm_attemts = 1
	map.room_min_size = Vector2i(1, 1)
	map.room_max_size = Vector2i(1, 1)
	map.dungeon_size = Vector2i(4, 4)

	for seed_value in range(100):
		map.clear_debug()
		map.clear_layer(0)
		map.rng.seed = seed_value
		map.generate_map()
		_expect(map.entrance.x >= 0 and map.entrance.x < map.dungeon_size.x, "entrance x coordinate is outside the map")
		_expect(map.entrance.y >= 0 and map.entrance.y < map.dungeon_size.y, "entrance y coordinate is outside the map")
	map.queue_free()

func test_two_rooms_are_connected() -> void:
	var map = _new_map()
	map.max_rooms = 2
	map.max_romm_attemts = 100
	map.room_min_size = Vector2i(1, 1)
	map.room_max_size = Vector2i(1, 1)
	map.rng.seed = 12345

	map.generate_map()
	_expect(map.rooms.size() == 2, "two-room test should create two rooms")
	_expect(map.coridors.size() == 1, "two rooms should have one connecting corridor")
	map.queue_free()

func test_collinear_rooms_are_connected() -> void:
	var map = _new_map()
	var rooms: Array[RANDOM_MAP_SCRIPT.Room] = []
	rooms.append(map.Room.new(Vector2i(1, 1), Vector2i(1, 2)))
	rooms.append(map.Room.new(Vector2i(1, 1), Vector2i(4, 2)))
	rooms.append(map.Room.new(Vector2i(1, 1), Vector2i(7, 2)))
	map.set("rooms", rooms)
	for room in rooms:
		map.place_room(room)
	var corridors: Dictionary = map.build_coridors(map.get("rooms"))
	_expect(corridors.size() == 2, "collinear rooms should be connected by a minimum spanning tree")
	map.queue_free()

func test_room_center_is_not_top_left() -> void:
	var map = _new_map()
	map.max_rooms = 1
	map.max_romm_attemts = 1
	map.room_min_size = Vector2i(2, 2)
	map.room_max_size = Vector2i(2, 2)
	map.generate_map()
	var room = map.rooms[0]
	_expect(room.center == room.room_position + room.room_size / 2, "room.center should represent the room center")
	map.queue_free()

func test_invalid_room_configuration_returns_false() -> void:
	var map = _new_map()
	map.dungeon_size = Vector2i(3, 3)
	map.room_min_size = Vector2i(2, 2)
	map.room_max_size = Vector2i(2, 2)
	var result = map.generate_map()
	_expect(result == false, "room sizes that cannot fit should return false")
	map.queue_free()

func test_closest_connection_cell_is_global_minimum() -> void:
	var map = _new_map()
	var source = map.Room.new(Vector2i(2, 3), Vector2i(2, 1))
	var target = map.Room.new(Vector2i(1, 4), Vector2i(0, 0))
	var closest_cell: Vector2i = source.get_closest_cell_to_room(target)
	_expect(closest_cell == Vector2i(2, 1), "closest connection cell should minimize distance across every cell pair")
	map.queue_free()

func _new_map():
	var map = RANDOM_MAP.instantiate()
	root.add_child(map)
	map.clear_layer(0)
	return map

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
