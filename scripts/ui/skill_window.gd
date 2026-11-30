extends GameWindow
## Janela de habilidades (ação `skill_window`, padrão K): uma aba por classe (JobData) da
## linhagem do personagem e das classes que vêm depois da atual (para ver as habilidades de cada
## caminho antes de escolher); as habilidades da aba (SkillData.job) com nível atual/máximo e os
## números do nível. A largura de cada aba acompanha o nome.
## - "+" gasta 1 SP (Shift+clique: o máximo possível); só aparece se puder aprender.
## - Arraste o ícone de uma habilidade aprendida para a hotbar (Hotbar aceita {"type": "skill"}).
## Chame bind(player) uma vez.

const MARGIN := 8
const TABS_Y := 18
const TAB_PAD := 8
const TAB_GAP := 2
const LIST_Y := 34
const ROW_H := 34
const PLUS_SIZE := 11

const POINTS := Color(0.55, 0.9, 1.0)
const LOCKED := Color(0.0, 0.0, 0.0, 0.6)
const PLUS_BG := Color(0.30, 0.55, 0.30)
const PLUS_HOVER := Color(0.45, 0.80, 0.45)

## Classe da aba aberta.
var tab: JobData

var _player: Player
var _shift: bool = false


func bind(player: Player) -> void:
	_player = player
	PlayerStats.skills_changed.connect(queue_redraw)
	PlayerStats.stats_changed.connect(queue_redraw)
	PlayerStats.job_changed.connect(func(job: JobData) -> void:
		tab = job
		queue_redraw())
	tab = PlayerStats.job_data()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_shift = event.shift_pressed
	super._gui_input(event)


## Abas: a linhagem da classe atual (da inicial até ela) e as classes seguintes.
func _tabs() -> Array[JobData]:
	var current := PlayerStats.job_data()
	if current == null:
		return [] as Array[JobData]
	var jobs := current.lineage()
	var next := current.next_jobs()
	next.sort_custom(func(a: JobData, b: JobData) -> bool: return String(a.id) < String(b.id))
	jobs.append_array(next)
	return jobs


func _tab_rect(index: int) -> Rect2:
	var tabs := _tabs()
	var x := float(MARGIN)
	for i in index:
		x += PixelFont.text_width(tabs[i].display_name.to_upper()) + TAB_PAD + TAB_GAP
	return Rect2(x, TABS_Y, PixelFont.text_width(tabs[index].display_name.to_upper()) + TAB_PAD, 11)


func _skills() -> Array[SkillData]:
	var result: Array[SkillData] = []
	for skill in SkillData.all():
		if tab != null and skill.job == tab.id:
			result.append(skill)
	return result


# --- Slots = ícones das habilidades da aba ---------------------------------------

func _slot_count() -> int:
	return _skills().size()


func _slot_rect(index: int) -> Rect2:
	return Rect2(MARGIN, LIST_Y + index * ROW_H, SLOT, SLOT)


func _slot_icon(index: int) -> Texture2D:
	return _skills()[index].icon


func _plus_rect(index: int) -> Rect2:
	return Rect2(window_size.x - MARGIN - PLUS_SIZE, LIST_Y + index * ROW_H + 10, PLUS_SIZE, PLUS_SIZE)


func _on_background_clicked(pos: Vector2) -> void:
	var tabs := _tabs()
	for i in tabs.size():
		if _tab_rect(i).has_point(pos):
			tab = tabs[i]
			_hover = -1
			return
	var skills := _skills()
	for i in skills.size():
		if _plus_rect(i).grow(1).has_point(pos):
			var problem := PlayerStats.learn_problem(skills[i])
			if problem != "":
				show_message(problem)
			else:
				PlayerStats.learn_skill(skills[i], skills[i].max_level if _shift else 1)
			return


func _tooltip_lines(index: int) -> Array:
	var skill := _skills()[index]
	var level := skill.current_level()
	var job := JobData.find(skill.job)
	var lines := [[skill.display_name.to_upper(), TITLE]]
	var req := "NIVEL MIN %d" % skill.min_level
	if job != null:
		req = "CLASSE %s  %s" % [job.display_name.to_upper(), req]
	var meets := PlayerStats.has_job(skill.job) and PlayerStats.level >= skill.min_level
	lines.append([req, TEXT if meets else BAD])
	if skill.description != "":
		lines.append([skill.description.to_upper(), TEXT])
	if level > 0:
		lines.append(["NIVEL %d: %s" % [level, skill.level_summary(level)], HEAL])
	if level < skill.max_level:
		lines.append(["PROXIMO %d: %s" % [level + 1, skill.level_summary(level + 1)], DIM])
	if not skill.is_implemented():
		lines.append(["EM BREVE", WARN])
	elif skill.passive:
		lines.append(["PASSIVA: VALE SEMPRE", WARN])
	elif level > 0:
		lines.append(["ARRASTE PARA A BARRA", WARN])
	return lines


## Arrastar uma habilidade aprendida para a hotbar.
func _get_drag_data(at_position: Vector2) -> Variant:
	var index := _slot_at(at_position)
	if index < 0:
		return null
	var skill := _skills()[index]
	if skill.current_level() <= 0 or skill.passive:
		return null
	var preview := TextureRect.new()
	preview.texture = skill.icon
	preview.position = -Vector2(SLOT, SLOT) / 2.0
	var holder := Control.new()
	holder.add_child(preview)
	set_drag_preview(holder)
	return {"type": "skill", "skill": skill}


func _draw_extra() -> void:
	var tabs := _tabs()
	for i in tabs.size():
		var rect := _tab_rect(i)
		var selected := tab != null and tabs[i].id == tab.id
		draw_rect(rect, SLOT_HOVER if selected else SLOT_BG)
		_draw_centered(tabs[i].display_name.to_upper(), rect, OUTLINE if selected else DIM)
	_draw_right("SP %d" % PlayerStats.skill_points, Vector2(window_size.x - MARGIN, TABS_Y + 3), POINTS)

	var skills := _skills()
	if skills.is_empty():
		PixelFont.draw_text(self, Vector2(MARGIN, LIST_Y + 4), "NENHUMA HABILIDADE", DIM, 1, OUTLINE)
	for i in skills.size():
		var skill := skills[i]
		var level := skill.current_level()
		var rect := _slot_rect(i)
		if level <= 0:
			draw_rect(rect, LOCKED)
		var x := rect.end.x + 6
		PixelFont.draw_text(self, Vector2(x, rect.position.y + 3), skill.display_name.to_upper(), TEXT if level > 0 else DIM, 1, OUTLINE)
		PixelFont.draw_text(self, Vector2(x, rect.position.y + 13), "NIVEL %d/%d" % [level, skill.max_level], POINTS, 1, OUTLINE)
		var summary := skill.level_summary(maxi(level, 1))
		PixelFont.draw_text(self, Vector2(x, rect.position.y + 23), summary, DIM, 1, OUTLINE)

		var problem := PlayerStats.learn_problem(skill)
		var plus := _plus_rect(i)
		if problem == "":
			draw_rect(plus, PLUS_HOVER if plus.has_point(_mouse) else PLUS_BG)
			PixelFont.draw_text(self, plus.position + Vector2(4, 3), "+", TEXT)
		elif problem == "NIVEL MAXIMO":
			_draw_right("MAX", Vector2(plus.end.x, plus.position.y + 3), HEAL)
		elif problem != "SEM SP":
			_draw_right(problem, Vector2(plus.end.x, plus.position.y + 3), BAD)

	PixelFont.draw_text(self, Vector2(MARGIN, window_size.y - 20), "SHIFT+CLIQUE NO +: TODOS OS SP", DIM, 1, OUTLINE)
