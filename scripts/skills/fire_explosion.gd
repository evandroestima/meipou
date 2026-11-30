class_name FireExplosion
extends Node2D
## Explosão da Bola de Fogo: no primeiro frame de física acerta todos os monstros num
## círculo (até `max_targets`, os mais próximos primeiro), com knockback para fora do
## centro. Some quando a animação termina.

@export var radius: float = 36.0
@export var max_targets: int = 8

## Dano (mín, máx) de cada alvo; definido por quem cria a explosão.
var damage_range: Vector2i = Vector2i(1, 1)

var _damage_done: bool = false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	sprite.animation_finished.connect(queue_free)
	sprite.play(&"explode")


func _physics_process(_delta: float) -> void:
	if _damage_done:
		return
	_damage_done = true
	for monster in _monsters_in_radius():
		monster.take_damage(randi_range(damage_range.x, damage_range.y), global_position.x)


func _monsters_in_radius() -> Array[Monster]:
	var circle := CircleShape2D.new()
	circle.radius = radius
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = circle
	params.transform = Transform2D(0.0, global_position)
	params.collision_mask = PhysicsLayers.MONSTERS
	var found: Array[Monster] = []
	for result in get_world_2d().direct_space_state.intersect_shape(params, 32):
		var monster := result.collider as Monster
		if monster != null and monster.state != Monster.State.DEAD and not found.has(monster):
			found.append(monster)
	found.sort_custom(func(a: Monster, b: Monster) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	return found.slice(0, max_targets)
