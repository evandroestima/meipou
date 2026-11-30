class_name MagicShield
extends Node2D
## Escudo: bolha presa ao conjurador que absorve até `capacity` de dano por `duration`
## segundos. capacidade = base_absorb + INT × absorb_per_int. Pisca nos últimos segundos
## e some ao esgotar ou expirar. Usar de novo substitui o escudo atual.

@export var duration: float = 15.0
@export var base_absorb: int = 20
@export var absorb_per_int: float = 2.0
## Pisca quando falta isto para acabar.
@export var warn_time: float = 3.0

var capacity: int = 0
var time_left: float = 0.0
var _ending: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func activate(caster: Player, skill: SkillData) -> void:
	# Escala com o nível da habilidade (SkillData.effect_per_level).
	var level_scale := skill.current_effect_scale() if skill != null else 1.0
	capacity = roundi((base_absorb + caster.total_stat(PlayerStats.Stat.INT) * absorb_per_int) * level_scale)
	time_left = duration
	reparent(caster, false)
	position = Vector2.ZERO
	caster.set_shield(self)


func _ready() -> void:
	sprite.play(&"shield")


func _process(delta: float) -> void:
	if _ending:
		return
	time_left -= delta
	if time_left <= 0.0:
		end()
	elif time_left < warn_time:
		sprite.modulate.a = 0.35 if int(time_left * 8.0) % 2 == 0 else 1.0


## Absorve o que puder de `amount`; retorna o dano que ainda passa.
func absorb(amount: int) -> int:
	if _ending:
		return amount
	var absorbed := mini(amount, capacity)
	capacity -= absorbed
	if capacity <= 0:
		end()
	return amount - absorbed


func is_active() -> bool:
	return not _ending


func end() -> void:
	if _ending:
		return
	_ending = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
