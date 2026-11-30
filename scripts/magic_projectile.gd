class_name MagicProjectile
extends Area2D
## Projétil mágico: voa em linha reta na horizontal, atravessa plataformas, acerta até
## `max_hits` monstros diferentes (dano + impacto em cada) e some depois disso ou ao
## percorrer `max_distance`. Usado pela magia básica (H, via launch()) e pela habilidade
## Arcana (via activate(), com max_hits > 1).
## A arte (art/magia/projetil.png) aponta para a esquerda; espelha ao voar para a direita.

const IMPACT_SCENE := preload("res://scenes/effects/magic_impact.tscn")

@export var speed: float = 240.0
@export var max_distance: float = 260.0
## Quantos monstros diferentes acerta antes de sumir (1 = some no primeiro).
@export var max_hits: int = 1

## 1 = direita, -1 = esquerda. Defina antes de adicionar à cena (ou use launch()).
var direction: int = 1
## Dano (mín, máx), definido por quem dispara (o Player calcula a partir de INT).
var damage_range: Vector2i = Vector2i(1, 1)

var _travelled: float = 0.0
var _done: bool = false
var _hit: Array[Monster] = []

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


## Cria o projétil em `at` (global) voando na direção `dir` e o adiciona a `parent`.
static func launch(scene: PackedScene, parent: Node, at: Vector2, dir: int, damage: Vector2i) -> MagicProjectile:
	var projectile := scene.instantiate() as MagicProjectile
	projectile.direction = dir
	projectile.damage_range = damage
	parent.add_child(projectile)
	projectile.global_position = at
	return projectile


## Como habilidade (SkillData.effect_scene): sai do conjurador com o dano escalado.
func activate(caster: Player, skill: SkillData) -> void:
	direction = caster.facing
	damage_range = skill.scaled_damage(caster)
	global_position = caster.global_position + Vector2(caster.projectile_spawn_offset.x * direction,
			caster.projectile_spawn_offset.y)
	sprite.flip_h = direction > 0


func _ready() -> void:
	sprite.flip_h = direction > 0
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _done:
		return
	var step := speed * delta
	position.x += step * direction
	_travelled += step
	if _travelled >= max_distance:
		_fizzle()


func _on_body_entered(body: Node2D) -> void:
	if _done:
		return
	var monster := body as Monster
	if monster == null or monster.state == Monster.State.DEAD or _hit.has(monster):
		return
	_hit.append(monster)
	# source_x atrás do projétil: o knockback empurra o monstro no sentido do voo.
	monster.take_damage(randi_range(damage_range.x, damage_range.y), global_position.x - direction * 10.0)
	var impact := IMPACT_SCENE.instantiate() as Node2D
	get_parent().add_child.call_deferred(impact)
	impact.set_deferred("global_position", global_position)
	if _hit.size() >= max_hits:
		_done = true
		queue_free()


## Fim do alcance: some rapidamente.
func _fizzle() -> void:
	_done = true
	set_deferred("monitoring", false)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.12)
	tween.tween_callback(queue_free)
