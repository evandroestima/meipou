class_name MonsterProjectile
extends Area2D
## Projétil de monstro (ex.: pedra do Golem): voa em arco (gravidade) até o alvo, atravessa o
## cenário e acerta o jogador uma vez (Player.take_damage, que pode esquivar). Some ao acertar,
## depois de `lifetime` s ou ao cair abaixo do mapa.
## Cena: Area2D (camada 0, máscara player) com um Sprite2D "Sprite" e CollisionShape2D.

@export var gravity_force: float = 500.0
## Tempo de voo até o ponto mirado (s). Menor = arremesso mais reto e rápido.
@export var flight_time: float = 0.9
@export var lifetime: float = 3.0
@export var spin_speed: float = 9.0

var damage: int = 10
var source_level: int = 1
var velocity: Vector2 = Vector2.ZERO
var _age: float = 0.0
var _done: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## Mira em `target` (posição global): calcula a velocidade para chegar lá em flight_time.
func launch(target: Vector2, hit_damage: int, level: int) -> void:
	damage = hit_damage
	source_level = level
	var t := flight_time
	var delta_pos := target - global_position
	velocity = Vector2(delta_pos.x / t, (delta_pos.y - 0.5 * gravity_force * t * t) / t)


func _physics_process(delta: float) -> void:
	if _done:
		return
	velocity.y += gravity_force * delta
	position += velocity * delta
	rotation += spin_speed * delta * signf(velocity.x)
	_age += delta
	if _age >= lifetime or global_position.y > 2000.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _done:
		return
	var player := body as Player
	if player == null:
		return
	_done = true
	player.take_damage(damage, global_position.x, source_level)
	set_deferred("monitoring", false)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.6, 1.6), 0.1)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.1)
	tween.tween_callback(queue_free)
