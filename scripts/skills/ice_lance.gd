class_name IceLance
extends SkillProjectile
## Lança de Gelo: dano no monstro e o congela por `freeze_time` segundos (parado, sem dano de
## contato, com o gelo de `frozen_frames` em volta). Com `max_hits` > 1 (Estilhaço Glacial)
## atravessa e congela vários.

@export var freeze_time: float = 3.0
## Animação "frozen" mostrada no monstro enquanto congelado.
@export var frozen_frames: SpriteFrames

## Escala do congelamento pelo nível da habilidade (SkillData.effect_per_level).
var _level_scale: float = 1.0


func activate(caster: Player, skill: SkillData) -> void:
	super.activate(caster, skill)
	_level_scale = skill.current_effect_scale()


func _on_hit_monster(monster: Monster) -> void:
	if is_instance_valid(monster) and monster.state != Monster.State.DEAD:
		monster.take_damage(roll_damage(), global_position.x - direction * 10.0)
		if monster.state != Monster.State.DEAD:
			monster.freeze(freeze_time * _level_scale, frozen_frames)
	if is_spent():
		queue_free()
