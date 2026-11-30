class_name Combat
extends RefCounted
## Fórmulas de combate (tudo num lugar para balancear):
## - CRÍTICO (LUK): chance = CRIT_BASE + LUK total × CRIT_PER_LUK (até CRIT_MAX); dano × CRIT_MULTIPLIER.
## - ERRO / "MISS" (nível do monstro e DEX): bater num monstro de nível acima do seu erra com
##   chance (nível do monstro − seu nível) × MISS_PER_LEVEL − DEX total × MISS_DEX_REDUCTION
##   (entre 0 e MISS_MAX).
## - ESQUIVA (DEX): chance de não levar o dano de um monstro = DEX total × DODGE_PER_DEX − nível
##   acima do seu × DODGE_LEVEL_PENALTY (entre 0 e DODGE_MAX).
## - DEFESA do monstro: dano − defesa × MONSTER_DEFENSE_FACTOR (mínimo 1).
## Todo dano do jogador em monstros passa por Monster.take_damage (que chama resolve_hit) e todo
## dano de monstro no jogador por Player.take_damage (que chama roll_dodge).

const CRIT_BASE := 0.05
const CRIT_PER_LUK := 0.005
const CRIT_MAX := 0.5
const CRIT_MULTIPLIER := 1.5
const MISS_PER_LEVEL := 0.04
const MISS_DEX_REDUCTION := 0.002
const MISS_MAX := 0.6
const DODGE_PER_DEX := 0.004
const DODGE_LEVEL_PENALTY := 0.02
const DODGE_MAX := 0.3
const MONSTER_DEFENSE_FACTOR := 0.5

## Para testes: >= 0 substitui o sorteio (randf) de crítico/erro/esquiva.
static var forced_roll: float = -1.0


static func _roll() -> float:
	return forced_roll if forced_roll >= 0.0 else randf()


static func crit_chance(player: Player) -> float:
	if player == null:
		return 0.0
	return clampf(CRIT_BASE + player.total_stat(PlayerStats.Stat.LUK) * CRIT_PER_LUK, 0.0, CRIT_MAX)


static func miss_chance(player: Player, monster_level: int) -> float:
	var above := monster_level - PlayerStats.level
	if above <= 0:
		return 0.0
	var dex := player.total_stat(PlayerStats.Stat.DEX) if player != null else 0
	return clampf(above * MISS_PER_LEVEL - dex * MISS_DEX_REDUCTION, 0.0, MISS_MAX)


static func dodge_chance(player: Player, monster_level: int) -> float:
	if player == null:
		return 0.0
	var above := maxi(monster_level - PlayerStats.level, 0)
	return clampf(player.total_stat(PlayerStats.Stat.DEX) * DODGE_PER_DEX - above * DODGE_LEVEL_PENALTY, 0.0, DODGE_MAX)


## Golpe do jogador (dano já sorteado na faixa) num monstro: {"amount", "crit", "miss"}.
static func resolve_hit(player: Player, amount: int, monster_level: int, monster_defense: int) -> Dictionary:
	if _roll() < miss_chance(player, monster_level):
		return {"amount": 0, "crit": false, "miss": true}
	var crit := _roll() < crit_chance(player)
	var damage := float(amount) * (CRIT_MULTIPLIER if crit else 1.0)
	damage -= monster_defense * MONSTER_DEFENSE_FACTOR
	return {"amount": maxi(1, roundi(damage)), "crit": crit, "miss": false}


## O jogador esquiva do golpe de um monstro deste nível?
static func roll_dodge(player: Player, monster_level: int) -> bool:
	return _roll() < dodge_chance(player, monster_level)


## Cor do nome/nível do monstro pela diferença para o jogador (como aviso de perigo).
static func level_color(monster_level: int) -> Color:
	var above := monster_level - PlayerStats.level
	if above >= 6:
		return Color(1.0, 0.35, 0.35)
	if above >= 3:
		return Color(1.0, 0.65, 0.3)
	if above <= -6:
		return Color(0.6, 0.6, 0.65)
	return Color(1, 1, 1)
