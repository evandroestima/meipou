extends Control
## Tela inicial (cena principal): escolher o personagem salvo ou criar um novo.
##
## SELECT: um cartão por espaço do SaveGame (SLOT_COUNT): nome, prévia com os equipamentos,
##   nível, classe, selo DEV e data do save; botões JOGAR / APAGAR (pede confirmação) ou
##   CRIAR num espaço vazio; SAIR DO JOGO.
## CREATE: nome (digitado: letras sem acento, números e espaço, até PlayerStats.NAME_MAX),
##   toggle MODO DEV (só se DevTools.available(); some na versão final), CRIAR / VOLTAR.
## Navegação: setas (vai para o botão mais próximo naquela direção) + Enter, ou mouse.
## Esc volta da criação. Letras e números sempre vão para o nome (é texto, não ação do jogo).

enum Screen { SELECT, CREATE }

const CARD_SIZE := Vector2(150, 186)
const CARD_GAP := 14
const CARD_TOP := 74
const BUTTON_H := 13
const CREATE_PANEL := Vector2(320, 170)
## Visual de um personagem recém-criado (os itens iniciais do Player).
const STARTING_LOOK := {"topo": "tunica_de_aprendiz", "calca": "calca_de_linho", "arma": "cajado_de_madeira"}
## Velocidade do fundo (px/s) por camada.
const BACKGROUNDS := [
	["res://art/mapa/fundo_1_ceu.png", 3.0, -150.0],
	["res://art/mapa/fundo_2_montanhas.png", 8.0, -140.0],
	["res://art/mapa/fundo_3_floresta.png", 16.0, -120.0],
]

const SHADE := Color(0.03, 0.02, 0.06, 0.45)
const PANEL := Color(0.10, 0.07, 0.13, 0.94)
const PANEL_SELECTED := Color(0.16, 0.11, 0.22, 0.96)
const BORDER := Color(0.35, 0.28, 0.5)
const BORDER_SELECTED := Color(1.0, 0.85, 0.3)
const TITLE := Color(1.0, 0.85, 0.3)
const TEXT := Color(1, 1, 1)
const DIM := Color(0.65, 0.62, 0.72)
const POINTS := Color(0.55, 0.9, 1.0)
const WARN := Color(1.0, 0.6, 0.35)
const BAD := Color(1.0, 0.35, 0.35)
const DEV := Color(1.0, 0.45, 0.85)
const BUTTON := Color(0.22, 0.16, 0.32)
const BUTTON_FOCUS := Color(0.42, 0.32, 0.62)
const BUTTON_DANGER := Color(0.55, 0.16, 0.18)
const FIELD := Color(0.05, 0.03, 0.08)
const OUTLINE := Color(0.05, 0.03, 0.07)

var _screen: Screen = Screen.SELECT
## Resumo de cada espaço (SaveGame.slot_summary).
var _slots: Array[Dictionary] = []
## Botões da tela atual: {"rect": Rect2, "label": String, "action": Callable, "kind": String}.
var _buttons: Array[Dictionary] = []
var _focus: int = 0
var _message: String = ""
var _message_color: Color = WARN
## Espaço aguardando a confirmação de APAGAR (-1 = nenhum).
var _confirm_delete: int = -1

# Criação
var _create_slot: int = 0
var _name: String = ""
var _dev: bool = false

var _previews: Array[CharacterPreview] = []
var _bg_textures: Array[Texture2D] = []
var _time: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for bg: Array in BACKGROUNDS:
		_bg_textures.append(load(bg[0]))
	_refresh_slots()
	_show_select()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


# --- Telas -------------------------------------------------------------------------

func _refresh_slots() -> void:
	_slots.clear()
	for slot in SaveGame.SLOT_COUNT:
		_slots.append(SaveGame.slot_summary(slot))


func _show_select(focus_slot: int = -1) -> void:
	_screen = Screen.SELECT
	_confirm_delete = -1
	_buttons.clear()
	for slot in _slots.size():
		var card := _card_rect(slot)
		var summary := _slots[slot]
		var bottom := card.end.y - 8 - BUTTON_H
		var full := Rect2(card.position.x + 10, bottom, card.size.x - 20, BUTTON_H)
		if summary.is_empty():
			_add_button(full, "CRIAR PERSONAGEM", _open_create.bind(slot))
		else:
			var half := (card.size.x - 24) / 2.0
			if not summary.has("broken"):
				_add_button(Rect2(full.position, Vector2(half, BUTTON_H)), "JOGAR", _play.bind(slot))
			_add_button(Rect2(full.end.x - half, bottom, half, BUTTON_H), "APAGAR", _delete.bind(slot), "danger")
	_add_button(Rect2(roundf(size.x / 2.0 - 50), CARD_TOP + CARD_SIZE.y + 14, 100, BUTTON_H), "SAIR DO JOGO", _quit)
	# Foco inicial: o JOGAR/CRIAR do espaço pedido, ou do último jogado.
	_focus = 0
	var target := focus_slot if focus_slot >= 0 else _newest_slot()
	for i in _buttons.size():
		if _card_rect(maxi(target, 0)).encloses(_buttons[i].rect):
			_focus = i
			break
	_rebuild_previews()


func _open_create(slot: int) -> void:
	_screen = Screen.CREATE
	_create_slot = slot
	_name = ""
	_dev = false
	_message = ""
	_buttons.clear()
	var panel := _create_rect()
	var x := panel.position.x + 110
	_add_button(Rect2(x, panel.position.y + 40, panel.end.x - x - 12, 15), "", func() -> void: _focus = 1, "field")
	if DevTools.available():
		_add_button(Rect2(x, panel.position.y + 76, 11, 11), "", func() -> void: _dev = not _dev, "toggle")
	var buttons_y := panel.end.y - 12 - BUTTON_H
	_add_button(Rect2(x, buttons_y, 80, BUTTON_H), "CRIAR", _create)
	_add_button(Rect2(panel.end.x - 12 - 80, buttons_y, 80, BUTTON_H), "VOLTAR", _show_select.bind(slot))
	_focus = 0
	_rebuild_previews()


func _add_button(rect: Rect2, label: String, action: Callable, kind: String = "") -> void:
	_buttons.append({"rect": rect, "label": label, "action": action, "kind": kind})


# --- Ações -------------------------------------------------------------------------

func _play(slot: int) -> void:
	if not SaveGame.load_slot(slot):
		_refresh_slots()
		_show_select(slot)
		_say("NAO FOI POSSIVEL CARREGAR", BAD)
		return
	# Adiado: trocar agora tira esta cena da árvore no meio do _input (get_viewport() vira null).
	get_tree().change_scene_to_file.call_deferred(SaveGame.start_scene())


func _delete(slot: int) -> void:
	if _confirm_delete != slot:
		_confirm_delete = slot
		var who := str(_slots[slot].get("name", "ESTE SAVE"))
		_say("APAGAR %s PARA SEMPRE. CLIQUE DE NOVO PARA CONFIRMAR" % who, BAD)
		return
	SaveGame.delete_slot(slot)
	_refresh_slots()
	_show_select(slot)
	_say("PERSONAGEM APAGADO", WARN)


func _create() -> void:
	var problem := SaveGame.create_character(_create_slot, _name, _dev)
	if problem != "":
		_say(problem, BAD)
		return
	# Adiado: trocar agora tira esta cena da árvore no meio do _input (get_viewport() vira null).
	get_tree().change_scene_to_file.call_deferred(SaveGame.start_scene())


func _quit() -> void:
	get_tree().quit()


func _say(text: String, color: Color = WARN) -> void:
	_message = text
	_message_color = color


func _newest_slot() -> int:
	var best := -1
	var best_time := ""
	for slot in _slots.size():
		if _slots[slot].has("name") and str(_slots[slot].saved_at) >= best_time:
			best = slot
			best_time = str(_slots[slot].saved_at)
	return best


# --- Entrada -------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hit := _button_at(event.position)
		if hit >= 0:
			_focus = hit
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := _button_at(event.position)
		if hit >= 0:
			_focus = hit
			_activate()
		get_viewport().set_input_as_handled()
		return
	if _screen == Screen.CREATE and _type(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_left", true):
		_move_focus(Vector2.LEFT)
	elif event.is_action_pressed("ui_right", true):
		_move_focus(Vector2.RIGHT)
	elif event.is_action_pressed("ui_up", true):
		_move_focus(Vector2.UP)
	elif event.is_action_pressed("ui_down", true):
		_move_focus(Vector2.DOWN)
	elif event.is_action_pressed("ui_accept"):
		_activate()
	elif event.is_action_pressed("ui_cancel"):
		if _screen == Screen.CREATE:
			_show_select(_create_slot)
		else:
			_confirm_delete = -1
			_message = ""
	else:
		return
	get_viewport().set_input_as_handled()


## Digitação do nome. Retorna true se o evento foi usado.
func _type(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return false
	if key.keycode == KEY_BACKSPACE:
		_name = _name.substr(0, maxi(_name.length() - 1, 0))
		_message = ""
		return true
	if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		if _buttons[_focus].kind == "field":
			_create()
			return true
		return false
	if key.unicode < 32 or key.ctrl_pressed or key.alt_pressed:
		return false
	var ch := char(key.unicode)
	if ch == " " and _buttons[_focus].kind != "field":
		return false  # Espaço fora do campo = confirmar o botão
	# clean_name descarta o que a fonte não desenha e corta no tamanho máximo.
	_name = PlayerStats.clean_name(_name + ch)
	_message = ""
	return true


func _activate() -> void:
	if _focus < 0 or _focus >= _buttons.size():
		return
	var button := _buttons[_focus]
	if button.kind != "danger":
		_confirm_delete = -1
		_message = ""
	button.action.call()


## Foco para o botão mais próximo na direção `dir`.
func _move_focus(dir: Vector2) -> void:
	if _buttons.is_empty():
		return
	var from: Vector2 = _buttons[_focus].rect.get_center()
	var best := -1
	var best_score := INF
	for i in _buttons.size():
		if i == _focus:
			continue
		var offset: Vector2 = _buttons[i].rect.get_center() - from
		var along := offset.dot(dir)
		if along <= 1.0:
			continue
		var across := absf(offset.dot(Vector2(dir.y, -dir.x)))
		var score := along + across * 2.0
		if score < best_score:
			best_score = score
			best = i
	if best >= 0:
		_focus = best
		if _confirm_delete >= 0 and _buttons[_focus].kind != "danger":
			_confirm_delete = -1
			_message = ""


func _button_at(pos: Vector2) -> int:
	for i in _buttons.size():
		if (_buttons[i].rect as Rect2).grow(1).has_point(pos):
			return i
	return -1


# --- Layout ---------------------------------------------------------------------------

func _card_rect(slot: int) -> Rect2:
	var count := SaveGame.SLOT_COUNT
	var total := count * CARD_SIZE.x + (count - 1) * CARD_GAP
	var x := roundf((size.x - total) / 2.0) + slot * (CARD_SIZE.x + CARD_GAP)
	return Rect2(Vector2(x, CARD_TOP), CARD_SIZE)


func _create_rect() -> Rect2:
	return Rect2(((size - CREATE_PANEL) / 2.0 + Vector2(0, 14)).round(), CREATE_PANEL)


func _focused_slot() -> int:
	if _screen != Screen.SELECT or _focus >= _buttons.size():
		return -1
	for slot in _slots.size():
		if _card_rect(slot).encloses(_buttons[_focus].rect):
			return slot
	return -1


func _rebuild_previews() -> void:
	for preview in _previews:
		preview.queue_free()
	_previews.clear()
	if _screen == Screen.SELECT:
		for slot in _slots.size():
			if _slots[slot].has("name"):
				var card := _card_rect(slot)
				_add_preview(_slots[slot].equipped, Vector2(card.get_center().x, card.position.y + 118))
	else:
		var panel := _create_rect()
		_add_preview(STARTING_LOOK, Vector2(panel.position.x + 54, panel.position.y + 128))


func _add_preview(equipped: Dictionary, feet: Vector2) -> void:
	var preview := CharacterPreview.create(equipped)
	preview.position = feet
	add_child(preview)
	preview.play(&"idle")
	_previews.append(preview)


# --- Desenho ---------------------------------------------------------------------------

func _draw() -> void:
	_draw_background()
	var title := "MEIPOU"
	PixelFont.draw_text(self, Vector2(roundf((size.x - PixelFont.text_width(title, 4)) / 2.0), 18), title, TITLE, 4, OUTLINE)
	if _screen == Screen.SELECT:
		_draw_centered_text("ESCOLHA UM PERSONAGEM", 48, DIM)
		for slot in _slots.size():
			_draw_card(slot)
	else:
		_draw_create()
	for i in _buttons.size():
		_draw_button(i)
	if _message != "":
		_draw_centered_text(_message, size.y - 20, _message_color)
	_draw_centered_text("SETAS + ENTER OU MOUSE", size.y - 10, Color(DIM, 0.6))
	# Anima só o personagem do cartão com foco (os outros ficam parados no idle).
	var focused := _focused_slot()
	var index := 0
	for slot in _slots.size():
		if _screen == Screen.SELECT and _slots[slot].has("name"):
			if index < _previews.size():
				_previews[index].play(&"walk" if slot == focused else &"idle")
			index += 1


func _draw_background() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.06, 0.12))
	for i in _bg_textures.size():
		var tex := _bg_textures[i]
		if tex == null:
			continue
		var w := float(tex.get_width())
		var x := -fposmod(_time * float(BACKGROUNDS[i][1]), w)
		while x < size.x:
			draw_texture(tex, Vector2(roundf(x), BACKGROUNDS[i][2]))
			x += w
	draw_rect(Rect2(Vector2.ZERO, size), SHADE)


func _draw_card(slot: int) -> void:
	var card := _card_rect(slot)
	var summary := _slots[slot]
	var selected := _focused_slot() == slot
	draw_rect(card, PANEL_SELECTED if selected else PANEL)
	draw_rect(card, BORDER_SELECTED if selected else BORDER, false, 1.0)
	PixelFont.draw_text(self, card.position + Vector2(6, 6), "ESPACO %d" % (slot + 1), DIM, 1, OUTLINE)
	var center_x := card.get_center().x
	if summary.is_empty():
		_draw_text_centered_at("VAZIO", Vector2(center_x, card.position.y + 80), DIM, 2)
		return
	if summary.has("broken"):
		_draw_text_centered_at("SAVE DANIFICADO", Vector2(center_x, card.position.y + 80), BAD, 1)
		return
	if summary.dev:
		var badge := "DEV"
		var bw := PixelFont.text_width(badge, 1)
		var badge_rect := Rect2(card.end.x - bw - 12, card.position.y + 4, bw + 6, 9)
		draw_rect(badge_rect, DEV)
		PixelFont.draw_text(self, badge_rect.position + Vector2(3, 2), badge, OUTLINE, 1)
	# Nome embaixo dos pés, como no jogo.
	var feet_y := card.position.y + 118
	draw_rect(Rect2(center_x - 40, feet_y + 1, 80, 2), Color(0, 0, 0, 0.35))
	var name_text: String = summary.name
	var nw := PixelFont.text_width(name_text, 1)
	var tag := Rect2(roundf(center_x - nw / 2.0 - 3), feet_y + 5, nw + 6, 9)
	draw_rect(tag, Color(0, 0, 0, 0.6))
	PixelFont.draw_text(self, tag.position + Vector2(3, 2), name_text, TEXT, 1)
	var job := JobData.find(summary.job)
	var info := "LV %d  %s" % [summary.level, job.display_name.to_upper() if job != null else "?"]
	_draw_text_centered_at(info, Vector2(center_x, feet_y + 20), TITLE, 1)
	var saved_at: String = summary.saved_at
	if saved_at.length() >= 16:
		# "2026-11-30T08:08:33" -> "30.11.2026 08:08"
		var stamp := "%s.%s.%s %s" % [saved_at.substr(8, 2), saved_at.substr(5, 2), saved_at.substr(0, 4), saved_at.substr(11, 5)]
		_draw_text_centered_at(stamp, Vector2(center_x, feet_y + 30), DIM, 1)


func _draw_create() -> void:
	var panel := _create_rect()
	draw_rect(panel, PANEL)
	draw_rect(panel, BORDER, false, 1.0)
	PixelFont.draw_text(self, panel.position + Vector2(10, 9), "NOVO PERSONAGEM", TITLE, 1, OUTLINE)
	_draw_right_text("ESPACO %d" % (_create_slot + 1), Vector2(panel.end.x - 10, panel.position.y + 9), DIM)
	draw_rect(Rect2(panel.position.x + 14, panel.position.y + 24, 80, 120), Color(0, 0, 0, 0.25))
	var x := panel.position.x + 110
	PixelFont.draw_text(self, Vector2(x, panel.position.y + 31), "NOME", DIM, 1, OUTLINE)
	PixelFont.draw_text(self, Vector2(x, panel.position.y + 59),
			"%d A %d LETRAS OU NUMEROS" % [PlayerStats.NAME_MIN, PlayerStats.NAME_MAX], Color(DIM, 0.7), 1, OUTLINE)
	if DevTools.available():
		PixelFont.draw_text(self, Vector2(x + 16, panel.position.y + 79), "MODO DEV", DEV if _dev else TEXT, 1, OUTLINE)
		PixelFont.draw_text(self, Vector2(x, panel.position.y + 93), "SO PARA TESTES: F1 ABRE O PAINEL", Color(DIM, 0.8), 1, OUTLINE)
		PixelFont.draw_text(self, Vector2(x, panel.position.y + 102), "PARA MUDAR NIVEL CLASSE E ITENS", Color(DIM, 0.8), 1, OUTLINE)


func _draw_button(index: int) -> void:
	var button := _buttons[index]
	var rect: Rect2 = button.rect
	var focused := index == _focus
	match button.kind:
		"field":
			draw_rect(rect, FIELD)
			draw_rect(rect, BORDER_SELECTED if focused else BORDER, false, 1.0)
			var cursor := "-" if focused and fmod(_time, 1.0) < 0.5 else ""
			PixelFont.draw_text(self, rect.position + Vector2(5, 5), _name, TEXT, 1)
			if cursor != "":
				var cx := rect.position.x + 5 + PixelFont.text_width(_name, 1) + (2 if _name != "" else 0)
				draw_rect(Rect2(cx, rect.position.y + 10, 4, 1), TEXT)
		"toggle":
			draw_rect(rect, FIELD)
			draw_rect(rect, BORDER_SELECTED if focused else BORDER, false, 1.0)
			if _dev:
				draw_rect(rect.grow(-3), DEV)
		_:
			var confirming: bool = button.kind == "danger" and _confirm_delete >= 0 and _card_rect(_confirm_delete).encloses(rect)
			var bg := BUTTON_FOCUS if focused else BUTTON
			if button.kind == "danger" and (focused or confirming):
				bg = BUTTON_DANGER
			draw_rect(rect, bg)
			draw_rect(rect, BORDER_SELECTED if focused else BORDER, false, 1.0)
			var label: String = "CONFIRMAR" if confirming else button.label
			_draw_text_centered_at(label, rect.get_center() - Vector2(0, 2), TEXT, 1)


func _draw_centered_text(text: String, y: float, color: Color) -> void:
	_draw_text_centered_at(text, Vector2(size.x / 2.0, y), color, 1)


func _draw_text_centered_at(text: String, top_center: Vector2, color: Color, px: int) -> void:
	var w := PixelFont.text_width(text, px)
	PixelFont.draw_text(self, Vector2(roundf(top_center.x - w / 2.0), roundf(top_center.y)), text, color, px, OUTLINE)


func _draw_right_text(text: String, right_top: Vector2, color: Color) -> void:
	PixelFont.draw_text(self, Vector2(right_top.x - PixelFont.text_width(text, 1), right_top.y), text, color, 1, OUTLINE)
