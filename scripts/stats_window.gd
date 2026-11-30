extends Control
## Janela de atributos (ação `stats_window`, padrão C; configurável no menu). Mostra a classe,
## STR/DEX/INT/LUK (total, com o bônus dos equipamentos em verde), os pontos livres (AP), o dano,
## a defesa, o crítico (LUK) e a esquiva (DEX) — ver Combat. Clique no "+" gasta 1 AP; Shift+clique gasta todos naquele atributo.
## Chame bind(player) uma vez (o dano vem das fórmulas do Player).

const WINDOW_SIZE := Vector2(124, 168)
const MARGIN := 8
const ROW_H := 11
const ROWS_Y := 30
const PLUS_SIZE := 9

const BG := Color(0.10, 0.07, 0.13)
const BORDER := Color(0.55, 0.45, 0.75)
const TITLE := Color(1.0, 0.85, 0.3)
const TEXT := Color(1, 1, 1)
const DIM := Color(0.65, 0.62, 0.72)
const POINTS := Color(0.55, 0.9, 1.0)
const BONUS := Color(0.45, 1.0, 0.45)
const PLUS_BG := Color(0.30, 0.55, 0.30)
const PLUS_HOVER := Color(0.45, 0.80, 0.45)
const OUTLINE := Color(0.05, 0.03, 0.07)

## Atributos ainda sem uso aparecem mais apagados (hoje todos têm efeito).
const USED_STATS := [0, 1, 2, 3]

var _player: Player
var _hover: int = -1


func bind(player: Player) -> void:
	_player = player
	PlayerStats.stats_changed.connect(queue_redraw)
	Settings.bindings_changed.connect(queue_redraw)
	player.equipment.equipment_changed.connect(func(_s: int, _i: EquipmentData) -> void: queue_redraw())


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = WINDOW_SIZE
	var screen := get_viewport_rect().size
	position = Vector2(screen.x - WINDOW_SIZE.x - MARGIN, 40)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("stats_window"):
		visible = not visible
		_hover = -1
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		visible = false
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hover := _plus_at(event.position)
		if hover != _hover:
			_hover = hover
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var stat := _plus_at(event.position)
		if stat >= 0:
			var amount := PlayerStats.ability_points if event.shift_pressed else 1
			PlayerStats.spend_points(stat, amount)
		accept_event()


## Índice do atributo cujo "+" está sob `pos`, ou -1.
func _plus_at(pos: Vector2) -> int:
	if PlayerStats.ability_points <= 0:
		return -1
	for i in PlayerStats.STAT_NAMES.size():
		if _plus_rect(i).grow(1).has_point(pos):
			return i
	return -1


func _plus_rect(index: int) -> Rect2:
	return Rect2(WINDOW_SIZE.x - MARGIN - PLUS_SIZE, ROWS_Y + index * ROW_H - 2, PLUS_SIZE, PLUS_SIZE)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, WINDOW_SIZE), BG)
	draw_rect(Rect2(Vector2.ZERO, WINDOW_SIZE), BORDER, false, 1.0)
	PixelFont.draw_text(self, Vector2(MARGIN, 7), "ATRIBUTOS", TITLE, 1, OUTLINE)
	_draw_right(Settings.short_key_label(&"stats_window", 6), Vector2(WINDOW_SIZE.x - MARGIN, 7), DIM)

	var job := PlayerStats.job_data()
	PixelFont.draw_text(self, Vector2(MARGIN, 18), "CLASSE", DIM, 1, OUTLINE)
	_draw_right(job.display_name.to_upper() if job != null else "?", Vector2(WINDOW_SIZE.x - MARGIN, 18), TITLE)

	var value_x := WINDOW_SIZE.x - MARGIN - PLUS_SIZE - 6
	for i in PlayerStats.STAT_NAMES.size():
		var y := ROWS_Y + i * ROW_H
		var color := TEXT if USED_STATS.has(i) else DIM
		PixelFont.draw_text(self, Vector2(MARGIN, y), PlayerStats.STAT_NAMES[i], color, 1, OUTLINE)
		var bonus := _player.equipment.stat_bonus(i) if _player != null else 0
		_draw_right(str(PlayerStats.get_stat(i) + bonus), Vector2(value_x, y), color)
		if bonus != 0:
			_draw_right("%+d" % bonus, Vector2(value_x - 22, y), BONUS)
		if PlayerStats.ability_points > 0:
			var rect := _plus_rect(i)
			draw_rect(rect, PLUS_HOVER if _hover == i else PLUS_BG)
			PixelFont.draw_text(self, rect.position + Vector2(3, 2), "+", TEXT)

	var y := ROWS_Y + 4 * ROW_H + 2
	PixelFont.draw_text(self, Vector2(MARGIN, y), "PONTOS", POINTS, 1, OUTLINE)
	_draw_right(str(PlayerStats.ability_points), Vector2(value_x, y), POINTS)

	y += ROW_H + 2
	draw_line(Vector2(MARGIN, y - 3), Vector2(WINDOW_SIZE.x - MARGIN, y - 3), BORDER)
	if _player != null:
		var melee := _player.melee_damage_range()
		var magic := _player.magic_damage_range()
		PixelFont.draw_text(self, Vector2(MARGIN, y + 2), "ATAQUE", TEXT, 1, OUTLINE)
		_draw_right("%d-%d" % [melee.x, melee.y], Vector2(value_x, y + 2), TEXT)
		PixelFont.draw_text(self, Vector2(MARGIN, y + 2 + ROW_H), "MAGIA", TEXT, 1, OUTLINE)
		_draw_right("%d-%d" % [magic.x, magic.y], Vector2(value_x, y + 2 + ROW_H), TEXT)
		PixelFont.draw_text(self, Vector2(MARGIN, y + 2 + ROW_H * 2), "DEFESA", TEXT, 1, OUTLINE)
		_draw_right(str(_player.defense()), Vector2(value_x, y + 2 + ROW_H * 2), TEXT)
		PixelFont.draw_text(self, Vector2(MARGIN, y + 2 + ROW_H * 3), "CRITICO", TEXT, 1, OUTLINE)
		_draw_right("%d%%" % roundi(Combat.crit_chance(_player) * 100.0), Vector2(value_x, y + 2 + ROW_H * 3), TEXT)
		PixelFont.draw_text(self, Vector2(MARGIN, y + 2 + ROW_H * 4), "ESQUIVA", TEXT, 1, OUTLINE)
		_draw_right("%.1f%%" % (Combat.dodge_chance(_player, PlayerStats.level) * 100.0), Vector2(value_x, y + 2 + ROW_H * 4), TEXT)

	if PlayerStats.ability_points > 0:
		PixelFont.draw_text(self, Vector2(MARGIN, WINDOW_SIZE.y - 11), "SHIFT+CLIQUE: TODOS", DIM, 1, OUTLINE)


## Texto alinhado à direita terminando em `right_top.x`.
func _draw_right(text: String, right_top: Vector2, color: Color) -> void:
	var w := PixelFont.text_width(text, 1)
	PixelFont.draw_text(self, Vector2(right_top.x - w, right_top.y), text, color, 1, OUTLINE)
