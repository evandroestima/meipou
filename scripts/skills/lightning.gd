class_name Lightning
extends Node2D
## Raio: cai sobre o monstro mais próximo à frente do conjurador (dentro de `search_range`)
## ou, sem alvo, a `fallback_distance` à frente. No quadro `damage_frame` da animação acerta
## até `max_targets` monstros numa coluna de `strike_half_width` px para cada lado.
## A origem do nó fica no pé do raio.

@export var search_range: Vector2 = Vector2(200, 90)
@export var fallback_distance: float = 110.0
@export var strike_half_width: float = 32.0
@export var strike_height: float = 96.0
@export var max_targets: int = 3
## Quadro em que o dano acontece (o raio mais grosso).
@export var damage_frame: int = 1

var damage_range: Vector2i = Vector2i(1, 1)
var _damage_done: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func activate(caster: Player, skill: SkillData) -> void:
	damage_range = skill.scaled_damage(caster)
	var target := _find_target(caster)
	if target != null:
		global_position = target.global_position
	else:
		global_position = caster.global_position + Vector2(fallback_distance * caster.facing, 0)


func _ready() -> void:
	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_finished.connect(queue_free)
	sprite.play(&"strike")


func _on_frame_changed() -> void:
	if not _damage_done and sprite.frame >= damage_frame:
		_damage_done = true
		_strike()


## Monstro vivo mais próximo à frente, dentro do alcance horizontal e vertical.
func _find_target(caster: Player) -> Monster:
	var best: Monster = null
	var best_dx := INF
	for node in get_tree().get_nodes_in_group(Monster.GROUP):
		var monster := node as Monster
		if monster == null or monster.state == Monster.State.DEAD:
			continue
		var offset := monster.global_position - caster.global_position
		var ahead := offset.x * caster.facing
		if ahead < 0.0 or ahead > search_range.x or absf(offset.y) > search_range.y:
			continue
		if ahead < best_dx:
			best = monster
			best_dx = ahead
	return best


func _strike() -> void:
	var hits: Array[Monster] = []
	for node in get_tree().get_nodes_in_group(Monster.GROUP):
		var monster := node as Monster
		if monster == null or monster.state == Monster.State.DEAD:
			continue
		var offset := monster.global_position - global_position
		if absf(offset.x) <= strike_half_width and offset.y <= 8.0 and offset.y >= -strike_height:
			hits.append(monster)
	hits.sort_custom(func(a: Monster, b: Monster) -> bool:
		return absf(a.global_position.x - global_position.x) < absf(b.global_position.x - global_position.x))
	for monster in hits.slice(0, max_targets):
		monster.take_damage(randi_range(damage_range.x, damage_range.y), global_position.x)
