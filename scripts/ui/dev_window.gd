extends GameWindow
## Painel de desenvolvimento (TEMPORÁRIO — ver DevTools): só abre (tecla `dev_panel`, F1) num
## personagem criado com MODO DEV, e só nas builds em que DevTools.available().
## Cada linha: nome, valor atual e botões. Tudo passa pelo PlayerStats/Inventory, então o
## autosave grava as mudanças como qualquer progresso.
## Chame bind(player) uma vez.

const MARGIN := 8
const ROWS_Y := 20
const ROW_H := 14
const BUTTON_H := 11

const VALUE := Color(0.55, 0.9, 1.0)
const BUTTON := Color(0.30, 0.22, 0.42)
const BUTTON_HOVER := Color(0.50, 0.38, 0.70)
const DEV := Color(1.0, 0.45, 0.85)

var _player: Player


func bind(player: Player) -> void:
	_player = player
	PlayerStats.stats_changed.connect(queue_redraw)
	PlayerStats.skills_changed.connect(queue_redraw)
	PlayerStats.coins_changed.connect(func(_c: int) -> void: queue_redraw())
	PlayerStats.exp_changed.connect(func(_e: int, _n: int) -> void: queue_redraw())


func _unhandled_input(event: InputEvent) -> void:
	if not DevTools.active():
		visible = false
		return
	super._unhandled_input(event)


## [rótulo, valor, [[botão, Callable], ...]]
func _rows() -> Array:
	var need := PlayerStats.exp_to_next(PlayerStats.level)
	var job := PlayerStats.job_data()
	return [
		["NIVEL", str(PlayerStats.level), [
			["-10", _set_level.bind(-10)], ["-1", _set_level.bind(-1)],
			["+1", _set_level.bind(1)], ["+10", _set_level.bind(10)]]],
		["EXP", "%d%%" % roundi(100.0 * PlayerStats.current_exp / maxf(need, 1.0)), [
			["+50%", func() -> void: PlayerStats.add_exp(ceili(need / 2.0))]]],
		["AP", str(PlayerStats.ability_points), [
			["+5", PlayerStats.dev_add_points.bind(5, 0)], ["+50", PlayerStats.dev_add_points.bind(50, 0)],
			["DEVOLVER", PlayerStats.dev_reset_stats]]],
		["SP", str(PlayerStats.skill_points), [
			["+5", PlayerStats.dev_add_points.bind(0, 5)], ["+50", PlayerStats.dev_add_points.bind(0, 50)]]],
		["HABILIDADES", "", [
			["TODAS MAX", PlayerStats.dev_max_skills], ["DEVOLVER SP", PlayerStats.dev_reset_skills]]],
		["CLASSE", job.display_name.to_upper() if job != null else "?", [
			["ANTERIOR", _cycle_job.bind(-1)], ["PROXIMA", _cycle_job.bind(1)]]],
		["MOEDAS", str(PlayerStats.coins), [
			["+1000", PlayerStats.add_coins.bind(1000)], ["+100000", PlayerStats.add_coins.bind(100000)]]],
		["ITENS", "", [
			["EQUIPAMENTOS", _give_items.bind(ItemData.Category.EQUIP, 1)],
			["USO X50", _give_items.bind(ItemData.Category.USE, 50)]]],
		["HP MP", "", [["ENCHER", _fill]]],
		["INVENCIVEL", "SIM" if _player != null and _player.dev_invincible else "NAO", [
			["ALTERNAR", _toggle_invincible]]],
	]


## Retângulos dos botões de uma linha (alinhados à direita).
func _button_rects(row: int, buttons: Array) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var x := window_size.x - MARGIN
	var y := ROWS_Y + row * ROW_H
	for i in range(buttons.size() - 1, -1, -1):
		var w := PixelFont.text_width(buttons[i][0], 1) + 8
		x -= w
		rects.push_front(Rect2(x, y, w, BUTTON_H))
		x -= 3
	return rects


func _on_background_clicked(pos: Vector2) -> void:
	var rows := _rows()
	for r in rows.size():
		var buttons: Array = rows[r][2]
		var rects := _button_rects(r, buttons)
		for i in rects.size():
			if rects[i].grow(1).has_point(pos):
				(buttons[i][1] as Callable).call()
				queue_redraw()
				return


# --- Ações -------------------------------------------------------------------------

func _set_level(delta: int) -> void:
	PlayerStats.dev_set_level(PlayerStats.level + delta)
	show_message("NIVEL %d" % PlayerStats.level)


func _cycle_job(step: int) -> void:
	var jobs := JobData.all().duplicate()
	jobs.sort_custom(func(a: JobData, b: JobData) -> bool:
		var da := a.lineage().size()
		var db := b.lineage().size()
		return da < db or (da == db and String(a.id) < String(b.id)))
	var current := 0
	for i in jobs.size():
		if jobs[i].id == PlayerStats.job:
			current = i
	PlayerStats.dev_set_job(jobs[wrapi(current + step, 0, jobs.size())])


func _give_items(category: ItemData.Category, amount: int) -> void:
	var left := 0
	for id in ItemDB.all_ids():
		var item := ItemDB.find(id)
		if item != null and item.category == category:
			left += Inventory.add_item(item, amount)
	show_message("INVENTARIO CHEIO" if left > 0 else "ITENS ADICIONADOS")


func _fill() -> void:
	if _player != null:
		_player.heal(_player.max_hp, _player.max_mp)


func _toggle_invincible() -> void:
	if _player != null:
		_player.dev_invincible = not _player.dev_invincible


# --- Desenho -----------------------------------------------------------------------

func _draw_extra() -> void:
	var rows := _rows()
	for r in rows.size():
		var y := ROWS_Y + r * ROW_H
		PixelFont.draw_text(self, Vector2(MARGIN, y + 3), rows[r][0], TEXT, 1, OUTLINE)
		if rows[r][1] != "":
			PixelFont.draw_text(self, Vector2(MARGIN + 62, y + 3), rows[r][1], VALUE, 1, OUTLINE)
		var buttons: Array = rows[r][2]
		var rects := _button_rects(r, buttons)
		for i in rects.size():
			draw_rect(rects[i], BUTTON_HOVER if rects[i].has_point(_mouse) else BUTTON)
			_draw_centered(buttons[i][0], rects[i], TEXT)
	PixelFont.draw_text(self, Vector2(MARGIN, window_size.y - 20), "SO EM PERSONAGENS DEV", DEV, 1, OUTLINE)
