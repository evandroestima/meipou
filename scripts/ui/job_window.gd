extends NpcWindow
## Avanço de classe (aberta pelo Npc com `job_advancer`): mostra a classe atual e as classes
## que avançam dela (JobData.next_jobs), com requisitos (verde = cumpre, vermelho = falta),
## bônus e o botão AVANCAR. Grupo "job_window". Trava o jogador (ver NpcWindow).
## A altura acompanha o número de opções (ex.: 3 caminhos do Mago).

const MARGIN := 8
const OPTION_Y := 30
const OPTION_H := 58
const BUTTON_SIZE := Vector2(52, 13)

const MEETS := Color(0.45, 1.0, 0.45)
const BUTTON := Color(0.30, 0.55, 0.30)
const BUTTON_HOVER := Color(0.45, 0.80, 0.45)
const BUTTON_OFF := Color(0.25, 0.22, 0.30)


func _ready() -> void:
	super._ready()
	add_to_group(&"job_window")


func bind(player: Player) -> void:
	super.bind(player)
	PlayerStats.stats_changed.connect(queue_redraw)


func open(npc: Node2D, npc_name: String) -> void:
	title = npc_name
	_fit()
	open_for(npc)


func _fit() -> void:
	var height := OPTION_Y + maxi(_options().size(), 1) * OPTION_H + 16
	if window_size.y != height:
		window_size.y = height
		size = window_size
		queue_redraw()


func _options() -> Array[JobData]:
	var current := PlayerStats.job_data()
	return current.next_jobs() if current != null else ([] as Array[JobData])


func _button_rect(index: int) -> Rect2:
	var top := OPTION_Y + index * OPTION_H
	return Rect2(Vector2(window_size.x - MARGIN - BUTTON_SIZE.x, top + 2), BUTTON_SIZE)


func _on_background_clicked(pos: Vector2) -> void:
	var options := _options()
	for i in options.size():
		if _button_rect(i).has_point(pos):
			var problem := PlayerStats.advance_job(options[i])
			if problem == "":
				_fit()
				show_message("AGORA VOCE E %s" % options[i].display_name.to_upper())
			else:
				show_message("PRECISA " + problem)
			return


func _draw_extra() -> void:
	var current := PlayerStats.job_data()
	var current_name := current.display_name.to_upper() if current != null else "?"
	PixelFont.draw_text(self, Vector2(MARGIN, 19), "CLASSE ATUAL: " + current_name, DIM, 1, OUTLINE)
	var options := _options()
	if options.is_empty():
		PixelFont.draw_text(self, Vector2(MARGIN, OPTION_Y + 6), "JA TE ENSINEI TUDO O QUE SEI.", TEXT, 1, OUTLINE)
	for i in options.size():
		_draw_option(i, options[i])
	PixelFont.draw_text(self, Vector2(MARGIN, window_size.y - 20), "ESC: SAIR", DIM, 1, OUTLINE)


func _draw_option(index: int, job: JobData) -> void:
	var top := OPTION_Y + index * OPTION_H
	draw_rect(Rect2(MARGIN - 3, top - 2, window_size.x - 2 * MARGIN + 6, OPTION_H - 4), SLOT_BG)
	PixelFont.draw_text(self, Vector2(MARGIN, top + 4), job.display_name.to_upper(), TITLE, 1, OUTLINE)
	PixelFont.draw_text(self, Vector2(MARGIN, top + 14), job.description.to_upper(), TEXT, 1, OUTLINE)

	# Requisitos: verde se cumpre, vermelho se falta.
	var x := float(MARGIN)
	var level_text := "NIVEL %d" % job.required_level
	PixelFont.draw_text(self, Vector2(x, top + 26), level_text, MEETS if PlayerStats.level >= job.required_level else BAD, 1, OUTLINE)
	x += PixelFont.text_width(level_text, 1) + 10
	if job.required_stat_value > 0:
		var stat_ok := PlayerStats.get_stat(job.required_stat) >= job.required_stat_value
		var stat_text := "%s %d" % [PlayerStats.STAT_NAMES[job.required_stat], job.required_stat_value]
		PixelFont.draw_text(self, Vector2(x, top + 26), stat_text, MEETS if stat_ok else BAD, 1, OUTLINE)
		x += PixelFont.text_width(stat_text, 1) + 10
	if job.required_quest != null:
		var quest_ok := Quests.status(job.required_quest) == Quests.Status.DONE
		PixelFont.draw_text(self, Vector2(x, top + 26), "MISSAO: " + job.required_quest.title.to_upper(),
				MEETS if quest_ok else BAD, 1, OUTLINE)

	# Bônus ao avançar.
	var bonus: PackedStringArray = []
	if job.bonus_max_hp > 0:
		bonus.append("HP MAX +%d" % job.bonus_max_hp)
	if job.bonus_max_mp > 0:
		bonus.append("MP MAX +%d" % job.bonus_max_mp)
	if job.bonus_sp > 0:
		bonus.append("SP +%d" % job.bonus_sp)
	bonus.append("NOVAS HABILIDADES")
	PixelFont.draw_text(self, Vector2(MARGIN, top + 37), "  ".join(bonus), HEAL, 1, OUTLINE)

	var rect := _button_rect(index)
	var can := PlayerStats.job_requirement_problem(job) == ""
	draw_rect(rect, (BUTTON_HOVER if rect.has_point(_mouse) else BUTTON) if can else BUTTON_OFF)
	_draw_centered("AVANCAR", rect, TEXT if can else DIM)
