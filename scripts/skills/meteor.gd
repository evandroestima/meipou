class_name Meteor
extends Node2D
## Meteoro (Piromante): uma rocha em chamas cai do céu, em diagonal, num ponto à frente do
## conjurador e explode (FireExplosion de `explosion_scene`) com raio `radius` × escala do nível
## (SkillData.effect_per_level), acertando até `max_targets` monstros. Origem = ponto de impacto.

@export var distance: float = 120.0
@export var fall_time: float = 0.45
@export var start_offset: Vector2 = Vector2(-90, -230)
@export var radius: float = 52.0
@export var max_targets: int = 10
@export var explosion_scene: PackedScene

const ROCK := Color(0.45, 0.22, 0.15)
const FIRE := Color(1.0, 0.55, 0.15)
const CORE := Color(1.0, 0.9, 0.5)

var damage_range: Vector2i = Vector2i(1, 1)
var _radius: float = 52.0
var _facing: int = 1
var _time: float = 0.0
var _landed: bool = false


func activate(caster: Player, skill: SkillData) -> void:
	damage_range = skill.scaled_damage(caster)
	_radius = radius * skill.current_effect_scale()
	_facing = caster.facing
	global_position = caster.global_position + Vector2(distance * caster.facing, -6)


func _ready() -> void:
	z_index = 6


func _rock_position() -> Vector2:
	var t := clampf(_time / fall_time, 0.0, 1.0)
	return Vector2(start_offset.x * _facing, start_offset.y) * (1.0 - t * t)


func _process(delta: float) -> void:
	_time += delta
	if not _landed and _time >= fall_time:
		_landed = true
		_explode()
		queue_free()
		return
	queue_redraw()


func _explode() -> void:
	if explosion_scene == null:
		return
	var explosion := explosion_scene.instantiate() as FireExplosion
	explosion.damage_range = damage_range
	explosion.radius = _radius
	explosion.max_targets = max_targets
	explosion.scale = Vector2.ONE * maxf(1.0, snappedf(_radius / 26.0, 0.5))
	get_parent().add_child(explosion)
	explosion.global_position = global_position


func _draw() -> void:
	var pos := _rock_position().round()
	var back := Vector2(start_offset.x * _facing, start_offset.y).normalized()
	for i in 6:
		var p := (pos + back * (10.0 + i * 9.0)).round()
		draw_circle(p, 9.0 - i * 1.2, Color(FIRE, 0.8 - i * 0.12))
	draw_circle(pos, 10.0, FIRE)
	draw_circle(pos, 7.0, ROCK)
	draw_rect(Rect2(pos - Vector2(3, 3), Vector2(3, 3)), CORE)
