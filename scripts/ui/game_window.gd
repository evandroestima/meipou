class_name GameWindow
extends Control
## Base das janelas com slots de item (inventário, equipamentos, loja).
## - Abre/fecha com `toggle_action` (configurável no menu); Esc fecha.
## - Subclasses definem: WINDOW_SIZE via `window_size`, _slot_count(), _slot_rect(i),
##   _slot_item(i), _on_slot_clicked(i), e opcionalmente _slot_amount(i),
##   _draw_slot_empty(i, rect), _draw_extra(), _tooltip_hint(i), _on_background_clicked(pos).
##   Slots que não são itens (ex.: habilidades) sobrescrevem _slot_icon(i) e _tooltip_lines(i).
## - O clique conta ao SOLTAR o botão no mesmo slot (assim arrastar não dispara o clique);
##   `_click_shift` diz se o Shift estava apertado.
## - Mostra tooltip do item sob o mouse e uma mensagem curta no rodapé (show_message).

const BG := Color(0.10, 0.07, 0.13)
const BORDER := Color(0.55, 0.45, 0.75)
const TITLE := Color(1.0, 0.85, 0.3)
const TEXT := Color(1, 1, 1)
const DIM := Color(0.65, 0.62, 0.72)
const SLOT_BG := Color(0.18, 0.13, 0.24)
const SLOT_BORDER := Color(0.32, 0.26, 0.45)
const SLOT_HOVER := Color(0.85, 0.75, 1.0)
const WARN := Color(1.0, 0.6, 0.35)
const HEAL := Color(0.45, 1.0, 0.45)
const BAD := Color(1.0, 0.35, 0.35)
const OUTLINE := Color(0.05, 0.03, 0.07)
const SLOT := 32
const MESSAGE_TIME := 2.0

@export var toggle_action: StringName
@export var title: String = ""
@export var window_size: Vector2 = Vector2(120, 120)
@export var window_position: Vector2 = Vector2(8, 48)

var _hover: int = -1
var _mouse: Vector2 = Vector2.ZERO
var _message: String = ""
var _message_left: float = 0.0
## Slot onde o botão foi apertado (o clique vale se soltar no mesmo).
var _pressed_slot: int = -1
var _click_shift: bool = false


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = window_size
	position = window_position
	Settings.bindings_changed.connect(queue_redraw)


func _process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message = ""
			queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if toggle_action != &"" and event.is_action_pressed(toggle_action):
		visible = not visible
		_hover = -1
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		visible = false
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = event.position
		var hover := _slot_at(event.position)
		if hover != _hover:
			_hover = hover
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var slot := _slot_at(event.position)
		if event.pressed:
			_pressed_slot = slot
			if slot < 0:
				_on_background_clicked(event.position)
				queue_redraw()
		elif slot >= 0 and slot == _pressed_slot:
			_click_shift = event.shift_pressed
			_on_slot_clicked(slot)
			queue_redraw()
			_pressed_slot = -1
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover != -1:
		_hover = -1
		queue_redraw()
	elif what == NOTIFICATION_DRAG_BEGIN:
		_pressed_slot = -1  # virou arrasto: não é clique


func show_message(text: String) -> void:
	_message = text
	_message_left = MESSAGE_TIME
	queue_redraw()


func _slot_at(pos: Vector2) -> int:
	for i in _slot_count():
		if _slot_rect(i).has_point(pos):
			return i
	return -1


# --- Para as subclasses ------------------------------------------------------

func _slot_count() -> int:
	return 0


func _slot_rect(_index: int) -> Rect2:
	return Rect2()


func _slot_item(_index: int) -> ItemData:
	return null


## Quantidade mostrada no canto do slot (só aparece se > 1).
func _slot_amount(_index: int) -> int:
	return 1


func _on_slot_clicked(_index: int) -> void:
	pass


## Linha de ajuda no fim do tooltip (ex.: "CLIQUE: EQUIPAR").
func _tooltip_hint(_index: int) -> String:
	return ""


## Ícone do slot (padrão: o do item).
func _slot_icon(index: int) -> Texture2D:
	var item := _slot_item(index)
	return item.icon if item != null else null


## Linhas do tooltip: [[texto, cor], ...]; vazio = sem tooltip. Padrão: o item do slot.
func _tooltip_lines(index: int) -> Array:
	var item := _slot_item(index)
	return item_tooltip_lines(item, _tooltip_hint(index)) if item != null else []


func _draw_slot_empty(_index: int, _rect: Rect2) -> void:
	pass


## Clique fora dos slots (ex.: abas).
func _on_background_clicked(_pos: Vector2) -> void:
	pass


func _draw_extra() -> void:
	pass


# --- Desenho -----------------------------------------------------------------

func _draw() -> void:
	var frame := Rect2(Vector2.ZERO, window_size)
	draw_rect(frame, BG)
	draw_rect(frame, BORDER, false, 1.0)
	PixelFont.draw_text(self, Vector2(8, 7), title, TITLE, 1, OUTLINE)
	if toggle_action != &"":
		_draw_right(Settings.short_key_label(toggle_action, 6), Vector2(window_size.x - 8, 7), DIM)

	for i in _slot_count():
		var rect := _slot_rect(i)
		draw_rect(rect, SLOT_BG)
		draw_rect(rect.grow(1), SLOT_HOVER if i == _hover else SLOT_BORDER, false, 1.0)
		var icon := _slot_icon(i)
		if icon != null:
			draw_texture_rect(icon, rect, false)
			var amount := _slot_amount(i)
			if amount > 1:
				var label := str(amount)
				PixelFont.draw_text(self, rect.end - Vector2(PixelFont.text_width(label, 1) + 1, 6), label, TEXT, 1, OUTLINE)
		else:
			_draw_slot_empty(i, rect)

	_draw_extra()

	if _message != "":
		var w := PixelFont.text_width(_message, 1)
		PixelFont.draw_text(self, Vector2(roundf((window_size.x - w) / 2.0), window_size.y - 10), _message, WARN, 1, OUTLINE)

	if _hover >= 0:
		var lines := _tooltip_lines(_hover)
		if not lines.is_empty():
			_draw_tooltip(lines)


## Linhas do tooltip de um item: nome, tipo, requisitos (vermelho se não cumpre), descrição,
## bônus/efeito, preço de venda e a dica.
static func item_tooltip_lines(item: ItemData, hint: String) -> Array:
	var kind := ItemData.CATEGORY_NAMES[item.category] as String
	var equip := item as EquipmentData
	if equip != null:
		kind = "EQUIP - " + String(EquipmentData.SLOT_NAMES[equip.slot]).to_upper()
	var lines := [
		[item.display_name.to_upper(), TITLE],
		[kind, DIM],
	]
	if equip != null:
		if equip.required_level > 1:
			lines.append(["NIVEL %d" % equip.required_level, TEXT if PlayerStats.level >= equip.required_level else BAD])
		if equip.required_job != &"":
			var job := JobData.find(equip.required_job)
			var job_name := job.display_name.to_upper() if job != null else String(equip.required_job).to_upper()
			lines.append(["CLASSE " + job_name, TEXT if PlayerStats.has_job(equip.required_job) else BAD])
	if item.description != "":
		lines.append([item.description.to_upper(), TEXT])
	if equip != null:
		for bonus in equip.bonus_lines():
			lines.append([bonus, HEAL])
	if item.effect_text() != "":
		lines.append([item.effect_text(), HEAL])
	if item.sell_price() > 0:
		lines.append(["VENDE POR %d" % item.sell_price(), DIM])
	if hint != "":
		lines.append([hint, WARN])
	return lines


## Caixa com as linhas ([texto, cor]) ao lado do mouse (dentro da tela).
func _draw_tooltip(lines: Array) -> void:
	var w := 0
	for line in lines:
		w = maxi(w, PixelFont.text_width(line[0], 1))
	var box_size := Vector2(w + 10, lines.size() * 9 + 6)
	# Posição em coordenadas da janela, mas mantida dentro da tela.
	var screen := get_viewport_rect().size
	var global_pos := global_position + _mouse + Vector2(10, 10)
	global_pos.x = clampf(global_pos.x, 2, screen.x - box_size.x - 2)
	global_pos.y = clampf(global_pos.y, 2, screen.y - box_size.y - 2)
	var box := Rect2((global_pos - global_position).round(), box_size)
	draw_rect(box, OUTLINE)
	draw_rect(box, BORDER, false, 1.0)
	for i in lines.size():
		PixelFont.draw_text(self, box.position + Vector2(5, 4 + i * 9), lines[i][0], lines[i][1], 1)


func _draw_right(text: String, right_top: Vector2, color: Color) -> void:
	var w := PixelFont.text_width(text, 1)
	PixelFont.draw_text(self, Vector2(right_top.x - w, right_top.y), text, color, 1, OUTLINE)


func _draw_centered(text: String, rect: Rect2, color: Color) -> void:
	var w := PixelFont.text_width(text, 1)
	PixelFont.draw_text(self, (rect.get_center() - Vector2(w / 2.0, 2)).round(), text, color, 1)
