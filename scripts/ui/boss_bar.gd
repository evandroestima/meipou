extends Control
## Barra de HP do chefe no topo da tela: aparece quando um BossMonster vivo (grupo "bosses")
## está perseguindo o jogador ou a menos de SHOW_DISTANCE px dele. Mostra nível, nome
## (cor pelo perigo, ver Combat.level_color), HP e "FURIOSO" quando enfurecido.
## Chame bind(player) uma vez.

const SHOW_DISTANCE := 360.0
const BAR_SIZE := Vector2(200, 6)
const TOP := 10.0

const BG := Color(0.09, 0.06, 0.12, 0.9)
const BORDER := Color(0.55, 0.45, 0.75)
const FILL := Color(0.85, 0.22, 0.25)
const FILL_ENRAGED := Color(1.0, 0.45, 0.15)
const TEXT := Color(1, 1, 1)
const OUTLINE := Color(0.05, 0.03, 0.07)

var _player: Player
var _boss: BossMonster


func bind(player: Player) -> void:
	_player = player


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	var boss := _find_boss()
	if boss != _boss or boss != null:
		_boss = boss
		queue_redraw()


## O chefe vivo mais perto que esteja perseguindo ou perto do jogador.
func _find_boss() -> BossMonster:
	if _player == null:
		return null
	var best: BossMonster = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group(BossMonster.BOSS_GROUP):
		var boss := node as BossMonster
		if boss == null or boss.state == Monster.State.DEAD:
			continue
		var distance := boss.global_position.distance_to(_player.global_position)
		if (distance <= SHOW_DISTANCE or boss.is_chasing()) and distance < best_distance:
			best = boss
			best_distance = distance
	return best


func _draw() -> void:
	if _boss == null or not is_instance_valid(_boss):
		return
	var screen := get_viewport_rect().size
	var label := "LV%d %s" % [_boss.level, _boss.display_name]
	var w := PixelFont.text_width(label, 1)
	PixelFont.draw_text(self, Vector2(roundf((screen.x - w) / 2.0), TOP), label, Combat.level_color(_boss.level), 1, OUTLINE)
	var bar := Rect2(roundf((screen.x - BAR_SIZE.x) / 2.0), TOP + 9, BAR_SIZE.x, BAR_SIZE.y)
	draw_rect(bar.grow(2), BG)
	draw_rect(bar.grow(2), BORDER, false, 1.0)
	var ratio := clampf(float(_boss.hp) / float(_boss.max_hp), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * ratio), bar.size.y)), FILL_ENRAGED if _boss.is_enraged else FILL)
	var hp_text := "%d/%d" % [_boss.hp, _boss.max_hp]
	if _boss.is_enraged:
		hp_text += "  FURIOSO"
	var hw := PixelFont.text_width(hp_text, 1)
	PixelFont.draw_text(self, Vector2(roundf((screen.x - hw) / 2.0), bar.end.y + 5), hp_text, TEXT, 1, OUTLINE)
