class_name ClimbableTiles
extends TileMapLayer
## Camada de tiles de corda/escada. Ao iniciar, cada trecho vertical contínuo de tiles com o
## dado customizado "climbable" (1 = corda, 2 = escada) vira um Climbable invisível
## (a arte é o próprio tile). Assim basta pintar a corda/escada no tilemap.
##
## Convenção de montagem: o trecho começa na linha logo abaixo de uma plataforma/chão e
## termina na linha logo acima do piso.
## - Se há tile em `surface_layers` logo acima do trecho, o topo do Climbable é o topo
##   desse tile (o jogador sobe e sai em cima da plataforma).
## - Se há tile em `surface_layers` logo abaixo, a base fica `bottom_gap` px acima dele
##   (o jogador solta e pousa no piso).

const CUSTOM_DATA := "climbable"

## Camadas com o chão e as plataformas (para achar o topo e a base de cada trecho).
@export var surface_layers: Array[NodePath] = []
@export var bottom_gap: float = 8.0


func _ready() -> void:
	_build_climbables()


func _build_climbables() -> void:
	var surfaces: Array[TileMapLayer] = []
	for path in surface_layers:
		var layer := get_node_or_null(path) as TileMapLayer
		if layer != null:
			surfaces.append(layer)

	# Agrupa as células por coluna (só as que têm o dado "climbable").
	var columns: Dictionary = {}  # x -> Array[int] de linhas
	for cell in get_used_cells():
		if _kind_at(cell) > 0:
			if not columns.has(cell.x):
				columns[cell.x] = []
			columns[cell.x].append(cell.y)

	var tile_h := float(tile_set.tile_size.y)
	for x in columns:
		var rows: Array = columns[x]
		rows.sort()
		var run_start: int = rows[0]
		for i in rows.size():
			var is_last: bool = i == rows.size() - 1
			if is_last or rows[i + 1] != rows[i] + 1:
				_add_climbable(x, run_start, rows[i], surfaces, tile_h)
				if not is_last:
					run_start = rows[i + 1]


func _add_climbable(x: int, top_row: int, bottom_row: int, surfaces: Array[TileMapLayer], tile_h: float) -> void:
	var top := map_to_local(Vector2i(x, top_row)).y - tile_h / 2.0
	var bottom := map_to_local(Vector2i(x, bottom_row)).y + tile_h / 2.0
	if _has_surface(surfaces, Vector2i(x, top_row - 1)):
		top -= tile_h
	if _has_surface(surfaces, Vector2i(x, bottom_row + 1)):
		bottom -= bottom_gap
	var climbable := Climbable.new()
	climbable.kind = Climbable.Kind.LADDER if _kind_at(Vector2i(x, top_row)) == 2 else Climbable.Kind.ROPE
	climbable.length = bottom - top
	climbable.draw_visual = false
	climbable.position = Vector2(map_to_local(Vector2i(x, top_row)).x, top)
	climbable.name = "Climbable_%d_%d" % [x, top_row]
	add_child(climbable)


func _kind_at(cell: Vector2i) -> int:
	var data := get_cell_tile_data(cell)
	if data == null:
		return 0
	return int(data.get_custom_data(CUSTOM_DATA))


## Há tile em alguma das camadas de superfície na célula (coordenadas desta camada)?
func _has_surface(surfaces: Array[TileMapLayer], cell: Vector2i) -> bool:
	var world := to_global(map_to_local(cell))
	for layer in surfaces:
		if layer.get_cell_source_id(layer.local_to_map(layer.to_local(world))) != -1:
			return true
	return false
