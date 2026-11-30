class_name SkillData
extends Resource
## Definição de uma habilidade (um .tres por habilidade em res://data/skills/).
##
## Níveis: o jogador gasta SP (PlayerStats.learn_skill) para subir de 0 até `max_level`.
## Nível 0 = não aprendida (não pode usar). Os valores "_per_level" somam a cada nível
## acima do 1: power_at(), mp_cost_at(), cooldown_at(), effect_scale_at().
## Para aprender/usar: classe `job` (ou descendente) e nível do personagem >= `min_level`.
##
## Uso: o Player confere tudo isso, recarga e MP, gasta o MP, inicia a recarga e toca
## `cast_animation`. No último quadro dela, instancia `effect_scene` no mundo e chama
## `activate(caster: Player, skill: SkillData)` no nó raiz. Sem `effect_scene`, a
## habilidade aparece mas ainda não pode ser usada.
## Passivas (`passive`): não vão para a hotbar nem são usadas; valem só por estarem aprendidas
## (`passive_mastery_per_level`, somada à maestria de dano do Player; `passive_element` +
## `passive_element_damage_per_level`, bônus de dano das habilidades desse elemento).
## Elemento (`element`: fire, ice, lightning, arcane ou vazio): usado pelas passivas de elemento
## em scaled_damage().

const DIR := "res://data/skills"

## Identificador interno (sem espaços). É a chave do nível no save.
@export var id: StringName
## Nome mostrado ao jogador.
@export var display_name: String = ""
@export_multiline var description: String = ""
## Ícone 32×32 para a hotbar.
@export var icon: Texture2D
## Classe dona da habilidade (aba na janela de habilidades). Vazio = qualquer classe.
@export var job: StringName = &""
@export_range(1, 200) var min_level: int = 1
@export_range(1, 30) var max_level: int = 10
## Cena criada ao conjurar. O nó raiz precisa ter activate(caster, skill).
@export var effect_scene: PackedScene
## Animação do Player durante a conjuração; o efeito sai no último quadro.
## Vazio = instantânea (o efeito sai na hora, sem travar o jogador).
@export var cast_animation: StringName = &"cast"
## Habilidade passiva (sempre ativa depois de aprendida; não vai para a hotbar).
@export var passive: bool = false
## Passiva: maestria (fração do dano máximo que vira o mínimo) somada por nível.
@export var passive_mastery_per_level: float = 0.0
## Elemento da habilidade (&"fire", &"ice", &"lightning", &"arcane" ou vazio).
@export var element: StringName = &""
## Passiva: elemento que ganha bônus de dano e quanto por nível (0,04 = +4% por nível).
@export var passive_element: StringName = &""
@export var passive_element_damage_per_level: float = 0.0

@export_group("Nível 1")
@export var mp_cost: int = 0
## Recarga em segundos, contada a partir do uso.
@export_range(0.0, 600.0, 0.1, "suffix:s") var cooldown: float = 1.0
## Multiplicador sobre o dano mágico do conjurador (Player.magic_damage_range(), que escala com INT).
## 0 = habilidade sem dano.
@export var power: float = 1.0

@export_group("Por nível")
@export var power_per_level: float = 0.0
@export var mp_cost_per_level: float = 0.0
## Negativo = recarga menor a cada nível.
@export var cooldown_per_level: float = 0.0
## Fração somada ao efeito a cada nível (0,1 = +10%): o que cresce depende da cena
## (duração do congelamento, absorção do escudo, distância do teleporte...).
@export var effect_per_level: float = 0.0

const ELEMENT_NAMES := {&"fire": "FOGO", &"ice": "GELO", &"lightning": "RAIO", &"arcane": "ARCANO"}

static var _all: Array[SkillData] = []


## Todas as habilidades de res://data/skills/, em ordem de min_level.
static func all() -> Array[SkillData]:
	if _all.is_empty():
		for res in ResourceDir.load_all(DIR):
			if res is SkillData:
				_all.append(res)
		_all.sort_custom(func(a: SkillData, b: SkillData) -> bool:
			return a.min_level < b.min_level or (a.min_level == b.min_level and String(a.id) < String(b.id)))
	return _all


static func find(skill_id: StringName) -> SkillData:
	for skill in all():
		if skill.id == skill_id:
			return skill
	return null


func is_implemented() -> bool:
	return effect_scene != null or passive


## Passiva: maestria somada no nível `level` (0 se não aprendida).
func mastery_bonus_at(level: int) -> float:
	return passive_mastery_per_level * level if passive else 0.0


## Passiva: bônus de dano do seu elemento no nível `level`.
func element_bonus_at(level: int) -> float:
	return passive_element_damage_per_level * level if passive and passive_element != &"" else 0.0


## Bônus de dano somado das passivas aprendidas para `elem` (0,2 = +20%).
static func element_bonus(elem: StringName) -> float:
	if elem == &"":
		return 0.0
	var total := 0.0
	for skill in all():
		if skill.passive and skill.passive_element == elem:
			total += skill.element_bonus_at(skill.current_level())
	return total


## Nível atual (PlayerStats). 0 = não aprendida.
func current_level() -> int:
	return PlayerStats.skill_level(id)


func power_at(level: int) -> float:
	return power + power_per_level * (maxi(level, 1) - 1)


func mp_cost_at(level: int) -> int:
	return maxi(0, roundi(mp_cost + mp_cost_per_level * (maxi(level, 1) - 1)))


func cooldown_at(level: int) -> float:
	return maxf(0.0, cooldown + cooldown_per_level * (maxi(level, 1) - 1))


func effect_scale_at(level: int) -> float:
	return 1.0 + effect_per_level * (maxi(level, 1) - 1)


func current_mp_cost() -> int:
	return mp_cost_at(current_level())


func current_cooldown() -> float:
	return cooldown_at(current_level())


func current_effect_scale() -> float:
	return effect_scale_at(current_level())


## Faixa de dano (mín, máx) desta habilidade no nível atual: dano mágico do conjurador × power.
func scaled_damage(caster: Player) -> Vector2i:
	var base := caster.magic_damage_range()
	var mult := power_at(current_level()) * (1.0 + element_bonus(element))
	return Vector2i(maxi(1, roundi(base.x * mult)), maxi(1, roundi(base.y * mult)))


## Resumo dos números num nível (janela de habilidades), ex.: "DANO 136%  MP 5  RECARGA 1S".
func level_summary(level: int) -> String:
	var parts: PackedStringArray = []
	if passive:
		if passive_mastery_per_level > 0.0:
			parts.append("MAESTRIA +%d%%" % roundi(mastery_bonus_at(maxi(level, 1)) * 100.0))
		if passive_element_damage_per_level > 0.0:
			parts.append("DANO DE %s +%d%%" % [ELEMENT_NAMES.get(passive_element, "?"),
					roundi(element_bonus_at(maxi(level, 1)) * 100.0)])
		parts.append("PASSIVA")
		return "  ".join(parts)
	if power > 0.0:
		parts.append("DANO %d%%" % roundi(power_at(level) * 100.0))
	if effect_per_level != 0.0:
		parts.append("EFEITO %d%%" % roundi(effect_scale_at(level) * 100.0))
	parts.append("MP %d" % mp_cost_at(level))
	var cd := cooldown_at(level)
	if cd > 0.0:
		parts.append("RECARGA %sS" % String.num(cd, 1).trim_suffix(".0"))
	return "  ".join(parts)
