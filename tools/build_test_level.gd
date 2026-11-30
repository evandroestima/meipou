extends SceneTree
## Gera o TileSet (res://art/mapa/tileset.tres) e a fase de teste
## (res://scenes/levels/test_level.tscn) a partir de art/mapa/ (ver art/LEIA-ME.txt).
##   godot --headless --path . --script res://tools/build_test_level.gd
## ATENÇÃO: rodar de novo SOBRESCREVE a cena (edições feitas no editor se perdem).
## Para mudar a fase, edite no editor; para mudar o layout-base, edite LAYOUT abaixo.

const TILESET_PNG := "res://art/mapa/tileset.png"
const TILESET_PATH := "res://art/mapa/tileset.tres"
const LEVEL_PATH := "res://scenes/levels/test_level.tscn"
const TILE := 16
const MAP := Vector2i(100, 30)  # em tiles (1600×480 px)
const GROUND_ROW := 27          # linha do topo do chão (y = 432)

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

## Blocos sólidos extras além do chão: [x0, x1, linha do topo] (vão até o fundo do mapa).
const HILLS := [[30, 41, 25]]
## Plataformas one-way: [x0, x1, linha].
const PLATFORMS := [
	[8, 12, 25], [14, 18, 23], [20, 24, 21],  # escadinha (2 tiles por degrau)
	[46, 56, 17], [58, 63, 15],               # alta (corda) + um degrau acima
	[70, 80, 19],                             # alta (escada)
]
## Corda/escada: [x, linha do topo, linha da base, "rope"|"ladder"]. O topo fica logo abaixo
## da plataforma e a base logo acima do chão.
const CLIMBABLES := [[48, 18, 26, "rope"], [72, 20, 26, "ladder"]]
## Tufos/cogumelos (tiles sem colisão) sobre o chão: [x, linha, tile].
const DECOR_TILES := [
	[3, 26, TUFT_YELLOW], [11, 26, TUFT], [26, 26, MUSHROOM], [33, 24, TUFT_RED], [38, 24, TUFT],
	[44, 26, TUFT_RED], [60, 26, TUFT], [66, 26, MUSHROOM], [85, 26, TUFT_YELLOW], [92, 26, TUFT],
]
## Decoração (sprites, pé no chão): [arquivo, x, y do chão].
const DECOR_SPRITES := [
	["arvore", 92, 432], ["placa", 28, 432], ["arbusto", 250, 432], ["arbusto", 560, 400],
	["pedra", 640, 432], ["arvore", 990, 432], ["cerca", 1100, 432], ["cerca", 1132, 432],
	["cerca", 1164, 432], ["pedra", 1350, 432], ["arbusto", 1480, 432],
]
## Spawners: [cena, x, y].
const SPAWNERS := [
	["res://scenes/monsters/slime.tscn", 300, 432],
	["res://scenes/monsters/slime.tscn", 576, 400],
	["res://scenes/monsters/slime.tscn", 820, 272],
	["res://scenes/monsters/musgo.tscn", 1200, 304],
	["res://scenes/monsters/slime.tscn", 1450, 432],
]
## NPCs: [cena, nome do nó, x, y do chão].
const NPCS := [
	["res://scenes/npc/shop_npc.tscn", "Mercador", 440, 432],
	["res://scenes/npc/job_npc.tscn", "MestraIria", 232, 432],
]
const PLAYER_SPAWN := Vector2(64, 432)
## Fundos (960×540, emendam na horizontal): [arquivo, scroll_scale, y do topo da imagem].
## scroll_scale do Parallax2D = motion_scale do LEIA-ME (0 parado, 1 junto com a câmera).
## O y foi escolhido para a imagem cobrir a tela em toda a faixa vertical da câmera.
const BACKGROUNDS := [
	["fundo_1_ceu", 0.1, -150],
	["fundo_2_montanhas", 0.3, -120],
	["fundo_3_floresta", 0.5, -90],
]

var _root: Node2D


func _initialize() -> void:
	var tileset := _build_tileset()
	ResourceSaver.save(tileset, TILESET_PATH)
	tileset = load(TILESET_PATH)
	_build_level(tileset)
	DirAccess.make_dir_recursive_absolute(LEVEL_PATH.get_base_dir())
	var packed := PackedScene.new()
	var err := packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, LEVEL_PATH)
	print("%s -> %s" % [LEVEL_PATH, error_string(err)])
	_root.free()
	quit()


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
	_root.name = "TestLevel"
	_root.set_script(load("res://scripts/main.gd"))
	_root.set("map_size", Vector2i(MAP.x * TILE, MAP.y * TILE))

	# Fundos com parallax (do mais distante ao mais próximo).
	var backgrounds := _add(Node2D.new(), _root, "Backgrounds")
	for bg in BACKGROUNDS:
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
	for d in DECOR_SPRITES:
		counts[d[0]] = counts.get(d[0], 0) + 1
		var sprite := Sprite2D.new()
		sprite.texture = load("res://art/mapa/decoracao/%s.png" % d[0])
		sprite.centered = false
		sprite.position = Vector2(d[1], d[2] - sprite.texture.get_height())
		_add(sprite, decoration, "%s%d" % [String(d[0]).capitalize(), counts[d[0]]])

	# Corda e escada (tiles que viram Climbable ao iniciar).
	var climbables := TileMapLayer.new()
	climbables.tile_set = tileset
	climbables.set_script(load("res://scripts/level/climbable_tiles.gd"))
	climbables.set("surface_layers", [NodePath("../Ground"), NodePath("../Platforms")] as Array[NodePath])
	_add(climbables, _root, "Climbables")
	for c in CLIMBABLES:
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
	for h in HILLS:
		for x in range(h[0], h[1] + 1):
			for y in range(h[2], MAP.y):
				solid[Vector2i(x, y)] = true
	for cell in solid:
		ground.set_cell(cell, 0, _ground_tile(cell, solid))

	# Plataformas one-way (camada separada: o drop-through ignora a camada inteira).
	var platforms := TileMapLayer.new()
	platforms.tile_set = tileset
	_add(platforms, _root, "Platforms")
	for p in PLATFORMS:
		for x in range(p[0], p[1] + 1):
			var tile := PLAT_L if x == p[0] else (PLAT_R if x == p[1] else PLAT)
			platforms.set_cell(Vector2i(x, p[2]), 0, tile)

	# Tufos e cogumelos (sem colisão).
	var decor := TileMapLayer.new()
	decor.tile_set = tileset
	_add(decor, _root, "DecorTiles")
	for d in DECOR_TILES:
		decor.set_cell(Vector2i(d[0], d[1]), 0, d[2])

	# Monstros.
	var monsters := _add(Node2D.new(), _root, "Monsters")
	var spawner_script := load("res://scripts/monster_spawner.gd")
	for i in SPAWNERS.size():
		var s: Array = SPAWNERS[i]
		var spawner := Marker2D.new()
		spawner.set_script(spawner_script)
		spawner.set("monster_scene", load(s[0]))
		spawner.position = Vector2(s[1], s[2])
		_add(spawner, monsters, "Spawner%d" % (i + 1))

	for n in NPCS:
		var npc := (load(n[0]) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node2D
		npc.position = Vector2(n[2], n[3])
		_add(npc, _root, n[1])

	# GEN_EDIT_STATE_INSTANCE: o pack grava só o que difere da cena original (aqui, a posição).
	var player := (load("res://scenes/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node2D
	player.position = PLAYER_SPAWN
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
