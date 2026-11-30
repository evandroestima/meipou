class_name ResourceDir
## Carrega todos os .tres de uma pasta (trata o .remap do jogo exportado).


static func load_all(dir_path: String) -> Array[Resource]:
	var result: Array[Resource] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return result
	for file_name in dir.get_files():
		var res_name := file_name.trim_suffix(".remap")
		if res_name.ends_with(".tres"):
			var res := load(dir_path.path_join(res_name))
			if res != null:
				result.append(res)
	return result
