class_name MonsterSpawner
extends Marker2D
## Cria um monstro na própria posição e cria outro `respawn_time` segundos depois que ele morre.
## O monstro é adicionado ao mesmo pai do spawner. Coloque o spawner sobre o piso (y = topo da plataforma).

@export var monster_scene: PackedScene
@export var respawn_time: float = 8.0


func _ready() -> void:
	_spawn.call_deferred()


func _spawn() -> void:
	if monster_scene == null:
		push_warning("%s: monster_scene não definido" % name)
		return
	var monster := monster_scene.instantiate() as Monster
	monster.position = position
	get_parent().add_child(monster)
	monster.died.connect(_on_monster_died)


func _on_monster_died(_monster: Monster) -> void:
	await get_tree().create_timer(respawn_time).timeout
	_spawn()
