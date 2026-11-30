class_name Hud
extends Control
## HUD: nível, HP, MP e moedas no canto superior esquerdo; painel opaco no rodapé com a
## barra de EXP (a hotbar é desenhada por cima dele, no nó Hotbar).
## A câmera desce BOTTOM_PANEL_HEIGHT além do fim do mapa (ver main.gd), então o chão
## nunca fica escondido atrás do painel.
## Chame bind(player) uma vez. Nível, EXP e moedas vêm do autoload PlayerStats.

const BG := Color(0.12, 0.08, 0.14)
const TEXT := Color(1, 1, 1)
const HP_FILL := Color(0.9, 0.25, 0.3)
const MP_FILL := Color(0.25, 0.5, 0.95)
const EXP_FILL := Color(0.95, 0.85, 0.25)
const AP_TEXT := Color(0.55, 0.9, 1.0)
const HINT := Color(0.6, 0.56, 0.7)
const DEV_TEXT := Color(1.0, 0.45, 0.85)
const BUFF_TEXT := Color(0.8, 0.65, 1.0)
const HP_BAR_SIZE := Vector2(80, 5)
## Altura da barra de EXP (o texto de 5 px fica centralizado dentro dela).
const EXP_BAR_HEIGHT := 7
const MARGIN := 8
## Altura do painel do rodapé (hotbar + barra de EXP).
const BOTTOM_PANEL_HEIGHT := 50
const PANEL := Color(0.09, 0.06, 0.12)
const PANEL_BORDER := Color(0.35, 0.28, 0.5)

## Nome do mapa: sempre no canto superior direito; grande no centro por BANNER_TIME s ao entrar.
const BANNER_TIME := 3.0
const QUEST_TITLE := Color(1.0, 0.85, 0.3)
const QUEST_DONE := Color(0.45, 1.0, 0.45)
## Máximo de missões acompanhadas no canto direito.
const TRACKED_QUESTS := 3

var _player: Player
var _map_name: String = ""
var _banner_left: float = 0.0
var _hp: int = 0
var _max_hp: int = 1
var _mp: int = 0
var _max_mp: int = 1


func bind(player: Player) -> void:
	_player = player
	player.buffs_changed.connect(queue_redraw)
	player.hp_changed.connect(_on_hp_changed)
	_on_hp_changed(player.hp, player.max_hp)
	player.mp_changed.connect(_on_mp_changed)
	_on_mp_changed(player.mp, player.max_mp)
	PlayerStats.exp_changed.connect(func(_e: int, _n: int) -> void: queue_redraw())
	PlayerStats.leveled_up.connect(func(_l: int) -> void: queue_redraw())
	PlayerStats.coins_changed.connect(func(_c: int) -> void: queue_redraw())
	PlayerStats.stats_changed.connect(queue_redraw)
	PlayerStats.skills_changed.connect(queue_redraw)
	PlayerStats.name_changed.connect(func(_n: String) -> void: queue_redraw())
	Settings.bindings_changed.connect(queue_redraw)
	Quests.quests_changed.connect(queue_redraw)


func show_map_name(map_name: String) -> void:
	_map_name = map_name
	_banner_left = BANNER_TIME if map_name != "" else 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _banner_left > 0.0:
		_banner_left -= delta
		queue_redraw()
	elif _player != null and not _player.active_buffs().is_empty():
		queue_redraw()  # contagem dos buffs


func _on_hp_changed(hp: int, max_hp: int) -> void:
	_hp = hp
	_max_hp = maxi(max_hp, 1)
	queue_redraw()


func _on_mp_changed(mp: int, max_mp: int) -> void:
	_mp = mp
	_max_mp = maxi(max_mp, 1)
	queue_redraw()


func _draw() -> void:
	var screen := get_viewport_rect().size
	var x := float(MARGIN)

	# Nome, nível e classe
	var name_text := PlayerStats.character_name
	PixelFont.draw_text(self, Vector2(x, 8), name_text, TEXT, 1, BG)
	var info_x := x + PixelFont.text_width(name_text, 1) + 6
	var level_text := "LV %d" % PlayerStats.level
	PixelFont.draw_text(self, Vector2(info_x, 8), level_text, EXP_FILL, 1, BG)
	info_x += PixelFont.text_width(level_text, 1) + 6
	var job := PlayerStats.job_data()
	if job != null:
		var job_text := job.display_name.to_upper()
		PixelFont.draw_text(self, Vector2(info_x, 8), job_text, TEXT, 1, BG)
		info_x += PixelFont.text_width(job_text, 1) + 8
	# Pontos livres: lembra de abrir a janela de atributos (AP) ou de habilidades (SP).
	if PlayerStats.ability_points > 0:
		var hint := "AP %d  %s" % [PlayerStats.ability_points, Settings.short_key_label(&"stats_window", 6)]
		PixelFont.draw_text(self, Vector2(info_x, 8), hint, AP_TEXT, 1, BG)
		info_x += PixelFont.text_width(hint, 1) + 8
	if PlayerStats.skill_points > 0:
		var hint := "SP %d  %s" % [PlayerStats.skill_points, Settings.short_key_label(&"skill_window", 6)]
		PixelFont.draw_text(self, Vector2(info_x, 8), hint, AP_TEXT, 1, BG)
		info_x += PixelFont.text_width(hint, 1) + 8
	# Personagem dev: lembra a tecla do painel (temporário, ver DevTools).
	if DevTools.active():
		var dev_hint := "DEV  %s" % Settings.short_key_label(&"dev_panel", 6)
		PixelFont.draw_text(self, Vector2(info_x, 8), dev_hint, DEV_TEXT, 1, BG)

	# HP
	PixelFont.draw_text(self, Vector2(x, 16), "HP", TEXT, 1, BG)
	var bar_pos := Vector2(x + 12, 16)
	_draw_bar(Rect2(bar_pos, HP_BAR_SIZE), float(_hp) / float(_max_hp), HP_FILL)
	PixelFont.draw_text(self, bar_pos + Vector2(HP_BAR_SIZE.x + 5, 0), "%d/%d" % [_hp, _max_hp], TEXT, 1, BG)

	# MP
	PixelFont.draw_text(self, Vector2(x, 24), "MP", TEXT, 1, BG)
	var mp_pos := Vector2(x + 12, 24)
	_draw_bar(Rect2(mp_pos, HP_BAR_SIZE), float(_mp) / float(_max_mp), MP_FILL)
	PixelFont.draw_text(self, mp_pos + Vector2(HP_BAR_SIZE.x + 5, 0), "%d/%d" % [_mp, _max_mp], TEXT, 1, BG)

	# Moedas
	Drop.draw_coin(self, Vector2(x, 32), 999)  # ícone fixo (moeda de ouro)
	PixelFont.draw_text(self, Vector2(x + 11, 33), str(PlayerStats.coins), TEXT, 1, BG)

	# Buffs ativos (ex.: FOCO ARCANO 54S)
	if _player != null:
		var buff_y := 42.0
		for buff: Array in _player.active_buffs():
			PixelFont.draw_text(self, Vector2(x, buff_y), "%s %dS" % [buff[0], ceili(buff[1])], BUFF_TEXT, 1, BG)
			buff_y += 8

	# Painel do rodapé
	var panel_top := screen.y - BOTTOM_PANEL_HEIGHT
	draw_rect(Rect2(0, panel_top, screen.x, BOTTOM_PANEL_HEIGHT), PANEL)
	draw_line(Vector2(0, panel_top), Vector2(screen.x, panel_top), PANEL_BORDER)
	# Dicas de teclas (as configuráveis vêm do Settings).
	var hints := "ESC MENU  %s ITENS  %s EQUIP  %s ATRIB  %s HABIL  %s MISSOES  %s FALAR" % [
			Settings.short_key_label(&"inventory_window", 6), Settings.short_key_label(&"equipment_window", 6),
			Settings.short_key_label(&"stats_window", 6), Settings.short_key_label(&"skill_window", 6),
			Settings.short_key_label(&"quest_window", 6), Settings.short_key_label(&"interact", 6)]
	PixelFont.draw_text(self, Vector2(MARGIN, panel_top + 8), hints, HINT, 1, BG)

	_draw_map_and_quests(screen)

	# EXP (base do painel, largura total)
	var need := PlayerStats.exp_to_next(PlayerStats.level)
	var exp_rect := Rect2(MARGIN + 16, screen.y - 3 - EXP_BAR_HEIGHT, screen.x - MARGIN * 2 - 16, EXP_BAR_HEIGHT)
	var ratio := 1.0 if need <= 0 else float(PlayerStats.current_exp) / float(need)
	_draw_bar(exp_rect, ratio, EXP_FILL)
	var text_y := exp_rect.position.y + 1
	PixelFont.draw_text(self, Vector2(MARGIN, text_y), "EXP", TEXT, 1, BG)
	var label := "100.00%" if need <= 0 else "%d/%d  %.2f%%" % [PlayerStats.current_exp, need, ratio * 100.0]
	var w := PixelFont.text_width(label, 1)
	PixelFont.draw_text(self, Vector2(roundf(exp_rect.get_center().x - w / 2.0), text_y), label, TEXT, 1, BG)


## Nome do mapa (canto superior direito + faixa central ao entrar) e as missões ativas.
func _draw_map_and_quests(screen: Vector2) -> void:
	var right := screen.x - MARGIN
	var y := 8.0
	if _map_name != "":
		_draw_right_text(_map_name, Vector2(right, y), TEXT)
		y += 12
	if _banner_left > 0.0:
		var alpha := clampf(_banner_left / 0.6, 0.0, 1.0)
		var w := PixelFont.text_width(_map_name, 3)
		PixelFont.draw_text(self, Vector2(roundf((screen.x - w) / 2.0), 70), _map_name, Color(QUEST_TITLE, alpha), 3, Color(BG, alpha))
	var active := Quests.active_quests()
	for i in mini(active.size(), TRACKED_QUESTS):
		var quest := active[i]
		var ready := Quests.status(quest) == Quests.Status.READY
		_draw_right_text(quest.title.to_upper(), Vector2(right, y), QUEST_DONE if ready else QUEST_TITLE)
		y += 8
		if ready:
			_draw_right_text("PRONTA - VOLTE AO NPC", Vector2(right, y), QUEST_DONE)
			y += 8
		else:
			for line: Array in Quests.objective_lines(quest):
				_draw_right_text(line[0], Vector2(right, y), QUEST_DONE if line[1] else HINT)
				y += 8
		y += 3


func _draw_right_text(text: String, right_top: Vector2, color: Color) -> void:
	PixelFont.draw_text(self, Vector2(right_top.x - PixelFont.text_width(text, 1), right_top.y), text, color, 1, BG)


func _draw_bar(rect: Rect2, ratio: float, fill: Color) -> void:
	draw_rect(rect.grow(1), BG)
	draw_rect(Rect2(rect.position, Vector2(roundf(rect.size.x * clampf(ratio, 0.0, 1.0)), rect.size.y)), fill)
