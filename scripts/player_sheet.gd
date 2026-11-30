class_name PlayerSheet
extends RefCounted
## Layout comum a TODAS as folhas do personagem (camadas base e equipamentos), conforme
## art/LEIA-ME.txt: quadros 48×80, pés na linha 77 (offset (0, -37) no AnimatedSprite2D).
## frames_for(textura) monta (e guarda em cache) os SpriteFrames de uma folha.

const FRAME := Vector2i(48, 80)
## Offset dos AnimatedSprite2D para a origem ficar nos pés.
const OFFSET := Vector2(0, -37)
## [nome, linha, coluna inicial, nº de quadros, fps, loop]
const ANIMS := [
	["idle", 0, 0, 3, 5.0, true],
	["walk", 1, 0, 4, 8.0, true],
	["jump", 2, 0, 1, 1.0, false],  # subindo
	["fall", 2, 1, 1, 1.0, false],  # caindo
	["cast", 3, 0, 3, 10.0, false],
]

static var _cache: Dictionary = {}


static func frames_for(texture: Texture2D) -> SpriteFrames:
	if texture == null:
		return null
	var key := texture.get_instance_id()
	if not _cache.has(key):
		_cache[key] = build(texture)
	return _cache[key]


static func build(texture: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim in ANIMS:
		var anim_name: StringName = anim[0]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, anim[4])
		frames.set_animation_loop(anim_name, anim[5])
		for i in anim[3]:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(Vector2((anim[2] + i) * FRAME.x, anim[1] * FRAME.y), FRAME)
			frames.add_frame(anim_name, atlas)
	return frames
