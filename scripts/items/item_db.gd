extends Node
## Autoload "ItemDB": índice id -> .tres de todos os itens (ItemData e subclasses),
## montado varrendo ITEM_DIRS ao iniciar. Usado pelo save (itens são salvos pelo id):
## renomear o arquivo não quebra o save; um id que não existe mais vira null (com aviso).

const ITEM_DIRS := ["res://data/equipment", "res://data/items/use", "res://data/items/etc"]

var _paths: Dictionary = {}  # StringName -> caminho do .tres


func _ready() -> void:
	for dir_path: String in ITEM_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		for file_name in dir.get_files():
			# Em jogo exportado os .tres viram .tres.remap.
			var res_name := file_name.trim_suffix(".remap")
			if not res_name.ends_with(".tres"):
				continue
			var path := dir_path.path_join(res_name)
			var item := load(path) as ItemData
			if item == null:
				continue
			if _paths.has(item.id):
				push_warning("ItemDB: id '%s' repetido em %s e %s" % [item.id, _paths[item.id], path])
			_paths[item.id] = path


## Item pelo id, ou null (com aviso) se não existir.
func find(id: String) -> ItemData:
	var path: String = _paths.get(StringName(id), "")
	if path == "":
		push_warning("ItemDB: item '%s' não existe mais; ignorado" % id)
		return null
	return load(path) as ItemData


func all_ids() -> Array:
	return _paths.keys()
