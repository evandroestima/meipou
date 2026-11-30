class_name LevelBuilder
extends RefCounted
## Monta uma fase (mapa de tiles) a partir de um LAYOUT (Dictionary) e grava o .tscn.
## Usado pelos scripts de linha de comando tools/build_test_level.gd e tools/build_town.gd:
##   godot --headless --path . --script res://tools/build_<mapa>.gd
## Também regrava o TileSet (res://art/mapa/tileset.tres) a partir de art/mapa/ (ver LEIA-ME).
## ATENÇÃO: gerar de novo SOBRESCREVE a cena (edições feitas no editor se perdem).
##
## Chaves do LAYOUT (em tiles de 16 px, salvo quando dito):
##   root_name, path, map (Vector2i), ground_row (linha do topo do chão),
##   map_name, return_scene, return_portal (ver main.gd),
##   hills [[x0, x1, linha do topo]], platforms [[x0, x1, linha]] (one-way),
##   climbables [[x, linha topo, linha base, "rope"|"ladder"]], decor_tiles [[x, linha, tile]],
##   decor_sprites [[arquivo de art/mapa/decoracao ou caminho res://, x px, y px do chão]],
##   spawners [[cena, x px, y px(, respawn_time)]], npcs [[cena, nome do nó, x px, y px]],
##   portals [[nome do nó, x px, y px, cena destino, portal destino, rótulo]],
##   spawn_points [[nome do nó, x px, y px]] (chegada sem portal, SpawnPoint),
##   tint (Color; CanvasModulate do mapa, ex. sala escura),
##   player_spawn (Vector2 px), backgrounds [[arquivo, scroll_scale, y do topo]].

const TILESET_PNG := "res://art/mapa/tileset.png"
const TILESET_PATH := "res://art/mapa/tileset.tres"
const TILE := 16

# Coordenadas no atlas (coluna, linha), conforme o LEIA-ME.
const GRASS_L := Vector2i(0, 0); const GRASS := Vector2i(1, 0); const GRASS_FLOWER := Vector2i(2, 0); const GRASS_R := Vector2i(3, 0)
const DIRT_L := Vector2i(0, 1); const DIRT := Vector2i(1, 1); const DIRT_STONES := Vector2i(2, 1); const DIRT_R := Vector2i(3, 1)
const BASE_L := Vector2i(0, 2); const BASE := Vector2i(1, 2); const BASE_R := Vector2i(2, 2)
const PLAT_L := Vector2i(4, 0); const PLAT := Vector2i(5, 0); const PLAT_R := Vector2i(6, 0)
const LADDER_TOP := Vector2i(4, 1); const LADDER := Vector2i(5, 1); const LADDER_BASE := Vector2i(6, 1)
const ROPE_TOP := Vector2i(7, 0); const ROPE := Vector2i(7, 1); const ROPE_BASE := Vector2i(7, 2)
const MUSHROOM := Vector2i(3, 2); const TUFT := Vector2i(4, 2); const TUFT_RED := Vector2i(5, 2); const TUFT_YELLOW := Vector2i(6, 2)

const SOLID_TILES := [GRASS_L, GRASS, GRASS_FLOWER, GRASS_R, DIRT_L, DIRT, DIRT_STONES, DIRT_R, BASE_L, BASE, BASE_R]
const PLATFORM_TILES := [PLAT_L, PLAT, PLAT_R]
## Espessura da colisão one-way das plataformas, a partir do topo do tile.
const PLATFORM_THICKNESS := 6.0
## Fundos padrão (960×540, emendam na horizontal): [arquivo, scroll_scale, y do topo da imagem].
const DEFAULT_BACKGROUNDS := [
	["fundo_1_ceu", 0.1, -150],
	["fundo_2_montanhas", 0.3, -120],
	["fundo_3_floresta", 0.5, -90],
]

var _root: Node2D
var _layout: Dictionary
var MAP: Vector2i


## Gera o TileSet e a fase do layout e grava em layout.path. Retorna o erro do ResourceSaver.
func build(layout: Dictionary) -> Error:
	_layout = layout
	MAP = layout.map
	var tileset := _build_tileset()
	ResourceSaver.save(tileset, TILESET_PATH)
	tileset = load(TILESET_PATH)
	_build_level(tileset)
	var path: String = layout.path
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var packed := PackedScene.new()
	var err := packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print("%s -> %s" % [path, error_string(err)])
	_root.free()
	return err


# --- TileSet -----------------------------------------------------------------

func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	# Camada física 0: chão sólido (world). Camada 1: plataformas one-way (platforms), separada
	# para o drop-through poder desligar só ela na máscara do jogador.
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, PhysicsLayers.WORLD)
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(1, PhysicsLayers.PLATFORMS)
	ts.set_physics_layer_collision_mask(1, 0)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, ClimbableTiles.CUSTOM_DATA)
	ts.set_custom_data_layer_type(0, TYPE_INT)

	var src := TileSetAtlasSource.new()
	src.texture = load(TILESET_PNG)
	src.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	var half := TILE / 2.0
	for y in 3:
		for x in 8:
			var coords := Vector2i(x, y)
			src.create_tile(coords)
			var data := src.get_tile_data(coords, 0)
			if coords in SOLID_TILES:
				data.add_collision_polygon(0)
				data.set_collision_polygon_points(0, 0, PackedVector2Array([
					Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]))
			elif coords in PLATFORM_TILES:
				data.add_collision_polygon(1)
				data.set_collision_polygon_points(1, 0, PackedVector2Array([
					Vector2(-half, -half), Vector2(half, -half),
					Vector2(half, -half + PLATFORM_THICKNESS), Vector2(-half, -half + PLATFORM_THICKNESS)]))
				data.set_collision_polygon_one_way(1, 0, true)
			elif coords in [ROPE_TOP, ROPE, ROPE_BASE]:
				data.set_custom_data(ClimbableTiles.CUSTOM_DATA, 1)
			elif coords in [LADDER_TOP, LADDER, LADDER_BASE]:
				data.set_custom_data(ClimbableTiles.CUSTOM_DATA, 2)
	return ts


# --- Fase --------------------------------------------------------------------

func _build_level(tileset: TileSet) -> void:
	_root = Node2D.new()
	_root.name = _layout.get("root_name", "Level")
	_root.set_script(load("res://scripts/main.gd"))
	_root.set("map_size", Vector2i(MAP.x * TILE, MAP.y * TILE))
	_root.set("map_name", _layout.get("map_name", ""))
	_root.set("return_scene", _layout.get("return_scene", ""))
	_root.set("return_portal", _layout.get("return_portal", ""))
	var GROUND_ROW: int = _layout.ground_row

	# Fundos com parallax (do mais distante ao mais próximo).
	var backgrounds := _add(Node2D.new(), _root, "Backgrounds")
	for bg in _layout.get("backgrounds", DEFAULT_BACKGROUNDS):
		var parallax := Parallax2D.new()
		parallax.scroll_scale = Vector2(bg[1], bg[1])  # equivale ao motion_scale do antigo ParallaxLayer
		parallax.repeat_size = Vector2(960, 0)
		_add(parallax, backgrounds, String(bg[0]).capitalize().replace(" ", ""))
		var sprite := Sprite2D.new()
		sprite.texture = load("res://art/mapa/%s.png" % bg[0])
		sprite.centered = false
		sprite.position = Vector2(0, bg[2])
		_add(sprite, parallax, "Sprite2D")

	# Decoração (atrás de tudo que é jogável).
	var decoration := _add(Node2D.new(), _root, "Decoration")
	var counts := {}
	for d in _layout.get("decor_sprites", []):
		counts[d[0]] = counts.get(d[0], 0) + 1
		var sprite := Sprite2D.new()
		var file: String = d[0]
		sprite.texture = load(file if file.begins_with("res://") else "res://art/mapa/decoracao/%s.png" % file)
		sprite.centered = false
		sprite.position = Vector2(d[1], d[2] - sprite.texture.get_height())
		_add(sprite, decoration, "%s%d" % [file.get_file().get_basename().capitalize().replace(" ", ""), counts[d[0]]])

	# Corda e escada (tiles que viram Climbable ao iniciar).
	var climbables := TileMapLayer.new()
	climbables.tile_set = tileset
	climbables.set_script(load("res://scripts/level/climbable_tiles.gd"))
	climbables.set("surface_layers", [NodePath("../Ground"), NodePath("../Platforms")] as Array[NodePath])
	_add(climbables, _root, "Climbables")
	for c in _layout.get("climbables", []):
		var rope: bool = c[3] == "rope"
		for row in range(c[1], c[2] + 1):
			var tile: Vector2i
			if row == c[1]:
				tile = ROPE_TOP if rope else LADDER_TOP
			elif row == c[2]:
				tile = ROPE_BASE if rope else LADDER_BASE
			else:
				tile = ROPE if rope else LADDER
			climbables.set_cell(Vector2i(c[0], row), 0, tile)

	# Chão sólido (autotile simples: grama em cima, bordas nas laterais, base na última linha).
	var ground := TileMapLayer.new()
	ground.tile_set = tileset
	_add(ground, _root, "Ground")
	var solid := {}
	for x in MAP.x:
		for y in range(GROUND_ROW, MAP.y):
			solid[Vector2i(x, y)] = true
	for h in _layout.get("hills", []):
		for x in range(h[0], h[1] + 1):
			for y in range(h[2], MAP.y):
				solid[Vector2i(x, y)] = true
	for cell in solid:
		ground.set_cell(cell, 0, _ground_tile(cell, solid))

	# Plataformas one-way (camada separada: o drop-through ignora a camada inteira).
	var platforms := TileMapLayer.new()
	platforms.tile_set = tileset
	_add(platforms, _root, "Platforms")
	for p in _layout.get("platforms", []):
		for x in range(p[0], p[1] + 1):
			var tile := PLAT_L if x == p[0] else (PLAT_R if x == p[1] else PLAT)
			platforms.set_cell(Vector2i(x, p[2]), 0, tile)

	# Tufos e cogumelos (sem colisão).
	var decor := TileMapLayer.new()
	decor.tile_set = tileset
	_add(decor, _root, "DecorTiles")
	for d in _layout.get("decor_tiles", []):
		decor.set_cell(Vector2i(d[0], d[1]), 0, d[2])

	# Monstros.
	var monsters := _add(Node2D.new(), _root, "Monsters")
	var spawner_script := load("res://scripts/monster_spawner.gd")
	for i in _layout.get("spawners", []).size():
		var s: Array = _layout.get("spawners", [])[i]
		var spawner := Marker2D.new()
		spawner.set_script(spawner_script)
		spawner.set("monster_scene", load(s[0]))
		spawner.position = Vector2(s[1], s[2])
		if s.size() > 3:
			spawner.set("respawn_time", s[3])
		_add(spawner, monsters, "Spawner%d" % (i + 1))

	for n in _layout.get("npcs", []):
		var npc := (load(n[0]) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node2D
		npc.position = Vector2(n[2], n[3])
		_add(npc, _root, n[1])

	# Portais.
	var portal_scene := load("res://scenes/level/portal.tscn") as PackedScene
	for p in _layout.get("portals", []):
		var portal := portal_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node2D
		portal.position = Vector2(p[1], p[2])
		portal.set("target_scene", p[3])
		portal.set("target_portal", p[4])
		portal.set("label", p[5])
		_add(portal, _root, p[0])

	for sp in _layout.get("spawn_points", []):
		var marker := Marker2D.new()
		marker.set_script(load("res://scripts/level/spawn_point.gd"))
		marker.position = Vector2(sp[1], sp[2])
		_add(marker, _root, sp[0])

	if _layout.has("tint"):
		var tint := CanvasModulate.new()
		tint.color = _layout.tint
		_add(tint, _root, "Tint")

	# GEN_EDIT_STATE_INSTANCE: o pack grava só o que difere da cena original (aqui, a posição).
	var player := (load("res://scenes/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node2D
	player.position = _layout.player_spawn
	_add(player, _root, "Player")
	_add((load("res://scenes/hud.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), _root, "HUD")


func _ground_tile(cell: Vector2i, solid: Dictionary) -> Vector2i:
	var is_solid := func(c: Vector2i) -> bool:
		# Fora do mapa nas laterais conta como sólido (sem borda na beira do mapa).
		return solid.has(c) or c.x < 0 or c.x >= MAP.x
	var left: bool = not is_solid.call(cell + Vector2i.LEFT)
	var right: bool = not is_solid.call(cell + Vector2i.RIGHT)
	if not is_solid.call(cell + Vector2i.UP):
		if left:
			return GRASS_L
		if right:
			return GRASS_R
		return GRASS_FLOWER if (cell.x * 7 + cell.y) % 9 == 0 else GRASS
	if cell.y == MAP.y - 1:
		return BASE_L if left else (BASE_R if right else BASE)
	if left:
		return DIRT_L
	if right:
		return DIRT_R
	return DIRT_STONES if (cell.x * 5 + cell.y * 3) % 11 == 0 else DIRT


## Adiciona `node` a `parent` com nome e dono (para entrar no PackedScene).
func _add(node: Node, parent: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	node.owner = _root
	return node
