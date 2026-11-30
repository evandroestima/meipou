extends Node2D
## Mapa de teste. Define os limites da câmera e as paredes invisíveis pelo tamanho do mapa.
## Aberta direto pelo editor (sem a tela inicial), carrega o último personagem jogado.

@export var map_size: Vector2i = Vector2i(1600, 480)

@onready var player: Player = $Player


func _enter_tree() -> void:
	# Antes do _ready dos filhos: o Player e o Equipment leem o personagem carregado.
	SaveGame.ensure_character()


func _ready() -> void:
	$HUD/Hud.bind(player)
	$HUD/StatsWindow.bind(player)
	$HUD/Hotbar.bind(player)
	$HUD/EquipmentWindow.bind(player)
	$HUD/InventoryWindow.bind(player)
	$HUD/QuickSlots.bind(player)
	$HUD/ShopWindow.bind(player)
	$HUD/SkillWindow.bind(player)
	$HUD/JobWindow.bind(player)
	$HUD/DevWindow.bind(player)
	var cam: Camera2D = player.camera
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = map_size.x
	# Desce além do mapa a altura do painel do rodapé, para o chão ficar acima dele.
	cam.limit_bottom = map_size.y + Hud.BOTTOM_PANEL_HEIGHT
	cam.reset_smoothing()
	_add_wall(Vector2(0, 0), Vector2.RIGHT)
	_add_wall(Vector2(map_size.x, 0), Vector2.LEFT)


func _add_wall(pos: Vector2, normal: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	var shape := CollisionShape2D.new()
	var boundary := WorldBoundaryShape2D.new()
	boundary.normal = normal
	shape.shape = boundary
	body.add_child(shape)
	add_child(body)
