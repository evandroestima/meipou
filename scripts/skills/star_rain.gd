class_name StarRain
extends Node2D
## Chuva de Estrelas (Arcanista): estrelas caem numa área à frente do conjurador. Acerta até
## `max_targets` monstros na área, `hits` vezes cada (um número por acerto), a cada
## `hit_interval` s a partir de `first_hit`. A área cresce com o nível (effect_per_level).
## Desenhada em código. Origem no chão, no centro da área.

@export var distance: float = 96.0
@export var half_width: float = 80.0
@export var height: float = 96.0
@export var max_targets: int = 6
@export var hits: int = 3
@export var first_hit: float = 0.3
@export var hit_interval: float = 0.18
@export var star_count: int = 14

const STAR := Color(1.0, 0.92, 0.55)
const TRAIL := Color(0.75, 0.55, 1.0)
const GLOW := Color(0.7, 0.5, 1.0, 0.35)

var damage_range: Vector2i = Vector2i(1, 1)
var _time: float = 0.0
var _hits_done: int = 0
var _stars: Array = []  # [x, atraso, velocidade]


func activate(caster: Player, skill: SkillData) -> void:
	damage_range = skill.scaled_damage(caster)
	half_width *= skill.current_effect_scale()
	global_position = caster.global_position + Vector2(distance * caster.facing, 0)


func _ready() -> void:
	z_index = 5
	for i in star_count:
		_stars.append([randf_range(-1.0, 1.0), randf_range(0.0, first_hit + hit_interval * hits * 0.8), randf_range(420.0, 560.0)])


func _process(delta: float) -> void:
	_time += delta
	while _hits_done < hits and _time >= first_hit + _hits_done * hit_interval:
		_hits_done += 1
		_strike()
	var end_time := first_hit + hit_interval * hits + 0.3
	modulate.a = clampf((end_time + 0.2 - _time) / 0.2, 0.0, 1.0)
	if _time >= end_time + 0.2:
		queue_free()
	queue_redraw()


## Monstros vivos na área, os mais perto do centro primeiro.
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
		return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position))
	return found.slice(0, max_targets)


func _strike() -> void:
	for monster in targets():
		monster.take_damage(randi_range(damage_range.x, damage_range.y), global_position.x)


func _draw() -> void:
	draw_rect(Rect2(-half_width, -3, half_width * 2.0, 3), GLOW)
	for star: Array in _stars:
		var t: float = _time - star[1]
		if t < 0.0:
			continue
		var y: float = -170.0 + t * star[2]
		if y > 0.0:
			continue
		var x: float = star[0] * half_width + (y + 170.0) * 0.25
		var pos := Vector2(roundf(x), roundf(y))
		draw_line(pos, pos + Vector2(-10, -40), Color(TRAIL, 0.6), 2.0)
		draw_rect(Rect2(pos - Vector2(1, 3), Vector2(3, 7)), STAR)
		draw_rect(Rect2(pos - Vector2(3, 1), Vector2(7, 3)), STAR)
