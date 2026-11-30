class_name SkillSet
extends Node
## Habilidades postas nos slots da hotbar (teclas skill_1..skill_6) e suas recargas.
## Só guarda dados e tempos; quem decide se pode usar e conjura é o Player.
## A disposição da barra fica em PlayerStats.skill_bar (vai para o save); num jogo novo,
## vem de `slots` (Inspector). Mude com set_slot() (arrastar da janela de habilidades).

signal cooldown_started(slot: int)
signal slots_changed

const SLOT_COUNT := 6

## Habilidades padrão de cada slot, na ordem das teclas 1–6 (jogo novo). Vazios são permitidos.
@export var slots: Array[SkillData] = []

var _cooldown_left: PackedFloat32Array
## Duração total da recarga em andamento (depende do nível da habilidade quando foi usada).
var _cooldown_total: PackedFloat32Array


func _ready() -> void:
	_cooldown_left.resize(SLOT_COUNT)
	_cooldown_total.resize(SLOT_COUNT)
	slots.resize(SLOT_COUNT)
	if PlayerStats.skill_bar.is_empty():
		_store_bar()
	else:
		for i in SLOT_COUNT:
			var skill_id: StringName = PlayerStats.skill_bar[i] if i < PlayerStats.skill_bar.size() else &""
			slots[i] = SkillData.find(skill_id) if skill_id != &"" else null


func _physics_process(delta: float) -> void:
	for i in SLOT_COUNT:
		if _cooldown_left[i] > 0.0:
			_cooldown_left[i] = maxf(_cooldown_left[i] - delta, 0.0)


func get_skill(slot: int) -> SkillData:
	return slots[slot] if slot >= 0 and slot < slots.size() else null


## Slot onde `skill` está, ou -1.
func slot_of(skill: SkillData) -> int:
	for i in SLOT_COUNT:
		if slots[i] != null and skill != null and slots[i].id == skill.id:
			return i
	return -1


## Põe `skill` no slot (null limpa). Se ela já estava em outro slot, os dois trocam de lugar
## (com as recargas).
func set_slot(slot: int, skill: SkillData) -> void:
	if slot < 0 or slot >= SLOT_COUNT:
		return
	var from := slot_of(skill)
	if from == slot:
		return
	if from >= 0:
		slots[from] = slots[slot]
		var left := _cooldown_left[from]
		var total := _cooldown_total[from]
		_cooldown_left[from] = _cooldown_left[slot]
		_cooldown_total[from] = _cooldown_total[slot]
		_cooldown_left[slot] = left
		_cooldown_total[slot] = total
	else:
		_cooldown_left[slot] = 0.0
	slots[slot] = skill
	_store_bar()
	slots_changed.emit()


func cooldown_left(slot: int) -> float:
	return _cooldown_left[slot] if slot >= 0 and slot < SLOT_COUNT else 0.0


## Fração da recarga que falta (1 = acabou de usar, 0 = pronta).
func cooldown_ratio(slot: int) -> float:
	if slot < 0 or slot >= SLOT_COUNT or _cooldown_total[slot] <= 0.0:
		return 0.0
	return clampf(_cooldown_left[slot] / _cooldown_total[slot], 0.0, 1.0)


func start_cooldown(slot: int) -> void:
	var skill := get_skill(slot)
	if skill == null:
		return
	_cooldown_total[slot] = skill.current_cooldown()
	_cooldown_left[slot] = _cooldown_total[slot]
	cooldown_started.emit(slot)


func _store_bar() -> void:
	var ids: Array[StringName] = []
	for skill in slots:
		ids.append(skill.id if skill != null else &"")
	PlayerStats.set_skill_bar(ids)
