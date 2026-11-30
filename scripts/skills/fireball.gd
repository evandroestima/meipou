class_name Fireball
extends SkillProjectile
## Bola de Fogo: explode ao tocar o primeiro monstro ou ao fim do alcance.
## Todo o dano é da explosão (em área, ver FireExplosion).

@export var explosion_scene: PackedScene


func _on_hit_monster(_monster: Monster) -> void:
	_explode()


func _on_max_distance() -> void:
	_explode()


func _explode() -> void:
	if explosion_scene != null:
		var explosion := explosion_scene.instantiate() as FireExplosion
		explosion.damage_range = damage_range
		get_parent().add_child(explosion)
		explosion.global_position = global_position
	queue_free()
