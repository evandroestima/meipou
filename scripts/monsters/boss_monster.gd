class_name BossMonster
extends Monster
## Chefe: um Monster agressivo, sem knockback (super_armor), que não congela, com dois ataques
## enquanto persegue o jogador:
## - PISÃO (jogador perto, até `stomp_trigger_range`): se agacha por `stomp_windup` s (aviso) e
##   solta uma onda no chão que acerta quem estiver no chão até `stomp_radius` — pular escapa.
## - PEDRA (jogador longe, até `throw_range`): prepara por `throw_windup` s e arremessa
##   `projectile_scene` (MonsterProjectile) em arco até onde o jogador está.
## Entre ataques espera `attack_cooldown` s. Com HP <= `enrage_ratio` fica furioso (uma vez):
## mais rápido, ataca mais vezes e fica avermelhado.
## Grupo "bosses": a barra de HP no topo da tela (BossBar) acha o chefe por ele.

signal enraged

const BOSS_GROUP := &"bosses"
const ENRAGE_TINT := Color(1.0, 0.7, 0.65)

@export_group("Chefe")
@export var stomp_trigger_range: float = 70.0
@export var stomp_radius: float = 120.0
@export var stomp_windup: float = 0.7
@export var stomp_damage: Vector2i = Vector2i(38, 52)
@export var throw_range: float = 300.0
@export var throw_windup: float = 0.45
@export var projectile_scene: PackedScene
@export var projectile_damage: Vector2i = Vector2i(26, 36)
## Altura (acima dos pés) de onde sai a pedra.
@export var throw_height: float = 52.0
@export var attack_cooldown: float = 2.6
@export_range(0.0, 1.0, 0.05) var enrage_ratio: float = 0.5
@export var enrage_speed_scale: float = 1.4
@export var enrage_cooldown_scale: float = 0.6

enum Attack { NONE, STOMP, THROW }

var is_enraged: bool = false
var _attack: Attack = Attack.NONE
var _windup_left: float = 0.0
var _cooldown_left: float = 1.0
## Onda do pisão: tempo restante do desenho (s).
var _shock_left: float = 0.0
const SHOCK_TIME := 0.35
var _base_bob: bool


func _ready() -> void:
	super._ready()
	add_to_group(BOSS_GROUP)
	_base_bob = procedural_bob
	DamageNumber.spawn_text(get_tree(), global_position + Vector2(0, -hp_bar_height - 24),
			"%s APARECEU" % display_name, Combat.level_color(level), 1, 3.0)


func _physics_process(delta: float) -> void:
	if _shock_left > 0.0:
		_shock_left -= delta
		queue_redraw()
	if state != State.DEAD:
		_cooldown_left -= delta
	super._physics_process(delta)


func _process_chase() -> void:
	if _attack != Attack.NONE:
		velocity.x = 0.0
		_windup_left -= get_physics_process_delta_time()
		if _windup_left <= 0.0:
			_release_attack()
		return
	var player := _player()
	if player != null and _cooldown_left <= 0.0 and is_on_floor():
		var dx := absf(player.global_position.x - global_position.x)
		if dx <= stomp_trigger_range:
			_start_attack(Attack.STOMP, stomp_windup)
			return
		if dx <= throw_range and projectile_scene != null:
			_start_attack(Attack.THROW, throw_windup)
			return
	super._process_chase()


func _start_attack(attack: Attack, windup: float) -> void:
	_attack = attack
	_windup_left = windup
	var player := _player()
	if player != null:
		var dx := player.global_position.x - global_position.x
		if absf(dx) > 2.0:
			_set_dir(1 if dx > 0.0 else -1)
	# Aviso: agacha (pisão) ou recua o corpo (pedra).
	procedural_bob = false
	var tween := create_tween()
	var pose := Vector2(1.18, 0.8) if attack == Attack.STOMP else Vector2(0.9, 1.08)
	tween.tween_property(sprite, "scale", pose, windup * 0.8)


func _release_attack() -> void:
	match _attack:
		Attack.STOMP:
			_stomp()
		Attack.THROW:
			_throw()
	_attack = Attack.NONE
	_cooldown_left = attack_cooldown * (enrage_cooldown_scale if is_enraged else 1.0)
	var tween := create_tween()
	tween.tween_property(sprite, "scale", Vector2.ONE, 0.12)
	tween.tween_callback(func() -> void: procedural_bob = _base_bob)


func _stomp() -> void:
	_shock_left = SHOCK_TIME
	var player := _player()
	if player == null or player.hp <= 0:
		return
	var offset := player.global_position - global_position
	if player.is_on_floor() and absf(offset.x) <= stomp_radius and absf(offset.y) <= 24.0:
		player.take_damage(randi_range(stomp_damage.x, stomp_damage.y), global_position.x, level)


func _throw() -> void:
	var player := _player()
	if player == null:
		return
	var rock := projectile_scene.instantiate() as MonsterProjectile
	get_parent().add_child(rock)
	rock.global_position = global_position + Vector2(10 * dir, -throw_height)
	rock.launch(player.global_position + Vector2(0, -24), randi_range(projectile_damage.x, projectile_damage.y), level)


## Interrompe o ataque em preparação (ex.: morreu).
func _cancel_attack() -> void:
	_attack = Attack.NONE
	sprite.scale = Vector2.ONE
	procedural_bob = _base_bob


func take_damage(amount: int, source_x: float) -> int:
	var dealt := super.take_damage(amount, source_x)
	if not is_enraged and state != State.DEAD and hp <= max_hp * enrage_ratio:
		_enrage()
	return dealt


func _enrage() -> void:
	is_enraged = true
	walk_speed *= enrage_speed_scale
	sprite.self_modulate = ENRAGE_TINT
	DamageNumber.spawn_text(get_tree(), global_position + Vector2(0, -hp_bar_height - 24),
			"%s SE ENFURECEU" % display_name, DamageNumber.COLOR_CRIT, 1, 2.5)
	enraged.emit()


func _die() -> void:
	_cancel_attack()
	super._die()


## Chefe: a barra de HP fica no topo da tela (BossBar), não sobre ele.
func _draw() -> void:
	if _shock_left > 0.0:
		var t := 1.0 - _shock_left / SHOCK_TIME
		var reach := stomp_radius * t
		var color := Color(0.85, 0.7, 0.45, 1.0 - t)
		for side: float in [-1.0, 1.0]:
			draw_line(Vector2(side * reach * 0.3, -1), Vector2(side * reach, -1), color, 3.0)
			draw_rect(Rect2(side * reach - 3, -10 * (1.0 - t) - 4, 6, 6), color)
