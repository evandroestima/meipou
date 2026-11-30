class_name SkillProjectile
extends Area2D
## Base dos projéteis de habilidade: voa na horizontal a partir do conjurador, atravessa
## plataformas e chama _on_hit_monster() em cada monstro vivo que tocar (até `max_hits`; depois
## disso `is_spent()` fica verdadeiro e o projétil deve sumir), ou
## _on_max_distance() ao fim do alcance. A arte deve apontar para a esquerda (espelha à direita).
## Cena: Area2D (máscara monsters) com AnimatedSprite2D e CollisionShape2D.

@export var speed: float = 220.0
@export var max_distance: float = 240.0
## Quantos monstros diferentes acerta antes de parar (1 = some no primeiro).
@export var max_hits: int = 1

var direction: int = 1
var damage_range: Vector2i = Vector2i(1, 1)

var _travelled: float = 0.0
var _done: bool = false
var _hit: Array[Monster] = []

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


## Chamado pelo Player logo depois de adicionar a cena ao mundo.
func activate(caster: Player, skill: SkillData) -> void:
	direction = caster.facing
	global_position = caster.global_position + Vector2(caster.projectile_spawn_offset.x * direction,
			caster.projectile_spawn_offset.y)
	damage_range = skill.scaled_damage(caster)
	sprite.flip_h = direction > 0


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _done:
		return
	var step := speed * delta
	position.x += step * direction
	_travelled += step
	if _travelled >= max_distance:
		_done = true
		_on_max_distance()


func _on_body_entered(body: Node2D) -> void:
	if _done:
		return
	var monster := body as Monster
	if monster == null or monster.state == Monster.State.DEAD or _hit.has(monster):
		return
	_hit.append(monster)
	if _hit.size() >= max_hits:
		_done = true
	# Adiado: sair do callback de física (subclasses podem consultar a física / criar corpos).
	_on_hit_monster.call_deferred(monster)


## Já acertou tudo o que podia (ou chegou ao fim do alcance).
func is_spent() -> bool:
	return _done


func roll_damage() -> int:
	return randi_range(damage_range.x, damage_range.y)


## Sobrescreva. Padrão: dano no alvo e some.
func _on_hit_monster(monster: Monster) -> void:
	if is_instance_valid(monster):
		monster.take_damage(roll_damage(), global_position.x - direction * 10.0)
	if is_spent():
		queue_free()


## Sobrescreva. Padrão: some rapidamente.
func _on_max_distance() -> void:
	set_deferred("monitoring", false)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.12)
	tween.tween_callback(queue_free)
