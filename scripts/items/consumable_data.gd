class_name ConsumableData
extends ItemData
## Item de uso (aba USO): poções que recuperam HP e/ou MP.
## Player.use_item() chama use(); se der certo, gasta 1 do inventário.

@export var hp_restore: int = 0
@export var mp_restore: int = 0


func _init() -> void:
	category = Category.USE
	max_stack = 100


## Aplica o efeito. Retorna "" se usou, ou o motivo de não usar (o item não é gasto).
func use(player: Player) -> String:
	var hp_full := hp_restore <= 0 or player.hp >= player.max_hp
	var mp_full := mp_restore <= 0 or player.mp >= player.max_mp
	if hp_full and mp_full:
		if hp_restore > 0 and mp_restore > 0:
			return "HP E MP CHEIOS"
		return "HP CHEIO" if hp_restore > 0 else "MP CHEIO"
	player.heal(hp_restore, mp_restore)
	return ""


func effect_text() -> String:
	var parts := PackedStringArray()
	if hp_restore > 0:
		parts.append("+%d HP" % hp_restore)
	if mp_restore > 0:
		parts.append("+%d MP" % mp_restore)
	return "  ".join(parts)
