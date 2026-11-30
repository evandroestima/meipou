extends Node2D
## Raiz de cada mapa (fase). Define os limites da câmera e as paredes invisíveis pelo tamanho
## do mapa, liga o HUD ao Player e mostra o nome do mapa ao entrar.
## Aberta direto pelo editor (sem a tela inicial), carrega o último personagem jogado.

@export var map_size: Vector2i = Vector2i(1600, 480)
## Nome mostrado ao entrar e no canto do HUD (ex.: "VILA AURORA").
@export var map_name: String = ""
## Ao morrer aqui, renasce nesta cena (cidade), no portal `return_portal` ("" = ponto inicial).
## Vazio = renasce no ponto inicial deste mapa.
@export_file("*.tscn") var return_scene: String = ""
@export var return_portal: String = ""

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
	$HUD/BossBar.bind(player)
	$HUD/DialogWindow.bind(player)
	$HUD/QuestWindow.bind(player)
	$HUD/Hud.show_map_name(map_name)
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
