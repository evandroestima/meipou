class_name LayeredSprite
extends Node2D
## Agrupa várias AnimatedSprite2D filhas (camadas, de baixo para cima na ordem dos filhos)
## e as mantém na mesma animação e no mesmo quadro.
## Só a camada mestra (`master_layer`, padrão: a primeira) anima de verdade; as outras ficam
## congeladas (speed_scale 0) e copiam animação e quadro dela sempre que ela muda — assim
## não há como se descolarem. Camadas sem sprite_frames (equipamento vazio) são ignoradas;
## depois de trocar o sprite_frames de uma camada, chame refresh().
## Escala/modulate deste nó valem para todas as camadas (squash & stretch, piscar).

## A camada mestra mudou de quadro (inclui o quadro 0 ao começar uma animação).
signal frame_changed(anim: StringName, frame: int)
## Uma animação sem loop chegou ao fim.
signal animation_finished(anim: StringName)

## Camada que dita a animação. Precisa sempre ter sprite_frames (use uma camada base).
@export var master_layer: NodePath

## Espelha todas as camadas.
var flip_h: bool = false:
	set(value):
		flip_h = value
		for layer in _layers:
			layer.flip_h = value

var _layers: Array[AnimatedSprite2D] = []
var _master: AnimatedSprite2D
var _paused: bool = false


func _ready() -> void:
	for child in get_children():
		if child is AnimatedSprite2D:
			_layers.append(child)
	if _layers.is_empty():
		push_warning("%s: nenhuma AnimatedSprite2D filha" % name)
		return
	_master = get_node(master_layer) as AnimatedSprite2D if not master_layer.is_empty() else _layers[0]
	_master.frame_changed.connect(_on_master_frame_changed)
	_master.animation_changed.connect(_sync_followers)
	_master.animation_finished.connect(func() -> void: animation_finished.emit(_master.animation))
	for layer in _layers:
		if layer != _master:
			layer.speed_scale = 0.0
		layer.flip_h = flip_h
	_sync_followers()


## Ressincroniza as camadas (ex.: depois que o Equipment trocou o sprite_frames de uma).
func refresh() -> void:
	for layer in _layers:
		layer.flip_h = flip_h
		if layer != _master:
			layer.speed_scale = 0.0
	_sync_followers()


## Troca a animação. Se já for a atual, não faz nada: não reinicia uma sem loop que já
## terminou (fica no último quadro) nem tira da pausa. Use `restart = true` para começar
## do quadro 0. Trocar de animação sempre tira da pausa.
func play(anim: StringName, restart: bool = false) -> void:
	if _master == null:
		return
	if restart:
		_master.stop()
	elif _master.animation == anim:
		return
	_paused = false
	_master.play(anim)
	_sync_followers()


## Congela/retoma a animação no quadro atual.
func set_paused(paused: bool) -> void:
	if _master == null or paused == _paused:
		return
	_paused = paused
	if paused:
		_master.pause()
	else:
		_master.play()


func get_frame_count(anim: StringName) -> int:
	if _master == null or not _master.sprite_frames.has_animation(anim):
		return 0
	return _master.sprite_frames.get_frame_count(anim)


func get_animation() -> StringName:
	return _master.animation if _master != null else &""


func _on_master_frame_changed() -> void:
	_sync_followers()
	frame_changed.emit(_master.animation, _master.frame)


func _sync_followers() -> void:
	for layer in _layers:
		if layer == _master or layer.sprite_frames == null 				or not layer.sprite_frames.has_animation(_master.animation):
			continue
		if layer.animation != _master.animation:
			layer.animation = _master.animation
		layer.frame = _master.frame
