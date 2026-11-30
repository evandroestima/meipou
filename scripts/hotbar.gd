extends Control
## Hotbar das habilidades (teclas 1–6), à direita no painel do rodapé, acima da barra de EXP.
## Cada slot mostra o ícone, a tecla e o estado:
## - em recarga: sombra em "relógio" (o setor escuro encolhe no sentido horário) + segundos;
## - sem MP: ícone azulado;
## - bloqueada (Player.skill_lock): escurecida + motivo curto ("MAGO", "LV12", "SP" = falta
##   aprender na janela de habilidades);
## - ainda não implementada: escurecida.
## Arraste uma habilidade da janela de habilidades (ou de outro slot) para um slot para
## colocá-la ali; botão direito limpa o slot. O Control cobre só a área dos slots.
## Chame bind(player) uma vez.

const SLOT := 32
const GAP := 3
const RIGHT_MARGIN := 8
## Distância do fundo da tela até a base dos slots (deixa a barra de EXP livre embaixo).
const BOTTOM_OFFSET := 14

const FRAME := Color(0.12, 0.08, 0.14)
const FRAME_READY := Color(0.55, 0.45, 0.75)
const SHADE := Color(0.0, 0.0, 0.0, 0.62)
const LOCKED := Color(0.0, 0.0, 0.0, 0.7)
const NO_MP := Color(0.15, 0.25, 0.75, 0.45)
const TEXT := Color(1, 1, 1)
const LEVEL_TEXT := Color(1.0, 0.55, 0.45)
const DROP_OK := Color(0.85, 0.75, 1.0)

var _player: Player
var _drop_hover: int = -1


func bind(player: Player) -> void:
	_player = player


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Cobre só a faixa dos slots (o resto da tela continua recebendo o mouse).
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	var screen := get_viewport_rect().size
	var total := SkillSet.SLOT_COUNT * SLOT + (SkillSet.SLOT_COUNT - 1) * GAP
	position = Vector2(screen.x - RIGHT_MARGIN - total, screen.y - BOTTOM_OFFSET - SLOT)
	size = Vector2(total, SLOT)


func _slot_at(pos: Vector2) -> int:
	for slot in SkillSet.SLOT_COUNT:
		if _slot_rect(slot).has_point(pos):
			return slot
	return -1


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_RIGHT and _player != null:
		var slot := _slot_at(button.position)
		if slot >= 0:
			_player.skills.set_slot(slot, null)
		accept_event()


## Arrastar de um slot para outro troca os dois.
func _get_drag_data(at_position: Vector2) -> Variant:
	var slot := _slot_at(at_position)
	var skill := _player.skills.get_skill(slot) if _player != null and slot >= 0 else null
	if skill == null:
		return null
	var preview := TextureRect.new()
	preview.texture = skill.icon
	preview.position = -Vector2(SLOT, SLOT) / 2.0
	var holder := Control.new()
	holder.add_child(preview)
	set_drag_preview(holder)
	return {"type": "skill", "skill": skill}


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	var ok: bool = _player != null and data is Dictionary and data.get("type") == "skill" 			and data.get("skill") is SkillData and _slot_at(at_position) >= 0
	if ok and (data.skill as SkillData).passive:
		ok = false  # passivas não vão para a barra
	_drop_hover = _slot_at(at_position) if ok else -1
	return ok


func _drop_data(at_position: Vector2, data: Variant) -> void:
	_player.skills.set_slot(_slot_at(at_position), data.skill)
	_drop_hover = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		_drop_hover = -1


func _process(_delta: float) -> void:
	queue_redraw()  # recargas animam a cada frame


func _slot_rect(slot: int) -> Rect2:
	return Rect2(slot * (SLOT + GAP), 0, SLOT, SLOT)


func _draw() -> void:
	if _player == null:
		return
	for slot in SkillSet.SLOT_COUNT:
		var rect := _slot_rect(slot)
		var skill := _player.skills.get_skill(slot)
		draw_rect(rect.grow(1), FRAME)
		if slot == _drop_hover:
			draw_rect(rect.grow(1), DROP_OK, false, 1.0)
		if skill == null or skill.icon == null:
			_draw_key(slot, rect)
			continue
		draw_texture_rect(skill.icon, rect, false)

		var lock := _player.skill_lock(skill)
		var ratio := _player.skills.cooldown_ratio(slot)
		if lock != "":
			draw_rect(rect, LOCKED)
		elif ratio > 0.0:
			_draw_cooldown(rect, ratio)
			var secs := str(ceili(_player.skills.cooldown_left(slot)))
			var w := PixelFont.text_width(secs, 2)
			PixelFont.draw_text(self, (rect.get_center() - Vector2(w / 2.0, 5)).round(), secs, TEXT, 2, FRAME)
		elif _player.mp < skill.current_mp_cost():
			draw_rect(rect, NO_MP)
		elif slot != _drop_hover:
			draw_rect(rect.grow(1), FRAME_READY, false, 1.0)

		var label := _lock_label(skill, lock)
		if label != "":
			var lw := PixelFont.text_width(label, 1)
			PixelFont.draw_text(self, Vector2(rect.end.x - lw - 1, rect.end.y - 7), label, LEVEL_TEXT, 1, FRAME)
		_draw_key(slot, rect)


## Motivo curto do bloqueio, que caiba no slot.
func _lock_label(skill: SkillData, lock: String) -> String:
	if lock == "" or lock == "EM BREVE":
		return ""
	if lock.begins_with("SO "):
		return lock.trim_prefix("SO ")
	if lock.begins_with("LV "):
		return "LV%d" % skill.min_level
	return "SP"  # falta aprender (gastar SP na janela de habilidades)


## Tecla configurada para o slot (Settings), abreviada.
func _draw_key(slot: int, rect: Rect2) -> void:
	var label := Settings.short_key_label(StringName("skill_%d" % (slot + 1)))
	PixelFont.draw_text(self, rect.position + Vector2(2, 2), label, TEXT, 1, FRAME)


## Setor escuro que começa cheio e encolhe no sentido horário a partir do topo.
func _draw_cooldown(rect: Rect2, ratio: float) -> void:
	# Quase cheio: o setor vira um círculo quase fechado (polígono degenerado).
	if ratio >= 0.98:
		draw_rect(rect, SHADE)
		return
	if ratio <= 0.01:
		return
	var center := rect.get_center()
	var radius := rect.size.length()  # maior que o slot; recortado pelo quadrado abaixo
	var start := -PI / 2.0 + (1.0 - ratio) * TAU
	var end := -PI / 2.0 + TAU
	var points := PackedVector2Array([center])
	var steps := maxi(2, ceili(24 * ratio))
	for i in steps + 1:
		var a := lerpf(start, end, float(i) / steps)
		points.append(center + Vector2(cos(a), sin(a)) * radius)
	var square := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])
	for poly in Geometry2D.intersect_polygons(points, square):
		if poly.size() >= 3 and not Geometry2D.triangulate_polygon(poly).is_empty():
			draw_colored_polygon(poly, SHADE)
