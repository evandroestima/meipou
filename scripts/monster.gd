class_name Monster
extends CharacterBody2D
## Monstro básico: anda de um lado para o outro, vira nas bordas, nas paredes e no limite
## da patrulha, pode parar de vez em quando, leva knockback ao ser atingido e causa dano
## ao encostar no jogador.
## Origem nos pés. Jogador e monstros não colidem entre si (camadas diferentes).
## O nó "Sprite" pode ser um Sprite2D (estático, com "respiração" procedural) ou um
## AnimatedSprite2D com as animações "idle", "move" e "hit".

signal died(monster: Monster)

const GROUP := &"monsters"
## Tom azulado enquanto congelado.
const FROZEN_TINT := Color(0.6, 0.8, 1.0)

enum State { IDLE, WALK, HURT, DEAD }

@export var max_hp: int = 30
@export var walk_speed: float = 28.0
@export var contact_damage_min: int = 4
@export var contact_damage_max: int = 7
## EXP dada ao jogador ao morrer.
@export var xp_reward: int = 5
## Tabela de drops: cada entrada é sorteada de forma independente ao morrer.
@export var drops: Array[DropEntry] = []
@export var gravity: float = 900.0
@export var knockback: Vector2 = Vector2(70, -70)
@export var hurt_time: float = 0.4

@export_group("IA")
## Distância máxima (px) que anda para cada lado a partir de onde nasceu. 0 = sem limite
## (só vira em bordas e paredes).
@export var patrol_radius: float = 0.0
## Se desligado, só anda de um lado para o outro, sem pausas.
@export var idles: bool = true
## Duração mínima/máxima de cada caminhada antes de parar (s).
@export var walk_time: Vector2 = Vector2(2.0, 4.0)
## Duração mínima/máxima de cada pausa (s).
@export var idle_time: Vector2 = Vector2(1.0, 2.5)

@export_group("Visual")
## Marque se a arte olha para a esquerda (aí espelha ao andar para a direita).
@export var sprite_faces_left: bool = false
## Estica/achata o sprite em loop (para sprites sem animação própria).
@export var procedural_bob: bool = true
## Altura (px acima dos pés) da barra de HP; os números de dano aparecem acima dela.
@export var hp_bar_height: float = 22.0

@onready var sprite: Node2D = $Sprite
@onready var edge_ray: RayCast2D = $EdgeRay
@onready var contact_area: Area2D = $ContactArea
@onready var _animated: AnimatedSprite2D = sprite as AnimatedSprite2D

var hp: int
var state: State = State.WALK
## 1 = direita, -1 = esquerda.
var dir: int = 1
var _state_time_left: float = 0.0
var _anim_time: float = 0.0
var _edge_ray_offset: float
var _home_x: float
var _frozen_left: float = 0.0
var _frozen_overlay: AnimatedSprite2D


func _ready() -> void:
	add_to_group(GROUP)
	hp = max_hp
	_home_x = global_position.x
	_edge_ray_offset = absf(edge_ray.position.x)
	_set_dir(1 if randf() < 0.5 else -1)
	_enter_state(State.WALK)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	velocity.y = minf(velocity.y + gravity * delta, 400.0)
	if _frozen_left > 0.0:
		_process_frozen(delta)
		return
	_state_time_left -= delta

	match state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if _state_time_left <= 0.0:
				if randf() < 0.5:
					_set_dir(-dir)
				_enter_state(State.WALK)
		State.WALK:
			if is_on_floor() and (is_on_wall() or not edge_ray.is_colliding() or _past_patrol_limit()):
				_set_dir(-dir)
			velocity.x = dir * walk_speed
			if idles and _state_time_left <= 0.0:
				_enter_state(State.IDLE)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
			if _state_time_left <= 0.0:
				_enter_state(State.WALK)

	move_and_slide()
	_deal_contact_damage()
	_animate(delta)


# --- Congelamento -------------------------------------------------------------

## Congela por `duration` s: parado, sem dano de contato, animação pausada, azulado.
## `overlay_frames` (animação "frozen") é mostrado em volta do monstro. Congelar de novo renova.
func freeze(duration: float, overlay_frames: SpriteFrames = null) -> void:
	if state == State.DEAD:
		return
	_frozen_left = maxf(_frozen_left, duration)
	sprite.self_modulate = FROZEN_TINT
	if _animated != null:
		_animated.pause()
	if overlay_frames != null and _frozen_overlay == null:
		_frozen_overlay = AnimatedSprite2D.new()
		_frozen_overlay.sprite_frames = overlay_frames
		_frozen_overlay.offset = Vector2(0, -18)  # quadro 40×36: base no pé
		_frozen_overlay.z_index = 1
		add_child(_frozen_overlay)
		_frozen_overlay.play(&"frozen")


func is_frozen() -> bool:
	return _frozen_left > 0.0


func _process_frozen(delta: float) -> void:
	velocity.x = 0.0
	move_and_slide()
	_frozen_left -= delta
	if _frozen_left <= 0.0:
		_unfreeze()


func _unfreeze() -> void:
	_frozen_left = 0.0
	sprite.self_modulate = Color.WHITE
	if _frozen_overlay != null:
		_frozen_overlay.queue_free()
		_frozen_overlay = null
	_enter_state(State.WALK)
	if _animated != null:
		_animated.play()


## Passou do limite da patrulha andando para longe de casa.
func _past_patrol_limit() -> bool:
	return patrol_radius > 0.0 and (global_position.x - _home_x) * dir > patrol_radius


func _enter_state(new_state: State) -> void:
	state = new_state
	match new_state:
		State.IDLE:
			_state_time_left = randf_range(idle_time.x, idle_time.y)
		State.WALK:
			_state_time_left = randf_range(walk_time.x, walk_time.y)
		State.HURT:
			_state_time_left = hurt_time
	_update_animation()


func _set_dir(new_dir: int) -> void:
	dir = new_dir
	sprite.set("flip_h", (dir > 0) if sprite_faces_left else (dir < 0))
	edge_ray.position.x = _edge_ray_offset * dir
	edge_ray.force_raycast_update()


func _deal_contact_damage() -> void:
	for body in contact_area.get_overlapping_bodies():
		if body is Player:
			body.take_damage(randi_range(contact_damage_min, contact_damage_max), global_position.x)


## Chamado pelo ataque do jogador. `source_x` é a posição x de quem bateu (define o knockback).
func take_damage(amount: int, source_x: float) -> void:
	if state == State.DEAD:
		return
	hp = maxi(hp - amount, 0)
	DamageNumber.spawn(get_tree(), global_position + Vector2(0, -hp_bar_height - 12), amount, DamageNumber.COLOR_TO_MONSTER)
	_flash()
	queue_redraw()
	if hp == 0:
		_die()
		return
	if is_frozen():
		return  # congelado: sem knockback nem animação de dano
	var away: float = signf(global_position.x - source_x)
	if away == 0.0:
		away = -dir
	velocity = Vector2(away * knockback.x, knockback.y)
	_set_dir(-int(away))  # vira para quem bateu
	_enter_state(State.HURT)


func _die() -> void:
	if is_frozen():
		_unfreeze()
	state = State.DEAD
	_update_animation()
	velocity = Vector2.ZERO
	collision_layer = 0
	contact_area.set_deferred("monitoring", false)
	PlayerStats.add_exp(xp_reward)
	DamageNumber.spawn_text(get_tree(), global_position + Vector2(0, -hp_bar_height), "+%d EXP" % xp_reward,
			DamageNumber.COLOR_EXP, 1, 1.2)
	# Adiado: cria corpos de física fora do callback de física atual.
	_spawn_drops.call_deferred()
	died.emit(self)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)


## Sorteia cada entrada da tabela e espalha os drops que caírem, lado a lado.
func _spawn_drops() -> void:
	var dropped: Array[DropEntry] = []
	for entry in drops:
		if entry != null and randf() <= entry.chance:
			dropped.append(entry)
	var parent := get_parent()
	for i in dropped.size():
		var spread := (i - (dropped.size() - 1) / 2.0) * 30.0 + randf_range(-12.0, 12.0)
		var entry := dropped[i]
		var item := entry.roll_item() if entry.kind == DropEntry.Kind.ITEM else null
		if entry.kind == DropEntry.Kind.ITEM and item == null:
			continue
		Drop.spawn(parent, global_position + Vector2(0, -6), entry.kind, entry.roll_amount(), spread, item)


func _flash() -> void:
	sprite.modulate = Color(1.0, 0.45, 0.45)
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)


## Com AnimatedSprite2D: idle parado, move andando, hit ao apanhar/morrer.
func _update_animation() -> void:
	if _animated == null:
		return
	var anim: StringName
	match state:
		State.IDLE:
			anim = &"idle"
		State.WALK:
			anim = &"move"
		State.HURT, State.DEAD:
			anim = &"hit"
	if _animated.sprite_frames.has_animation(anim) and _animated.animation != anim:
		_animated.play(anim)


## "Respiração" procedural: estica e achata o sprite (os pés ficam fixos graças ao offset).
func _animate(delta: float) -> void:
	if not procedural_bob:
		return
	var speed := 10.0 if state == State.WALK else 4.0
	_anim_time += delta * speed
	var s := sin(_anim_time) * 0.07
	sprite.scale = Vector2(1.0 + s, 1.0 - s)


func _draw() -> void:
	# Barra de HP acima do monstro, só depois de levar dano.
	if hp >= max_hp or state == State.DEAD:
		return
	var bar := Rect2(-10, -hp_bar_height, 20, 3)
	draw_rect(bar.grow(1), Color(0.12, 0.08, 0.14))
	draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * hp / float(max_hp)), bar.size.y)), Color(0.35, 0.85, 0.35))
