class_name Drop
extends CharacterBody2D
## Item caído no chão (moedas ou um item com quantidade). Pula para fora do monstro, cai,
## pousa nas plataformas e fica flutuando até ser coletado (Player, tecla `pickup`) ou expirar.
## Moedas vão para PlayerStats.coins; itens para o Inventory (o que não couber fica no chão).
## Criado só por código: Drop.spawn(...).

const GROUP := &"drops"
const GRAVITY := 600.0
const LAUNCH_SPEED := -150.0
const LIFETIME := 60.0
## Pisca nos últimos segundos antes de sumir.
const BLINK_TIME := 5.0
## Tempo depois de cair antes de poder ser pego.
const PICKUP_DELAY := 0.3

## Moedas: 7×7. K contorno, Y cor base, H brilho, D sombra.
const COIN_PIXELS := [
	"..KKK..",
	".KYYYK.",
	"KYHYYDK",
	"KYHYYDK",
	"KYYYYDK",
	".KDDDK.",
	"..KKK..",
]
const COIN_TIERS := [
	# [quantidade mínima, base, brilho, sombra]
	[0, Color(0.80, 0.50, 0.25), Color(0.95, 0.72, 0.45), Color(0.55, 0.32, 0.15)],   # bronze
	[10, Color(0.75, 0.78, 0.82), Color(0.95, 0.97, 1.00), Color(0.50, 0.52, 0.58)],  # prata
	[50, Color(0.98, 0.80, 0.20), Color(1.00, 0.95, 0.60), Color(0.75, 0.52, 0.10)],  # ouro
]
const COIN_OUTLINE := Color(0.20, 0.12, 0.08)

var kind: DropEntry.Kind = DropEntry.Kind.COINS
var amount: int = 1
## Item (Kind.ITEM); `amount` é a quantidade.
var item: ItemData = null

var _age: float = 0.0
var _collected: bool = false


## Cria o drop em `at` (posição global) com velocidade horizontal `spread`.
static func spawn(parent: Node, at: Vector2, drop_kind: DropEntry.Kind, drop_amount: int, spread: float,
		drop_item: ItemData = null) -> Drop:
	var drop := Drop.new()
	drop.kind = drop_kind
	drop.amount = drop_amount
	drop.item = drop_item
	drop.velocity = Vector2(spread, LAUNCH_SPEED)
	parent.add_child(drop)
	drop.global_position = at
	return drop


func _init() -> void:
	collision_layer = 0
	collision_mask = PhysicsLayers.STANDABLE
	var shape := RectangleShape2D.new()
	shape.size = Vector2(6, 6)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, -3)
	add_child(collision)
	add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	if _collected:
		return
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	velocity.y = minf(velocity.y + GRAVITY * delta, 300.0)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	move_and_slide()
	var time_left := LIFETIME - _age
	visible = time_left > BLINK_TIME or int(time_left * 8.0) % 2 == 0
	queue_redraw()


func can_be_picked_up() -> bool:
	return not _collected and _age >= PICKUP_DELAY


## Cabe ao menos uma unidade? (Moedas sempre cabem.)
func fits_in_inventory() -> bool:
	return kind != DropEntry.Kind.ITEM or Inventory.can_add(item, 1)


## Entrega o conteúdo. Retorna quanto foi pego (0 = nada coube). Se só parte coube, o resto
## continua no chão; se coube tudo, faz a animação de "voar para o jogador" e some.
func collect(collector: Node2D) -> int:
	if _collected:
		return 0
	var taken := amount
	match kind:
		DropEntry.Kind.COINS:
			PlayerStats.add_coins(amount)
		DropEntry.Kind.ITEM:
			var left := Inventory.add_item(item, amount)
			taken = amount - left
			if left > 0:
				amount = left
				queue_redraw()
				return taken
	_collected = true
	remove_from_group(GROUP)
	visible = true
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "global_position", collector.global_position + Vector2(0, -20), 0.15)
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	tween.chain().tween_callback(queue_free)
	return taken


func _draw() -> void:
	# Flutua 1 px para cima e para baixo depois de pousar.
	var bob := 0.0
	if is_on_floor() and not _collected:
		bob = -1.0 if fmod(_age, 1.0) < 0.5 else 0.0
	match kind:
		DropEntry.Kind.COINS:
			draw_coin(self, Vector2(-3, -7 + bob), amount)
		DropEntry.Kind.ITEM:
			if item != null and item.icon != null:
				# Ícone 32×32 desenhado em 16×16 (metade exata, nítido com filtro nearest).
				draw_texture_rect(item.icon, Rect2(-8, -16 + bob, 16, 16), false)
				if amount > 1:
					PixelFont.draw_text(self, Vector2(4, -6 + bob), str(amount), Color.WHITE, 1, COIN_OUTLINE)


## Desenha a moeda (7×7) com o canto superior esquerdo em `pos`. A cor depende da quantidade.
static func draw_coin(canvas: CanvasItem, pos: Vector2, coin_amount: int) -> void:
	var tier: Array = COIN_TIERS[0]
	for t in COIN_TIERS:
		if coin_amount >= t[0]:
			tier = t
	var palette := {"K": COIN_OUTLINE, "Y": tier[1], "H": tier[2], "D": tier[3]}
	for y in COIN_PIXELS.size():
		var row: String = COIN_PIXELS[y]
		for x in row.length():
			if palette.has(row[x]):
				canvas.draw_rect(Rect2(pos.x + x, pos.y + y, 1, 1), palette[row[x]])
