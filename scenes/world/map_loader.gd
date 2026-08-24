extends Node2D

@export var tmj_path: String = "res://assets/data/maps/mapv1.tmj"

const TILE_SIZE = 32

var _sources: Dictionary = {}
var _tileset: TileSet
var _tilemap: TileMap

func _ready() -> void:
	var file := FileAccess.open(tmj_path, FileAccess.READ)
	if not file:
		push_error("MapLoader: no se puede abrir %s" % tmj_path)
		return
	var json = JSON.parse_string(file.get_as_text())
	file.close()
	if not json is Dictionary:
		push_error("MapLoader: JSON inválido en %s" % tmj_path)
		return

	var map_w: int = int(json["width"])
	var map_h: int = int(json["height"])
	_build_tileset(json["tilesets"])
	var grid := _build_blocking_grid(json["layers"], map_w, map_h)
	_build_tilemap(json["layers"], map_w, map_h, grid)
	_add_map_collision(grid, map_w, map_h)
	_add_boundary_walls(map_w, map_h)
	call_deferred("_apply_camera_limits", map_w, map_h)

# ── TileSet ───────────────────────────────────────────────────────────────────

const FLOOR_TILESETS := ["tilesets-village", "props", "Tileset-Terrain-old prison", "tilesets-grassland",
	"Grass 2 layer", "Shadows", "PlantShadow", "WaterTiles-6frames",
	"TileSet", "Plants", "Props"]

func _build_tileset(raw: Array) -> void:
	_tileset = TileSet.new()
	_tileset.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)

	for ts in raw:
		var ts_name:    String = ts.get("name", "")
		var image_path: String = ts.get("image", "")
		if image_path.is_empty():
			continue
		var texture = load(image_path)
		if not texture:
			push_warning("MapLoader: no se puede cargar textura %s" % image_path)
			continue
		var source := TileSetAtlasSource.new()
		source.texture = texture
		source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
		var sid: int = _tileset.add_source(source)
		_sources[ts_name] = {
			"sid":      sid,
			"firstgid": int(ts.get("firstgid", 1)),
			"columns":  int(ts.get("columns", 1)),
			"source":   source,
			"blocking": ts_name not in FLOOR_TILESETS,
		}

# ── Grilla de bloqueo ─────────────────────────────────────────────────────────

func _build_blocking_grid(layers: Array, map_w: int, map_h: int) -> PackedByteArray:
	var grid := PackedByteArray()
	grid.resize(map_w * map_h)
	for layer in layers:
		if layer.get("type") != "tilelayer":
			continue
		var data: Array = layer["data"]
		for i in data.size():
			var gid: int = data[i]
			if gid == 0:
				continue
			var r := _resolve(gid)
			if r.is_empty():
				continue
			if _sources[r["ts_name"]]["blocking"]:
				grid[i] = 1
	return grid

# ── TileMap ───────────────────────────────────────────────────────────────────
#
# Las capas con tiles bloqueantes se dividen en dos sub-capas Godot:
#   _base  (z=0): tiles de suelo + fila-base de edificios  → jugador (z=1) queda delante
#   _roof  (z=2): filas superiores de edificios            → siempre encima del jugador
#
# Un tile bloqueante es "fila-base" si el tile directamente debajo no es bloqueante.

func _build_tilemap(layers: Array, map_w: int, map_h: int, grid: PackedByteArray) -> void:
	_tilemap = TileMap.new()
	_tilemap.tile_set = _tileset
	_tilemap.y_sort_enabled = true
	add_child(_tilemap)

	var godot_layer := 0
	for layer in layers:
		if layer.get("type") != "tilelayer" or not layer.get("visible", true):
			continue

		var data: Array = layer["data"]

		# Detectar si la capa tiene tiles bloqueantes
		var has_blocking := false
		for gid in data:
			if gid == 0:
				continue
			var r := _resolve(gid)
			if not r.is_empty() and _sources[r["ts_name"]]["blocking"]:
				has_blocking = true
				break

		if has_blocking:
			# Sub-capa base (z=0): suelo y fila inferior de edificios
			if godot_layer > 0:
				_tilemap.add_layer(godot_layer)
			_tilemap.set_layer_name(godot_layer, layer["name"] + "_base")
			_tilemap.set_layer_z_index(godot_layer, 0)
			_tilemap.set_layer_y_sort_enabled(godot_layer, false)

			# Sub-capa roof (z=2): paredes superiores y techos
			_tilemap.add_layer(godot_layer + 1)
			_tilemap.set_layer_name(godot_layer + 1, layer["name"] + "_roof")
			_tilemap.set_layer_z_index(godot_layer + 1, 2)
			_tilemap.set_layer_y_sort_enabled(godot_layer + 1, true)

			for i in data.size():
				var gid: int = data[i]
				if gid == 0:
					continue
				var r := _resolve(gid)
				if r.is_empty():
					continue
				var atlas   := Vector2i(r["col"], r["row"])
				var ts_name: String = r["ts_name"]
				var src: TileSetAtlasSource = _sources[ts_name]["source"]
				var sid: int = _sources[ts_name]["sid"]
				if not src.has_tile(atlas):
					src.create_tile(atlas)
				var col := i % map_w
				var row := i / map_w
				var pos := Vector2i(col, row)

				if _sources[ts_name]["blocking"]:
					var row_below := row + 1
					var is_base := row_below >= map_h or grid[row_below * map_w + col] == 0
					_tilemap.set_cell(godot_layer if is_base else godot_layer + 1, pos, sid, atlas)
				else:
					_tilemap.set_cell(godot_layer, pos, sid, atlas)

			godot_layer += 2
		else:
			if godot_layer > 0:
				_tilemap.add_layer(godot_layer)
			_tilemap.set_layer_name(godot_layer, layer["name"])
			_tilemap.set_layer_z_index(godot_layer, 0)
			_tilemap.set_layer_y_sort_enabled(godot_layer, godot_layer > 0)

			for i in data.size():
				var gid: int = data[i]
				if gid == 0:
					continue
				var r := _resolve(gid)
				if r.is_empty():
					continue
				var atlas   := Vector2i(r["col"], r["row"])
				var ts_name: String = r["ts_name"]
				var src: TileSetAtlasSource = _sources[ts_name]["source"]
				var sid: int = _sources[ts_name]["sid"]
				if not src.has_tile(atlas):
					src.create_tile(atlas)
				_tilemap.set_cell(godot_layer, Vector2i(i % map_w, i / map_w), sid, atlas)

			godot_layer += 1

# ── Colisión por bordes ───────────────────────────────────────────────────────

func _add_map_collision(grid: PackedByteArray, map_w: int, map_h: int) -> void:
	var body := StaticBody2D.new()
	add_child(body)

	for idx in grid.size():
		if grid[idx] == 0:
			continue
		var col := idx % map_w
		var row := idx / map_w

		# Borde sur — impide entrar al edificio caminando hacia arriba
		if row + 1 >= map_h or grid[(row + 1) * map_w + col] == 0:
			_add_edge(body,
				Vector2((col + 0.5) * TILE_SIZE, (row + 1) * TILE_SIZE - 2),
				Vector2(TILE_SIZE, 4))

		# Borde norte — impide entrar por la parte trasera
		if row - 1 < 0 or grid[(row - 1) * map_w + col] == 0:
			_add_edge(body,
				Vector2((col + 0.5) * TILE_SIZE, row * TILE_SIZE + 2),
				Vector2(TILE_SIZE, 4))

func _add_edge(body: StaticBody2D, center: Vector2, size: Vector2) -> void:
	var shape_node := CollisionShape2D.new()
	var rect       := RectangleShape2D.new()
	rect.size        = size
	shape_node.position = center
	shape_node.shape    = rect
	body.add_child(shape_node)

# ── Bordes del mapa ───────────────────────────────────────────────────────────

func _add_boundary_walls(map_w: int, map_h: int) -> void:
	var w: float = map_w * TILE_SIZE
	var h: float = map_h * TILE_SIZE
	var t: float = 32.0
	var walls := [
		[Vector2(w * 0.5,  -t * 0.5),     Vector2(w + t * 2, t)],
		[Vector2(w * 0.5,   h + t * 0.5), Vector2(w + t * 2, t)],
		[Vector2(-t * 0.5,  h * 0.5),     Vector2(t, h)],
		[Vector2(w + t * 0.5, h * 0.5),   Vector2(t, h)],
	]
	for data in walls:
		var body  := StaticBody2D.new()
		body.position = data[0]
		var shape := CollisionShape2D.new()
		var rect  := RectangleShape2D.new()
		rect.size = data[1]
		shape.shape = rect
		body.add_child(shape)
		add_child(body)

# ── Cámara ────────────────────────────────────────────────────────────────────

func _apply_camera_limits(map_w: int, map_h: int) -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var cam := players[0].get_node_or_null("Camera2D")
	if not cam:
		return
	cam.limit_left   = 0
	cam.limit_top    = 0
	cam.limit_right  = map_w * TILE_SIZE
	cam.limit_bottom = map_h * TILE_SIZE

# ── Helpers ───────────────────────────────────────────────────────────────────

func _resolve(gid: int) -> Dictionary:
	var best_name := ""
	var best_fg   := -1
	for ts_name in _sources:
		var fg: int = _sources[ts_name]["firstgid"]
		if fg <= gid and fg > best_fg:
			best_fg   = fg
			best_name = ts_name
	if best_name.is_empty():
		return {}
	var local: int = gid - best_fg
	var cols: int  = _sources[best_name]["columns"]
	return {"ts_name": best_name, "col": local % cols, "row": local / cols}
