class_name StatBuff
extends Node2D
## Habilidade de buff (Foco Arcano, Furia Ignea, Armadura de Gelo): soma `base_bonus` × escala do
## nível (SkillData.effect_per_level) em `stat` por `duration` s (Player.add_buff), mais os valores
## fixos de `extra_stats` ({propriedade: n}, podem ser negativos). Usar de novo renova.
## Visual: anéis da cor `ring_color` subindo em volta do conjurador.

@export var buff_id: StringName = &"foco_arcano"
@export var buff_label: String = "FOCO ARCANO"
## "magic_attack", "weapon_attack" ou "defense".
@export var stat: StringName = &"magic_attack"
@export var base_bonus: int = 10
@export var extra_stats: Dictionary = {}
@export var duration: float = 60.0
@export var ring_color: Color = Color(0.75, 0.55, 1.0)

const STAT_NAMES := {&"magic_attack": "MAGIA", &"weapon_attack": "ATAQUE", &"defense": "DEFESA"}
const LIFETIME := 0.9

var _caster: Player
var _time: float = 0.0


func activate(caster: Player, skill: SkillData) -> void:
	_caster = caster
	global_position = caster.global_position
	var amount := roundi(base_bonus * skill.current_effect_scale())
	caster.add_buff(buff_id, buff_label, stat, amount, duration, extra_stats)
	var parts: PackedStringArray = [_describe(stat, amount)]
	for key: StringName in extra_stats:
		parts.append(_describe(key, int(extra_stats[key])))
	DamageNumber.spawn_text(get_tree(), caster.global_position + Vector2(0, -96), "  ".join(parts), ring_color, 1, 1.5)


static func _describe(key: StringName, amount: int) -> String:
	return "%s %s%d" % [STAT_NAMES.get(key, String(key).to_upper()), "+" if amount >= 0 else "", amount]


func _ready() -> void:
	z_index = 5


func _process(delta: float) -> void:
	_time += delta
	if _caster != null and is_instance_valid(_caster):
		global_position = _caster.global_position
	if _time >= LIFETIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for i in 3:
		var t := clampf((_time - i * 0.15) / (LIFETIME - 0.3), 0.0, 1.0)
		if t <= 0.0 or t >= 1.0:
			continue
		var y := -4.0 - t * 60.0
		var color := Color(ring_color, 1.0 - t)
		draw_arc(Vector2(0, y), 18.0 - t * 4.0, 0.0, TAU, 20, color, 1.0)
		draw_rect(Rect2(Vector2(cos(t * 9.0 + i) * 14.0, y - 1), Vector2(2, 2)), color)
