extends Control
## Menu do jogo (Esc). Pausa o jogo enquanto aberto.
## Tela principal: Controles (implementado), Áudio/Vídeo/Idioma (em breve), Salvar, Trocar de
## personagem (salva e volta à tela inicial), Voltar, Sair.
## Tela Controles: lista as ações de Settings.REBINDABLE; Enter/clique numa linha espera a
## próxima tecla e a atribui (Esc cancela). Setas e Esc são reservadas.
## Navegação: setas + Enter/Espaço, ou mouse; Esc volta/fecha.

enum Screen { MAIN, CONTROLS }

const MAIN_ITEMS := [
	["CONTROLES", true],
	["AUDIO", false],
	["VIDEO", false],
	["IDIOMA", false],
	["SALVAR JOGO", true],
	["TROCAR PERSONAGEM", true],
	["VOLTAR AO JOGO", true],
	["SAIR DO JOGO", true],
]
const PANEL_W := 300
const ROW_H := 12
const PAD := 12

const DIM_BG := Color(0, 0, 0, 0.55)
const PANEL := Color(0.10, 0.07, 0.13)
const BORDER := Color(0.55, 0.45, 0.75)
const TITLE := Color(1.0, 0.85, 0.3)
const TEXT := Color(1, 1, 1)
const DISABLED := Color(0.45, 0.42, 0.52)
const KEY_TEXT := Color(0.55, 0.9, 1.0)
const SELECTED_BG := Color(0.28, 0.20, 0.40)
const WAITING := Color(1.0, 0.6, 0.35)
const OUTLINE := Color(0.05, 0.03, 0.07)

var _screen: Screen = Screen.MAIN
var _selected: int = 0
## Esperando a tecla para a ação selecionada na tela Controles.
var _waiting: bool = false
var _message: String = ""


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	Settings.bindings_changed.connect(queue_redraw)


func open() -> void:
	visible = true
	_screen = Screen.MAIN
	_selected = 0
	_waiting = false
	_message = ""
	get_tree().paused = true
	queue_redraw()


func close() -> void:
	visible = false
	_waiting = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible and event.is_action_pressed("ui_cancel"):
		open()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _waiting:
		_capture_key(event)
		return
	if event is InputEventMouseMotion:
		var row := _row_at(event.position)
		if row >= 0 and row != _selected:
			_selected = row
			queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var row := _row_at(event.position)
		if row >= 0:
			_selected = row
			_activate()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up", true):
		_selected = wrapi(_selected - 1, 0, _row_count())
		_message = ""
	elif event.is_action_pressed("ui_down", true):
		_selected = wrapi(_selected + 1, 0, _row_count())
		_message = ""
	elif event.is_action_pressed("ui_accept"):
		_activate()
	elif event.is_action_pressed("ui_cancel"):
		_back()
	else:
		return
	queue_redraw()
	get_viewport().set_input_as_handled()


func _capture_key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		if event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	_waiting = false
	var physical := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if physical == KEY_ESCAPE:
		_message = "CANCELADO"
	else:
		var entry: Array = Settings.REBINDABLE[_selected]
		var result := Settings.rebind(entry[0], physical)
		if result == "RESERVADA":
			_message = "SETAS E ESC SAO RESERVADAS"
		elif result != "":
			_message = "TROCADA COM %s" % result
		else:
			_message = "%s: %s" % [entry[1], Settings.key_label(entry[0])]
	queue_redraw()


func _activate() -> void:
	match _screen:
		Screen.MAIN:
			var item: Array = MAIN_ITEMS[_selected]
			if not item[1]:
				_message = "EM BREVE"
			elif item[0] == "CONTROLES":
				_screen = Screen.CONTROLS
				_selected = 0
				_message = ""
			elif item[0] == "VOLTAR AO JOGO":
				close()
			elif item[0] == "SALVAR JOGO":
				if not SaveGame.is_active():
					_message = "SEM PERSONAGEM - CRIE UM NA TELA INICIAL"
				else:
					_message = "JOGO SALVO" if SaveGame.save_game() else "ERRO AO SALVAR"
			elif item[0] == "TROCAR PERSONAGEM":
				close()
				SaveGame.return_to_title()
			elif item[0] == "SAIR DO JOGO":
				SaveGame.save_game()
				get_tree().quit()
		Screen.CONTROLS:
			var n := Settings.REBINDABLE.size()
			if _selected < n:
				_waiting = true
				_message = "PRESSIONE A NOVA TECLA - ESC CANCELA"
			elif _selected == n:
				Settings.reset_to_defaults()
				_message = "PADROES RESTAURADOS"
			else:
				_back()
	queue_redraw()


func _back() -> void:
	if _screen == Screen.CONTROLS:
		_screen = Screen.MAIN
		_selected = 0
		_message = ""
	else:
		close()


func _row_count() -> int:
	return MAIN_ITEMS.size() if _screen == Screen.MAIN else Settings.REBINDABLE.size() + 2


# --- Layout ------------------------------------------------------------------

func _panel_rect() -> Rect2:
	var rows := _row_count()
	var extra := 24 if _screen == Screen.CONTROLS else 0  # nota + espaço antes dos botões
	var h := PAD + 18 + extra + rows * ROW_H + 22 + PAD
	var screen := get_viewport_rect().size
	return Rect2(roundf((screen.x - PANEL_W) / 2.0), roundf((screen.y - h) / 2.0), PANEL_W, h)


func _row_rect(index: int) -> Rect2:
	var panel := _panel_rect()
	var y := panel.position.y + PAD + 18
	if _screen == Screen.CONTROLS:
		y += 16
		if index >= Settings.REBINDABLE.size():
			y += 8
	return Rect2(panel.position.x + 6, y + index * ROW_H, PANEL_W - 12, ROW_H)


func _row_at(pos: Vector2) -> int:
	for i in _row_count():
		if _row_rect(i).has_point(pos):
			return i
	return -1


# --- Desenho -----------------------------------------------------------------

func _draw() -> void:
	draw_rect(get_viewport_rect(), DIM_BG)
	var panel := _panel_rect()
	draw_rect(panel, PANEL)
	draw_rect(panel, BORDER, false, 1.0)
	var title := "MENU" if _screen == Screen.MAIN else "CONTROLES"
	PixelFont.draw_text(self, panel.position + Vector2(PAD, PAD), title, TITLE, 2, OUTLINE)

	if _screen == Screen.MAIN:
		_draw_main()
	else:
		_draw_controls(panel)

	if _message != "":
		var w := PixelFont.text_width(_message, 1)
		PixelFont.draw_text(self, Vector2(roundf(panel.get_center().x - w / 2.0), panel.end.y - PAD - 6),
				_message, WAITING, 1, OUTLINE)


func _draw_main() -> void:
	for i in MAIN_ITEMS.size():
		var rect := _row_rect(i)
		var item: Array = MAIN_ITEMS[i]
		if i == _selected:
			draw_rect(rect, SELECTED_BG)
		var color := TEXT if item[1] else DISABLED
		PixelFont.draw_text(self, rect.position + Vector2(6, 4), item[0], color, 1, OUTLINE)
		if not item[1]:
			_draw_right("EM BREVE", rect, DISABLED)


func _draw_controls(panel: Rect2) -> void:
	PixelFont.draw_text(self, panel.position + Vector2(PAD, PAD + 18),
			"MOVIMENTO: SETAS    MENU: ESC    (FIXOS)", DISABLED, 1, OUTLINE)
	var n := Settings.REBINDABLE.size()
	for i in n + 2:
		var rect := _row_rect(i)
		if i == _selected:
			draw_rect(rect, SELECTED_BG)
		if i < n:
			var entry: Array = Settings.REBINDABLE[i]
			PixelFont.draw_text(self, rect.position + Vector2(6, 4), entry[1], TEXT, 1, OUTLINE)
			if _waiting and i == _selected:
				_draw_right("...", rect, WAITING)
			else:
				_draw_right(Settings.key_label(entry[0]), rect, KEY_TEXT)
		else:
			var label := "RESTAURAR PADROES" if i == n else "VOLTAR"
			PixelFont.draw_text(self, rect.position + Vector2(6, 4), label, TEXT, 1, OUTLINE)


func _draw_right(text: String, rect: Rect2, color: Color) -> void:
	var w := PixelFont.text_width(text, 1)
	PixelFont.draw_text(self, Vector2(rect.end.x - 6 - w, rect.position.y + 4), text, color, 1, OUTLINE)
