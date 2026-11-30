class_name Blizzard
extends StarRain
## Nevasca (Criomante): como a Chuva de Estrelas (área à frente, até `max_targets` monstros,
## `hits` acertos), mas com flocos de neve e, no último acerto, congela os monstros da área por
## `freeze_time` s (Monster.freeze; não afeta quem não congela, como chefes).

@export var freeze_time: float = 2.5
@export var frozen_frames: SpriteFrames

const SNOW := Color(0.92, 0.97, 1.0)
const ICE := Color(0.55, 0.8, 1.0)


func _strike() -> void:
	super._strike()
	if _hits_done < hits:
		return
	for monster in targets():
		monster.freeze(freeze_time, frozen_frames)


func _draw() -> void:
	draw_rect(Rect2(-half_width, -3, half_width * 2.0, 3), Color(ICE, 0.45))
	for flake: Array in _stars:
		var t: float = _time - flake[1]
		if t < 0.0:
			continue
		var y: float = -170.0 + t * flake[2] * 0.8
		if y > 0.0:
			continue
		var x: float = flake[0] * half_width - (y + 170.0) * 0.35 + sin(t * 9.0 + flake[0] * 5.0) * 4.0
		var pos := Vector2(roundf(x), roundf(y))
		draw_line(pos, pos + Vector2(12, -30), Color(ICE, 0.45), 1.0)
		draw_rect(Rect2(pos - Vector2(0, 2), Vector2(1, 5)), SNOW)
		draw_rect(Rect2(pos - Vector2(2, 0), Vector2(5, 1)), SNOW)
