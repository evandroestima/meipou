extends Node
## Autoload "SaveGame": personagens salvos em espaços (slots) — user://saves/slot_N.json.
##
## Fluxo: a tela inicial (scenes/title_screen.tscn) lista os espaços (slot_summary); o jogador
## escolhe um (load_slot) ou cria um personagem num espaço vazio (create_character, com nome e,
## nas builds de dev, o toggle MODO DEV). Só então o autosave liga. "TROCAR PERSONAGEM" no
## menu chama return_to_title() (salva, descarrega e volta à tela inicial).
##
## O que vai no save:
## - progresso (PlayerStats.to_dict): nome, modo dev, nível, EXP, moedas, atributos, AP, classe,
##   SP, níveis de habilidade e a barra de habilidades;
## - inventário (abas com pilhas), equipados e atalhos (Inventory.to_dict), pelo `id` dos itens;
## - missões (Quests.to_dict);
## - estado do personagem: HP, MP, cena e posição.
##
## Quando salva (só com um personagem carregado): ~AUTOSAVE_DELAY s depois de qualquer mudança
## de progresso/inventário, a cada AUTOSAVE_INTERVAL s (HP/MP/posição), ao fechar a janela,
## pelo menu e ao trocar de personagem.
## Fase aberta direto pelo editor (F6, sem passar pela tela inicial): main.gd chama
## ensure_character(), que carrega o personagem jogado por último (ou joga sem salvar).
## Itens são achados pelo id no autoload ItemDB: renomear o .tres não quebra o save; um id que
## não existe mais é ignorado (com aviso).
## Versões: 1 = inventário só de equipamentos (lista "slots"); 2 = abas, pilhas e atalhos;
## 3 = classe, SP e níveis de habilidade; 4 = nome e modo dev (ausentes = "AVENTUREIRO", não dev);
## 5 = missões ("quests"; ausente = nenhuma).
## Viagem entre mapas (portais, morte no campo): travel_to(cena, portal, avisos) escurece a tela,
## troca de cena e o Player nasce no portal `pending_portal` (ou no ponto inicial do mapa).
## O save único antigo (user://save.json) vira o espaço 1 na primeira execução.

signal saved
signal loaded

const SAVE_DIR := "user://saves"
const SLOT_COUNT := 3
const VERSION := 5
## Save único das versões anteriores (migrado para o espaço 1).
const LEGACY_PATH := "user://save.json"
const TITLE_SCENE := "res://scenes/title_screen.tscn"
## Onde um personagem novo começa.
const FIRST_SCENE := "res://scenes/levels/town.tscn"
## Duração de cada metade do escurecimento ao viajar entre mapas.
const FADE_TIME := 0.2
## Espera depois de uma mudança antes de gravar (junta várias mudanças seguidas numa gravação).
const AUTOSAVE_DELAY := 2.0
## Gravação periódica (para HP, MP e posição, que mudam o tempo todo).
const AUTOSAVE_INTERVAL := 30.0

## Pasta dos espaços. Para testes, troque pela linha de comando (não mexe nos personagens reais):
##   godot ... -- --save-dir=user://test_saves
var save_dir: String = SAVE_DIR
## Arquivo do personagem em uso; "" = nenhum (autosave desligado). Para testes, fixe um
## arquivo pela linha de comando (carrega ao iniciar, sem tela inicial):
##   godot ... -- --save-path=user://test_save.json
var save_path: String = ""
## Espaço em uso (0..SLOT_COUNT-1), ou -1 (nenhum, ou o arquivo de teste).
var active_slot: int = -1
## Estado do personagem lido do save, aplicado pelo Player ao nascer (e então limpo).
var pending_player: Dictionary = {}
## Portal (nome do nó no grupo "portals") onde o Player nasce no próximo mapa; "" = ponto inicial.
var pending_portal: String = ""
## Textos mostrados sobre o Player ao chegar (ex.: "VOCE MORREU"): [[texto, cor], ...].
var pending_notices: Array = []
var _traveling: bool = false
var _fade: ColorRect

var _dirty_left: float = -1.0
var _interval_left: float = AUTOSAVE_INTERVAL
var _applying: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var testing := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save-path="):
			save_path = arg.trim_prefix("--save-path=")
			testing = true
		elif arg.begins_with("--save-dir="):
			save_dir = arg.trim_prefix("--save-dir=")
			testing = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(save_dir))
	if save_path != "":
		load_game()
	elif not testing:
		_migrate_legacy_save()
	PlayerStats.exp_changed.connect(func(_e: int, _n: int) -> void: _on_progress_changed())
	PlayerStats.leveled_up.connect(func(_l: int) -> void: _on_progress_changed())
	PlayerStats.coins_changed.connect(func(_c: int) -> void: _on_progress_changed())
	PlayerStats.stats_changed.connect(_on_progress_changed)
	PlayerStats.skills_changed.connect(_on_progress_changed)
	Inventory.changed.connect(_on_progress_changed)
	Quests.quests_changed.connect(_on_progress_changed)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)


func _process(delta: float) -> void:
	if not is_active():
		return
	if _dirty_left >= 0.0:
		_dirty_left -= delta
		if _dirty_left < 0.0:
			save_game()
	_interval_left -= delta
	if _interval_left <= 0.0:
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


## Há um personagem carregado (que será salvo)?
func is_active() -> bool:
	return save_path != ""


func has_save() -> bool:
	return is_active() and FileAccess.file_exists(save_path)


# --- Espaços -------------------------------------------------------------------

func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [save_dir, slot + 1]


func slot_exists(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


## Resumo de um espaço para a tela inicial, sem carregar nada: {} se vazio; senão
## {"name", "level", "job" (id), "dev", "saved_at", "equipped" (nome do slot -> id do item)}
## ou {"broken": true} se o arquivo não pôde ser lido.
func slot_summary(slot: int) -> Dictionary:
	if not slot_exists(slot):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path(slot)))
	if not (data is Dictionary) or int(data.get("version", 0)) < 1:
		return {"broken": true}
	var progress: Dictionary = data.get("progress", {}) if data.get("progress") is Dictionary else {}
	var inventory: Dictionary = data.get("inventory", {}) if data.get("inventory") is Dictionary else {}
	var equipped: Dictionary = {}
	if inventory.get("equipped") is Dictionary:
		equipped = inventory.equipped
	var saved_name := PlayerStats.clean_name(str(progress.get("name", ""))).strip_edges()
	return {
		"name": saved_name if saved_name != "" else PlayerStats.DEFAULT_NAME,
		"level": int(progress.get("level", 1)),
		"job": StringName(str(progress.get("job", PlayerStats.STARTING_JOB))),
		"dev": bool(progress.get("dev", false)),
		"saved_at": str(data.get("saved_at", "")),
		"equipped": equipped,
	}


## Algum outro espaço já tem um personagem com esse nome?
func name_taken(character_name: String, except_slot: int = -1) -> bool:
	var cleaned := PlayerStats.clean_name(character_name).strip_edges()
	for slot in SLOT_COUNT:
		if slot != except_slot and slot_summary(slot).get("name", "") == cleaned:
			return true
	return false


## Cria um personagem no espaço (vazio) e o deixa carregado e salvo. Retorna "" ou o motivo
## ("NOME MUITO CURTO", "NOME JA EXISTE", "ESPACO OCUPADO", "ERRO AO SALVAR").
func create_character(slot: int, character_name: String, dev: bool) -> String:
	var problem := PlayerStats.name_problem(character_name)
	if problem != "":
		return problem
	if name_taken(character_name, slot):
		return "NOME JA EXISTE"
	if slot_exists(slot):
		return "ESPACO OCUPADO"
	_unload()
	_applying = true
	PlayerStats.set_character_name(character_name)
	PlayerStats.dev_mode = dev and DevTools.available()
	_applying = false
	active_slot = slot
	save_path = slot_path(slot)
	return "" if save_game() else "ERRO AO SALVAR"


## Carrega o personagem do espaço. False se vazio ou ilegível.
func load_slot(slot: int) -> bool:
	_unload()
	save_path = slot_path(slot)
	active_slot = slot
	if load_game():
		return true
	save_path = ""
	active_slot = -1
	return false


## Apaga o personagem do espaço (se for o carregado, descarrega sem salvar).
func delete_slot(slot: int) -> void:
	if slot == active_slot:
		save_path = ""
		_unload()
	for suffix: String in ["", ".tmp", ".bad"]:
		var path := slot_path(slot) + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Cena onde o personagem carregado deve entrar (a do save, ou a inicial).
func start_scene() -> String:
	var scene := str(pending_player.get("scene", ""))
	return scene if scene != "" and ResourceLoader.exists(scene) else FIRST_SCENE


## Salva, descarrega o personagem e volta para a tela inicial.
func return_to_title() -> void:
	save_game()
	save_path = ""
	_unload()
	get_tree().paused = false
	# Adiado: quem chama (o menu, no _input) ainda usa a própria cena depois disto.
	get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)


## Vai para outro mapa: escurece, troca de cena e o Player nasce no portal `portal` da cena
## nova ("" = ponto inicial do mapa), com o HP/MP atuais. `notices` = [[texto, cor], ...]
## mostrados sobre o Player ao chegar. Ignora chamadas durante outra viagem.
func travel_to(scene_path: String, portal: String = "", notices: Array = []) -> void:
	if _traveling or not ResourceLoader.exists(scene_path):
		return
	_traveling = true
	var state := _player_state()
	state.erase("x")
	state.erase("y")
	state["scene"] = scene_path
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, FADE_TIME)
	await tween.finished
	pending_player = state
	pending_portal = portal
	pending_notices = notices
	get_tree().paused = false
	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	await get_tree().process_frame
	_traveling = false
	_dirty_left = AUTOSAVE_DELAY
	tween = create_tween()
	tween.tween_property(_fade, "color:a", 0.0, FADE_TIME)


func is_traveling() -> bool:
	return _traveling


## Para fases abertas direto (sem a tela inicial): carrega o personagem jogado por último.
## Sem nenhum personagem salvo, joga com um personagem temporário (não salva).
func ensure_character() -> void:
	if is_active():
		return
	var newest := -1
	var newest_time := ""
	for slot in SLOT_COUNT:
		var summary := slot_summary(slot)
		if summary.has("name") and str(summary.saved_at) >= newest_time:
			newest = slot
			newest_time = str(summary.saved_at)
	if newest >= 0 and load_slot(newest):
		return
	push_warning("SaveGame: nenhum personagem salvo; jogando sem salvar (crie um na tela inicial)")


# --- Gravar / ler ------------------------------------------------------------------

## Grava agora. Retorna false se não conseguiu ou se não há personagem carregado.
func save_game() -> bool:
	_dirty_left = -1.0
	_interval_left = AUTOSAVE_INTERVAL
	if not is_active():
		return false
	var data := {
		"version": VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"progress": PlayerStats.to_dict(),
		"inventory": Inventory.to_dict(),
		"quests": Quests.to_dict(),
		"player": _player_state(),
	}
	# Grava num temporário e troca: uma queda no meio não corrompe o save anterior.
	var tmp_path := save_path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveGame: não abriu %s (%s)" % [tmp_path, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	var absolute := ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(absolute)
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp_path), absolute)
	if err != OK:
		push_warning("SaveGame: não gravou (%s)" % error_string(err))
		return false
	saved.emit()
	return true


## Lê o arquivo de save_path e aplica em PlayerStats/Inventory (e prepara pending_player).
## False se não há save ou ele é inválido (um save ilegível é renomeado para .bad, não apagado).
func load_game() -> bool:
	if not has_save():
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not (data is Dictionary) or int(data.get("version", 0)) < 1:
		push_warning("SaveGame: save inválido; guardado como %s.bad" % save_path.get_file())
		DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path),
				ProjectSettings.globalize_path(save_path + ".bad"))
		return false
	_applying = true
	PlayerStats.from_dict(data.get("progress", {}))
	Inventory.from_dict(data.get("inventory", {}), find_item)
	Quests.from_dict(data.get("quests", {}) if data.get("quests") is Dictionary else {})
	pending_player = data.get("player", {})
	_applying = false
	_dirty_left = -1.0
	loaded.emit()
	return true


## Item pelo id, ou null se não existir (delegado ao ItemDB).
func find_item(id: String) -> ItemData:
	return ItemDB.find(id)


## Volta PlayerStats/Inventory ao início, sem gravar nada.
func _unload() -> void:
	_applying = true
	PlayerStats.reset()
	Inventory.reset()
	Quests.reset()
	pending_player = {}
	pending_portal = ""
	pending_notices = []
	active_slot = -1
	_applying = false
	_dirty_left = -1.0


## O save único antigo vira o espaço 1 (se os espaços ainda estiverem vazios); o original
## fica como save.json.migrated.
func _migrate_legacy_save() -> void:
	if not FileAccess.file_exists(LEGACY_PATH):
		return
	for slot in SLOT_COUNT:
		if slot_exists(slot):
			return
	var legacy := ProjectSettings.globalize_path(LEGACY_PATH)
	if DirAccess.copy_absolute(legacy, ProjectSettings.globalize_path(slot_path(0))) == OK:
		DirAccess.rename_absolute(legacy, legacy + ".migrated")


## Estado do Player que o PlayerStats não guarda (o Player está no grupo "player").
func _player_state() -> Dictionary:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return pending_player  # entre cenas: mantém o que foi carregado
	var scene := get_tree().current_scene
	return {
		"hp": player.hp, "mp": player.mp,
		"scene": scene.scene_file_path if scene != null else "",
		"x": player.global_position.x, "y": player.global_position.y,
	}


func _on_progress_changed() -> void:
	if not _applying:
		_dirty_left = AUTOSAVE_DELAY
