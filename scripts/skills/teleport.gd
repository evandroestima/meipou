class_name Teleport
extends Node2D
## Teleporte (instantâneo): move o conjurador `horizontal_distance` px para onde ele olha,
## ou `vertical_distance` px para cima/baixo se ↑/↓ estiver pressionado. Nunca deixa o
## jogador dentro de algo sólido: se o destino estiver ocupado, sobe até `max_step_up` px
## (pousa em cima de plataformas) e, se ainda não der, recua em direção à origem.
## Mostra a animação na origem (From) e no destino (To).

@export var horizontal_distance: float = 96.0
@export var vertical_distance: float = 80.0
@export var max_step_up: float = 40.0
@export var step: float = 4.0

@onready var from_sprite: AnimatedSprite2D = $From
@onready var to_sprite: AnimatedSprite2D = $To

var _finished: int = 0


func activate(caster: Player, skill: SkillData) -> void:
	# As distâncias crescem com o nível da habilidade (SkillData.effect_per_level).
	var level_scale := skill.current_effect_scale() if skill != null else 1.0
	var origin := caster.global_position
	var offset := Vector2(roundf(horizontal_distance * level_scale) * caster.facing, 0)
	if Input.is_action_pressed("move_up"):
		offset = Vector2(0, -roundf(vertical_distance * level_scale))
	elif Input.is_action_pressed("move_down"):
		offset = Vector2(0, roundf(vertical_distance * level_scale))
	var target := _find_free_spot(caster, origin, origin + offset)
	from_sprite.global_position = origin
	to_sprite.global_position = target
	caster.teleport_to(target)


func _ready() -> void:
	for s in [from_sprite, to_sprite]:
		s.top_level = true
		s.animation_finished.connect(_on_sprite_finished)
		s.play(&"warp")


func _on_sprite_finished() -> void:
	_finished += 1
	if _finished >= 2:
		queue_free()


func _find_free_spot(caster: Player, origin: Vector2, target: Vector2) -> Vector2:
	var back := (origin - target).normalized()
	var distance := origin.distance_to(target)
	var travelled := 0.0
	while travelled < distance:
		var candidate := target + back * travelled
		var up := 0.0
		while up <= max_step_up:
			var spot := candidate + Vector2(0, -up)
			if caster.is_spot_free(spot):
				return spot
			up += step
		travelled += step
	return origin
