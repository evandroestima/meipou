class_name Eruption
extends Node2D
## Erupcao (Piromante): uma coluna de fogo sobe do chão à frente do conjurador. Acerta até
## `max_targets` monstros na coluna uma vez e os deixa queimando (Monster.burn): a cada segundo
## `burn_ratio` × o dano causado, por `burn_time` × escala do nível (SkillData.effect_per_level).
## Desenhada em código. Origem no chão, no centro da coluna.

@export var distance: float = 72.0
@export var half_width: float = 34.0
@export var height: float = 80.0
@export var max_targets: int = 5
@export var hit_time: float = 0.12
@export var burn_ratio: float = 0.2
@export var burn_time: float = 4.0

const LIFETIME := 0.7
const CORE := Color(1.0, 0.92, 0.5)
const FLAME := Color(1.0, 0.55, 0.15)
const DARK := Color(0.85, 0.2, 0.1)

var damage_range: Vector2i = Vector2i(1, 1)
var _burn_duration: float = 4.0
var _time: float = 0.0
var _hit_done: bool = false
var _tongues: Array = []  # [x, fase, altura relativa]


func activate(caster: Player, skill: SkillData) -> void:
	damage_range = skill.scaled_damage(caster)
	_burn_duration = burn_time * skill.current_effect_scale()
	global_position = caster.global_position + Vector2(distance * caster.facing, 0)


func _ready() -> void:
	z_index = 5
	for i in 9:
		_tongues.append([randf_range(-1.0, 1.0), randf() * TAU, randf_range(0.5, 1.0)])


func _process(delta: float) -> void:
	_time += delta
	if not _hit_done and _time >= hit_time:
		_hit_done = true
		_strike()
	if _time >= LIFETIME:
		queue_free()
	queue_redraw()


## Monstros vivos na coluna, os mais perto do centro primeiro.
func targets() -> Array[Monster]:
	var found: Array[Monster] = []
	for node in get_tree().get_nodes_in_group(Monster.GROUP):
		var monster := node as Monster
		if monster == null or monster.state == Monster.State.DEAD:
			continue
		var offset := monster.global_position - global_position
		if absf(offset.x) <= half_width and offset.y >= -height and offset.y <= 24.0:
			found.append(monster)
	found.sort_custom(func(a: Monster, b: Monster) -> bool:
		return absf(a.global_position.x - global_position.x) < absf(b.global_position.x - global_position.x))
	return found.slice(0, max_targets)


func _strike() -> void:
	for monster in targets():
		var dealt := monster.take_damage(randi_range(damage_range.x, damage_range.y), global_position.x)
		if dealt > 0 and is_instance_valid(monster) and monster.state != Monster.State.DEAD:
			monster.burn(maxi(1, roundi(dealt * burn_ratio)), _burn_duration)


func _draw() -> void:
	var grow := clampf(_time / 0.15, 0.0, 1.0)
	var fade := clampf((LIFETIME - _time) / 0.3, 0.0, 1.0)
	draw_rect(Rect2(-half_width, -3, half_width * 2.0, 3), Color(DARK, 0.6 * fade))
	for tongue: Array in _tongues:
		var x: float = roundf(tongue[0] * half_width * 0.8)
		var h: float = roundf(height * tongue[2] * grow * (0.8 + 0.2 * sin(_time * 18.0 + tongue[1])))
		var w := 8.0
		draw_rect(Rect2(x - w / 2.0, -h, w, h), Color(DARK, fade))
		draw_rect(Rect2(x - w / 2.0 + 2, -h * 0.85, w - 4, h * 0.85), Color(FLAME, fade))
		draw_rect(Rect2(x - 1, -h * 0.55, 2, h * 0.55), Color(CORE, fade))
	for i in 6:
		var t := fmod(_time * 1.6 + i * 0.17, 1.0)
		var ember := Vector2(roundf(sin(i * 2.3) * half_width * 0.7), roundf(-t * height * 1.2))
		draw_rect(Rect2(ember, Vector2(2, 2)), Color(CORE, fade * (1.0 - t)))
