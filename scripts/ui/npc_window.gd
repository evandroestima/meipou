class_name NpcWindow
extends GameWindow
## Base das janelas abertas por um NPC (loja, avanço de classe):
## - enquanto aberta o jogador fica parado (Player.controls_locked), como no MapleStory;
## - Esc fecha; fecha sozinha se o jogador se afastar do NPC (ex.: knockback).
## Chame bind(player) uma vez; o NPC abre com open_for(npc) (as subclasses têm o seu open()).

const CLOSE_DISTANCE := 120.0

var _player: Player
var _npc: Node2D


func _ready() -> void:
	super._ready()
	visibility_changed.connect(_on_visibility_changed)


func bind(player: Player) -> void:
	_player = player


func open_for(npc: Node2D) -> void:
	_npc = npc
	_hover = -1
	visible = true
	queue_redraw()


func close() -> void:
	visible = false


func _on_visibility_changed() -> void:
	if _player != null:
		_player.controls_locked = visible
		if visible:
			_player.velocity.x = 0.0


func _process(delta: float) -> void:
	super._process(delta)
	if visible and (_npc == null or not is_instance_valid(_npc) or _player == null
			or _player.global_position.distance_to(_npc.global_position) > CLOSE_DISTANCE):
		close()
