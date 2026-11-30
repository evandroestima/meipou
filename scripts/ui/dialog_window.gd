extends NpcWindow
## Diálogo com um NPC que tem missões ou fala (Npc.has_dialog). Grupo "dialog_window".
## - Página inicial: a fala (`greeting`), as missões do NPC que dá para aceitar ("!"),
##   em andamento ("...") ou prontas ("?"), o serviço do NPC (loja / avanço de classe) e ATE MAIS.
## - Página da missão: texto (oferta, andamento ou conclusão), objetivos com progresso,
##   recompensas e os botões ACEITAR / CONCLUIR / VOLTAR.
## Trava o jogador enquanto aberta (NpcWindow). Mouse: clique nas opções e botões.

const MARGIN := 8
const TEXT_Y := 20
const LINE_H := 8
const ROW_H := 12
const BUTTON_SIZE := Vector2(60, 13)
## Altura da página da missão (a inicial se ajusta ao texto e às opções).
const QUEST_PAGE_HEIGHT := 176.0

const OPTION_HOVER := Color(0.28, 0.20, 0.40)
const MARK := Color(1.0, 0.85, 0.2)
const BUTTON := Color(0.30, 0.55, 0.30)
const BUTTON_HOVER := Color(0.45, 0.80, 0.45)
const BUTTON_BACK := Color(0.30, 0.24, 0.42)

enum Page { MAIN, QUEST }

var _page: Page = Page.MAIN
var _quest: QuestData


func _ready() -> void:
	super._ready()
	add_to_group(&"dialog_window")


func bind(player: Player) -> void:
	super.bind(player)
	Quests.quests_changed.connect(queue_redraw)


func _process(delta: float) -> void:
	super._process(delta)
	if visible:
		_fit()
		queue_redraw()  # páginas e progresso mudam por clique, missões e inventário


func open(npc: Npc) -> void:
	title = npc.npc_name
	_page = Page.MAIN
	_quest = null
	open_for(npc)


func _dialog_npc() -> Npc:
	return _npc as Npc


# --- Página inicial --------------------------------------------------------------

## [[marca, texto, Callable], ...]
func _options() -> Array:
	var npc := _dialog_npc()
	var out := []
	if npc == null:
		return out
	for quest in npc.quests:
		match Quests.status(quest):
			Quests.Status.AVAILABLE:
				out.append(["!", quest.title.to_upper(), _show_quest.bind(quest)])
			Quests.Status.ACTIVE:
				out.append(["...", quest.title.to_upper(), _show_quest.bind(quest)])
			Quests.Status.READY:
				out.append(["?", quest.title.to_upper(), _show_quest.bind(quest)])
	# Missões em andamento com mapa próprio: levar o jogador até lá.
	for quest in npc.quests:
		if Quests.status(quest) == Quests.Status.ACTIVE and quest.trial_scene != "":
			out.append([">", quest.trial_label if quest.trial_label != "" else "IR PARA A MISSAO", _go_to_trial.bind(quest)])
	if npc.service_label() != "":
		out.append(["", npc.service_label(), _open_service])
	out.append(["", "ATE MAIS", close])
	return out


func _greeting_lines() -> PackedStringArray:
	var npc := _dialog_npc()
	var text := npc.greeting if npc != null and npc.greeting != "" else "OLA."
	return PixelFont.wrap(text.to_upper(), int(window_size.x) - 2 * MARGIN)


func _option_rect(index: int) -> Rect2:
	var top := TEXT_Y + _greeting_lines().size() * LINE_H + 6
	return Rect2(MARGIN - 3, top + index * ROW_H, window_size.x - 2 * MARGIN + 6, ROW_H - 1)


func _show_quest(quest: QuestData) -> void:
	_quest = quest
	_page = Page.QUEST


func _go_to_trial(quest: QuestData) -> void:
	close()
	SaveGame.travel_to(quest.trial_scene, quest.trial_portal)


func _open_service() -> void:
	var npc := _dialog_npc()
	close()
	if npc != null:
		npc.open_service()


# --- Página da missão ---------------------------------------------------------------

## [[texto, Callable, cor], ...] da direita para a esquerda.
func _buttons() -> Array:
	var out := [["VOLTAR", func() -> void: _page = Page.MAIN, BUTTON_BACK]]
	match Quests.status(_quest):
		Quests.Status.AVAILABLE:
			out.append(["ACEITAR", _accept, BUTTON])
		Quests.Status.READY:
			out.append(["CONCLUIR", _complete, BUTTON])
	return out


func _button_rect(index: int) -> Rect2:
	var x := window_size.x - MARGIN - (index + 1) * BUTTON_SIZE.x - index * 4
	return Rect2(Vector2(x, window_size.y - 24), BUTTON_SIZE)


func _accept() -> void:
	var problem := Quests.accept(_quest)
	if problem != "":
		show_message(problem)
	else:
		show_message("MISSAO ACEITA")


func _complete() -> void:
	var problem := Quests.complete(_quest)
	if problem != "":
		show_message(problem)
		return
	_page = Page.MAIN


func _quest_text() -> String:
	match Quests.status(_quest):
		Quests.Status.READY, Quests.Status.DONE:
			return _quest.complete_text
		Quests.Status.ACTIVE:
			return _quest.progress_text if _quest.progress_text != "" else _quest.description
	return _quest.description


# --- Entrada / desenho -----------------------------------------------------------------

func _on_background_clicked(pos: Vector2) -> void:
	if _page == Page.MAIN:
		var options := _options()
		for i in options.size():
			if _option_rect(i).has_point(pos):
				(options[i][2] as Callable).call()
				return
	elif _quest != null:
		var buttons := _buttons()
		for i in buttons.size():
			if _button_rect(i).has_point(pos):
				(buttons[i][1] as Callable).call()
				return


## Altura da janela conforme a página.
func _fit() -> void:
	var height := QUEST_PAGE_HEIGHT
	if _page == Page.MAIN or _quest == null:
		height = _option_rect(_options().size() - 1).end.y + 18
	if window_size.y != height:
		window_size.y = height
		size = window_size


func _draw_extra() -> void:
	if _page == Page.MAIN or _quest == null:
		_draw_main()
	else:
		_draw_quest()


func _draw_main() -> void:
	var lines := _greeting_lines()
	for i in lines.size():
		PixelFont.draw_text(self, Vector2(MARGIN, TEXT_Y + i * LINE_H), lines[i], TEXT, 1, OUTLINE)
	var options := _options()
	for i in options.size():
		var rect := _option_rect(i)
		if rect.has_point(_mouse):
			draw_rect(rect, OPTION_HOVER)
		var mark: String = options[i][0]
		if mark != "":
			PixelFont.draw_text(self, rect.position + Vector2(4, 3), mark, MARK if mark != "..." else DIM, 1, OUTLINE)
		PixelFont.draw_text(self, rect.position + Vector2(18, 3), options[i][1], TEXT if mark != "" else DIM, 1, OUTLINE)


func _draw_quest() -> void:
	var y := TEXT_Y
	PixelFont.draw_text(self, Vector2(MARGIN, y), _quest.title.to_upper(), TITLE, 1, OUTLINE)
	y += LINE_H + 3
	var width := int(window_size.x) - 2 * MARGIN
	for line in PixelFont.wrap(_quest_text().to_upper(), width):
		PixelFont.draw_text(self, Vector2(MARGIN, y), line, TEXT, 1, OUTLINE)
		y += LINE_H
	y += 4
	var status := Quests.status(_quest)
	PixelFont.draw_text(self, Vector2(MARGIN, y), "OBJETIVOS", DIM, 1, OUTLINE)
	y += LINE_H
	if status == Quests.Status.AVAILABLE or status == Quests.Status.UNAVAILABLE:
		for i in _quest.kill_monsters.size():
			PixelFont.draw_text(self, Vector2(MARGIN + 6, y), "DERROTAR %s X%d" % [QuestData.monster_label(_quest.kill_monsters[i]), _quest.kill_target(i)], TEXT, 1, OUTLINE)
			y += LINE_H
		for i in _quest.collect_items.size():
			if _quest.collect_items[i] != null:
				PixelFont.draw_text(self, Vector2(MARGIN + 6, y), "TRAZER %s X%d" % [_quest.collect_items[i].display_name.to_upper(), _quest.collect_target(i)], TEXT, 1, OUTLINE)
				y += LINE_H
	else:
		for line: Array in Quests.objective_lines(_quest):
			PixelFont.draw_text(self, Vector2(MARGIN + 6, y), line[0], HEAL if line[1] else TEXT, 1, OUTLINE)
			y += LINE_H
	y += 4
	if _quest.trial_scene != "" and status == Quests.Status.ACTIVE:
		PixelFont.draw_text(self, Vector2(MARGIN + 6, y), "FALE COMIGO PARA ENTRAR: " + _quest.trial_label, MARK, 1, OUTLINE)
		y += LINE_H
	PixelFont.draw_text(self, Vector2(MARGIN, y), "RECOMPENSA", DIM, 1, OUTLINE)
	y += LINE_H
	for line in PixelFont.wrap("  ".join(_quest.reward_lines()), width - 6):
		PixelFont.draw_text(self, Vector2(MARGIN + 6, y), line, MARK, 1, OUTLINE)
		y += LINE_H
	var buttons := _buttons()
	for i in buttons.size():
		var rect := _button_rect(i)
		var color: Color = buttons[i][2]
		draw_rect(rect, BUTTON_HOVER if rect.has_point(_mouse) and color == BUTTON else color.lightened(0.15 if rect.has_point(_mouse) else 0.0))
		_draw_centered(buttons[i][0], rect, TEXT)
