extends SceneTree
## Gera os SpriteFrames (.tres) a partir das spritesheets em res://art.
## Rode de novo sempre que a arte mudar (tamanho de quadro, nº de quadros, linhas):
##   godot --headless --path . --script res://tools/build_sprite_frames.gd
##
## Cada animação: [nome, linha, nº de quadros, fps, loop].

## Camadas base do personagem (o layout das folhas fica em PlayerSheet). Os equipamentos
## não precisam de .tres: o nó Equipment monta os SpriteFrames da spritesheet ao equipar.
const PLAYER_BASE_LAYERS := ["corpo", "mao", "rosto", "cabelo"]

const SLIME_FRAME := Vector2i(40, 36)
const SLIME_ANIMS := [
	["idle", 0, 3, 5.0, true],
	["move", 1, 4, 8.0, true],
	["hit", 2, 1, 1.0, false],
]

const PROJECTILE_FRAME := Vector2i(24, 24)
const PROJECTILE_ANIMS := [["fly", 0, 4, 12.0, true]]

const IMPACT_FRAME := Vector2i(32, 32)
const IMPACT_ANIMS := [["impact", 0, 4, 16.0, false]]

const FIREBALL_FRAME := Vector2i(28, 24)
const FIREBALL_ANIMS := [["fly", 0, 4, 12.0, true]]

const FIRE_EXPLOSION_FRAME := Vector2i(48, 48)
const FIRE_EXPLOSION_ANIMS := [["explode", 0, 5, 14.0, false]]

## Outras habilidades: [arquivo, tamanho do quadro, animações].
const SKILL_SHEETS := [
	["gelo_projetil", Vector2i(28, 16), [["fly", 0, 4, 12.0, true]]],
	["gelo_congelado", Vector2i(40, 36), [["frozen", 0, 3, 6.0, true]]],  # 4º quadro vazio
	["raio", Vector2i(40, 96), [["strike", 0, 4, 12.0, false]]],
	["teleporte", Vector2i(48, 80), [["warp", 0, 5, 14.0, false]]],
	["escudo", Vector2i(64, 88), [["shield", 0, 4, 8.0, true]]],
]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://art/player/frames")
	for layer in PLAYER_BASE_LAYERS:
		var texture := load("res://art/player/base/%s.png" % layer) as Texture2D
		_save(PlayerSheet.build(texture), "res://art/player/frames/%s.tres" % layer)
	var slime := _build("res://art/slime/slime.png", SLIME_FRAME, SLIME_ANIMS, {})
	_save(slime, "res://art/slime/slime_frames.tres")
	_save(_build("res://art/magia/projetil.png", PROJECTILE_FRAME, PROJECTILE_ANIMS, {}), "res://art/magia/projetil_frames.tres")
	_save(_build("res://art/magia/impacto.png", IMPACT_FRAME, IMPACT_ANIMS, {}), "res://art/magia/impacto_frames.tres")
	_save(_build("res://art/habilidades/fogo_projetil.png", FIREBALL_FRAME, FIREBALL_ANIMS, {}), "res://art/habilidades/fogo_projetil_frames.tres")
	_save(_build("res://art/habilidades/fogo_explosao.png", FIRE_EXPLOSION_FRAME, FIRE_EXPLOSION_ANIMS, {}), "res://art/habilidades/fogo_explosao_frames.tres")
	for sheet in SKILL_SHEETS:
		_save(_build("res://art/habilidades/%s.png" % sheet[0], sheet[1], sheet[2], {}), "res://art/habilidades/%s_frames.tres" % sheet[0])
	quit()


func _build(texture_path: String, frame_size: Vector2i, anims: Array, start_cols: Dictionary) -> SpriteFrames:
	var texture := load(texture_path) as Texture2D
	assert(texture != null, "Não carregou %s (rode --import antes)" % texture_path)
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim in anims:
		var anim_name: StringName = anim[0]
		var row: int = anim[1]
		var count: int = anim[2]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, anim[3])
		frames.set_animation_loop(anim_name, anim[4])
		var start_col: int = start_cols.get(String(anim_name), 0)
		for i in count:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(Vector2((start_col + i) * frame_size.x, row * frame_size.y), frame_size)
			frames.add_frame(anim_name, atlas)
	return frames


func _save(frames: SpriteFrames, path: String) -> void:
	var err := ResourceSaver.save(frames, path)
	print("%s -> %s" % [path, "ok" if err == OK else error_string(err)])
