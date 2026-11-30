extends Node
## Autoload "Quests": estado das missões do personagem (salvo pelo SaveGame).
##
## Estados (status()): UNAVAILABLE (falta nível ou a missão anterior), AVAILABLE (pode aceitar),
## ACTIVE (aceita, objetivos incompletos), READY (objetivos cumpridos: falar com o NPC), DONE.
## - Matar: Monster._die chama on_monster_killed(id) (id = nome do arquivo da cena do monstro);
##   conta só para missões ativas e só até o alvo.
## - Coletar: conta o que está no Inventory (os itens são entregues ao concluir).
## - complete(): confere objetivos e espaço no inventário, tira os itens coletados e dá EXP,
##   moedas e itens.

signal quests_changed
## Um objetivo avançou: texto curto para mostrar (ex.: "SLIME 3/8").
signal objective_progress(quest: QuestData, text: String)
signal quest_completed(quest: QuestData)

enum Status { UNAVAILABLE, AVAILABLE, ACTIVE, READY, DONE }

## id -> {"done": bool, "kills": {monster_id: n}}. Ausente = nunca aceita.
var _state: Dictionary = {}


func _ready() -> void:
	# O inventário muda o progresso de coleta (para o HUD/NPC atualizarem).
	Inventory.changed.connect(func() -> void: quests_changed.emit())
	PlayerStats.job_changed.connect(func(_job: JobData) -> void: drop_invalid_quests())


## A classe exigida pela missão (`required_job`, exata se `required_job_exact`) bate com a atual?
func job_matches(quest: QuestData) -> bool:
	if quest.required_job == &"":
		return true
	if quest.required_job_exact:
		return PlayerStats.job == quest.required_job
	return PlayerStats.has_job(quest.required_job)


## Abandona as missões em andamento que a classe atual não pode mais fazer (ex.: virou
## Piromante com a prova do arcanista aceita). Chamado quando a classe muda.
func drop_invalid_quests() -> void:
	var dropped := false
	for quest in active_quests():
		if not job_matches(quest):
			_state.erase(quest.id)
			dropped = true
	if dropped:
		quests_changed.emit()


func status(quest: QuestData) -> Status:
	if quest == null:
		return Status.UNAVAILABLE
	var entry: Dictionary = _state.get(quest.id, {})
	if entry.is_empty():
		return Status.AVAILABLE if accept_problem(quest) == "" else Status.UNAVAILABLE
	if entry.get("done", false):
		return Status.DONE
	return Status.READY if objectives_met(quest) else Status.ACTIVE


## Por que não pode aceitar ("" = pode): "LV n", "COMPLETE: TITULO", "JA ACEITA".
func accept_problem(quest: QuestData) -> String:
	if _state.has(quest.id):
		return "JA ACEITA"
	if PlayerStats.level < quest.min_level:
		return "LV %d" % quest.min_level
	if not job_matches(quest):
		var job := JobData.find(quest.required_job)
		return "SO " + (job.display_name.to_upper() if job != null else String(quest.required_job).to_upper())
	if quest.required_quest != null and status(quest.required_quest) != Status.DONE:
		return "COMPLETE: " + quest.required_quest.title.to_upper()
	return ""


func accept(quest: QuestData) -> String:
	var problem := accept_problem(quest)
	if problem != "":
		return problem
	_state[quest.id] = {"done": false, "kills": {}}
	quests_changed.emit()
	return ""


## Missões aceitas e ainda não concluídas, na ordem em que foram aceitas.
func active_quests() -> Array[QuestData]:
	var out: Array[QuestData] = []
	for quest_id: StringName in _state:
		if not _state[quest_id].get("done", false):
			var quest := QuestData.find(quest_id)
			if quest != null:
				out.append(quest)
	return out


func done_count() -> int:
	return _state.values().filter(func(e: Dictionary) -> bool: return e.get("done", false)).size()


func kills(quest: QuestData, monster_id: String) -> int:
	var entry: Dictionary = _state.get(quest.id, {})
	return int(entry.get("kills", {}).get(monster_id, 0))


func objectives_met(quest: QuestData) -> bool:
	for i in quest.kill_monsters.size():
		if kills(quest, quest.kill_monsters[i]) < quest.kill_target(i):
			return false
	for i in quest.collect_items.size():
		if quest.collect_items[i] != null and Inventory.count_of(quest.collect_items[i]) < quest.collect_target(i):
			return false
	return true


## [[texto, cumprido], ...], ex.: [["SLIME 3/8", false], ["ESPINHO DE OURICO 4/4", true]].
func objective_lines(quest: QuestData) -> Array:
	var lines := []
	for i in quest.kill_monsters.size():
		var target := quest.kill_target(i)
		var have := mini(kills(quest, quest.kill_monsters[i]), target)
		lines.append(["%s %d/%d" % [QuestData.monster_label(quest.kill_monsters[i]), have, target], have >= target])
	for i in quest.collect_items.size():
		var item := quest.collect_items[i]
		if item == null:
			continue
		var target := quest.collect_target(i)
		var have := mini(Inventory.count_of(item), target)
		lines.append(["%s %d/%d" % [item.display_name.to_upper(), have, target], have >= target])
	return lines


func on_monster_killed(monster_id: String) -> void:
	for quest in active_quests():
		var index := quest.kill_monsters.find(monster_id)
		if index < 0:
			continue
		var target := quest.kill_target(index)
		var current := kills(quest, monster_id)
		if current >= target:
			continue
		_state[quest.id].kills[monster_id] = current + 1
		objective_progress.emit(quest, "%s %d/%d" % [QuestData.monster_label(monster_id), current + 1, target])
		quests_changed.emit()


## Entrega a missão pronta. Retorna "" ou o motivo ("FALTAM OBJETIVOS", "INVENTARIO CHEIO").
func complete(quest: QuestData) -> String:
	if status(quest) != Status.READY:
		return "FALTAM OBJETIVOS"
	for i in quest.reward_items.size():
		if quest.reward_items[i] != null and not Inventory.can_add(quest.reward_items[i], quest.reward_count(i)):
			return "INVENTARIO CHEIO"
	for i in quest.collect_items.size():
		if quest.collect_items[i] != null:
			Inventory.remove_item(quest.collect_items[i], quest.collect_target(i))
	_state[quest.id] = {"done": true}
	for i in quest.reward_items.size():
		if quest.reward_items[i] != null:
			Inventory.add_item(quest.reward_items[i], quest.reward_count(i))
	PlayerStats.add_coins(quest.reward_coins)
	PlayerStats.add_exp(quest.reward_exp)
	quest_completed.emit(quest)
	quests_changed.emit()
	return ""


# --- Save ------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var out := {}
	for quest_id: StringName in _state:
		var entry: Dictionary = _state[quest_id]
		out[String(quest_id)] = {"done": entry.get("done", false), "kills": entry.get("kills", {}).duplicate()}
	return out


func from_dict(data: Dictionary) -> void:
	_state.clear()
	for quest_id: String in data:
		var entry: Variant = data[quest_id]
		if not (entry is Dictionary) or QuestData.find(StringName(quest_id)) == null:
			continue
		var saved_kills: Dictionary = {}
		if entry.get("kills") is Dictionary:
			for monster_id: String in entry.kills:
				saved_kills[monster_id] = int(entry.kills[monster_id])
		_state[StringName(quest_id)] = {"done": bool(entry.get("done", false)), "kills": saved_kills}
	quests_changed.emit()


func reset() -> void:
	_state.clear()
	quests_changed.emit()
