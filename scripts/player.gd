class_name Player
extends CharacterBody2D

signal hp_changed(hp: int, max_hp: int)
signal mp_changed(mp: int, max_mp: int)
signal died

enum State { NORMAL, CLIMBING }

@export_group("Movimento")
## Velocidade horizontal máxima, em pixels por segundo.
@export var move_speed: float = 110.0
## Aceleração ao andar no chão.
@export var ground_accel: float = 900.0
## Desaceleração ao soltar as teclas no chão.
@export var ground_friction: float = 1200.0
## Controle no ar (menor que no chão).
@export var air_accel: float = 500.0
## Velocidade inicial do pulo (negativa = para cima).
@export var jump_velocity: float = -300.0
## Gravidade aplicada ao jogador.
@export var gravity: float = 900.0
## Velocidade máxima de queda.
@export var max_fall_speed: float = 400.0
## Abaixo desta velocidade horizontal (no chão) usa a animação idle em vez de walk.
@export var walk_anim_min_speed: float = 10.0

@export_group("Cordas e escadas")
## Velocidade ao subir/descer.
@export var climb_speed: float = 70.0
## Distância horizontal máxima entre o centro do jogador e a corda para agarrar.
@export var grab_range: float = 6.0
## Fração do pulo normal ao pular de uma corda para o lado.
@export var climb_jump_factor: float = 0.6
## Tempo sem poder agarrar de novo depois de pular da corda.
@export var regrab_cooldown: float = 0.25

@export_group("Combate")
## HP máximo no nível 1.
@export var base_max_hp: int = 50
## HP máximo ganho a cada nível.
@export var hp_per_level: int = 8
## Duração do golpe; só dá para atacar de novo depois que ele termina.
@export var attack_duration: float = 0.4
## Área do golpe, relativa aos pés, com o jogador virado para a direita.
@export var attack_size: Vector2 = Vector2(36, 48)
@export var attack_offset: Vector2 = Vector2(22, -24)
## Quantos monstros um golpe acerta (os mais próximos primeiro).
@export var attack_max_targets: int = 1
@export var knockback: Vector2 = Vector2(110, -160)
## Tempo sem controle depois de levar dano.
@export var hurt_stun: float = 0.35
## Tempo de invencibilidade (piscando) depois de levar dano.
@export var invincible_time: float = 1.2

@export_group("MP")
## MP máximo = base + (nível - 1) × por nível + INT × por INT.
## No nível 1 com INT 4: 26 + 0 + 4 = 30.
@export var base_max_mp: int = 26
@export var mp_per_level: int = 6
@export var mp_per_int: float = 1.0
## MP recuperado por segundo (acumula frações).
@export var mp_regen_per_second: float = 1.0

@export_group("Dano")
## Dano máximo = base + atributo × fator; dano mínimo = máximo × damage_mastery.
## Com os atributos iniciais (4): ataque básico 8–13, magia 10–16.
## Base do ataque básico (corpo a corpo), escalado por STR.
@export var melee_base_damage: int = 9
@export var melee_damage_per_str: float = 1.0
## Base da magia, escalada por INT.
@export var magic_base_damage: int = 12
@export var magic_damage_per_int: float = 1.0
## Fração do dano máximo que vira o dano mínimo (0 a 1).
@export_range(0.0, 1.0, 0.05) var damage_mastery: float = 0.6
## Dano recebido = dano - defesa × defense_factor (mínimo 1). Defesa vem dos equipamentos.
@export_range(0.0, 2.0, 0.05) var defense_factor: float = 0.5

@export_group("Magia")
## Cena do projétil disparado pela magia (tecla `cast`).
@export var projectile_scene: PackedScene
## Tempo mínimo entre o início de duas magias (s). A animação "cast" dura 0,3 s.
@export_range(0.0, 5.0, 0.05, "suffix:s") var cast_cooldown: float = 0.6
## De onde o projétil sai, relativo aos pés, com o jogador virado para a direita.
## A altura define o que ele acerta: monstros baixos precisam de um valor perto do chão.
@export var projectile_spawn_offset: Vector2 = Vector2(20, -20)

@export_group("Morte")
## Fração da EXP necessária para o próximo nível perdida ao morrer (sem cair de nível; 0 desliga).
@export_range(0.0, 1.0, 0.01) var death_exp_penalty: float = 0.1
## HP e MP ao renascer, como fração do máximo.
@export_range(0.05, 1.0, 0.05) var respawn_hp_ratio: float = 0.5
@export_range(0.0, 1.0, 0.05) var respawn_mp_ratio: float = 0.5

@export_group("Coleta")
## Distância máxima (horizontal, vertical a partir dos pés) para pegar um drop.
@export var pickup_range: Vector2 = Vector2(16, 24)
## Segurando a tecla, pega um drop a cada intervalo.
@export var pickup_interval: float = 0.12

@export_group("Game feel")
## Tempo depois de sair de uma borda em que ainda dá para pular.
@export_range(0.0, 0.5, 0.01, "suffix:s") var coyote_time: float = 0.1

@export_subgroup("Squash & stretch")
## Escala do sprite no início do pulo (estica: mais fino e mais alto).
@export var jump_stretch: Vector2 = Vector2(0.75, 1.3)
## Tempo para chegar ao esticado do pulo.
@export_range(0.0, 0.5, 0.01, "suffix:s") var jump_stretch_time: float = 0.06
## Escala do sprite na aterrissagem mais forte (achata: mais largo e mais baixo).
## Quedas mais lentas achatam proporcionalmente menos.
@export var land_squash: Vector2 = Vector2(1.35, 0.7)
## Tempo para chegar ao achatado da aterrissagem.
@export_range(0.0, 0.5, 0.01, "suffix:s") var land_squash_time: float = 0.05
## Tempo para voltar à escala normal (com leve "quique" no final).
@export_range(0.0, 1.0, 0.01, "suffix:s") var squash_recover_time: float = 0.18
## Velocidade de queda mínima para contar como aterrissagem (efeito + poeira).
@export var land_min_fall_speed: float = 100.0

@export_subgroup("Poeira")
@export var dust_enabled: bool = true
## Número de partículas por aterrissagem forte (quedas leves soltam menos).
@export_range(1, 64) var dust_amount: int = 10
@export_range(0.05, 2.0, 0.01, "suffix:s") var dust_lifetime: float = 0.45
## Velocidade inicial mínima e máxima das partículas (px/s).
@export var dust_speed: Vector2 = Vector2(20, 55)
## Tamanho mínimo e máximo de cada partícula (px).
@export var dust_size: Vector2 = Vector2(1, 2)
## Abertura do leque, em graus (180 = meia-lua para cima e para os lados).
@export_range(0.0, 180.0, 1.0) var dust_spread: float = 75.0
@export var dust_color: Color = Color(0.92, 0.88, 0.78, 0.9)

## Camadas animadas (capa, corpo, calca, topo, arma, mao, rosto, cabelo, chapeu; ver
## art/LEIA-ME.txt). A arte olha para a esquerda.
@onready var visual: LayeredSprite = $Visual
## Itens equipados (chapeu, capa, calca, topo, arma).
@onready var equipment: Equipment = $Equipment
## Habilidades da hotbar (teclas 1–6) e suas recargas.
@onready var skills: SkillSet = $Skills
@onready var camera: Camera2D = $Camera2D
@onready var _body_height: float = ($CollisionShape2D.shape as RectangleShape2D).size.y

var state: State = State.NORMAL
var hp: int
## Nível + equipamentos + classe (ver _calc_max_hp).
var max_hp: int
var mp: int
## Nível + INT + equipamentos + classe (ver _calc_max_mp).
var max_mp: int
## 1 = direita, -1 = esquerda.
var facing: int = 1
## Ponto de renascimento (posição inicial).
var spawn_position: Vector2

var _attack_left: float = 0.0
var _hurt_left: float = 0.0
var _invincible_left: float = 0.0
var _pickup_left: float = 0.0
var _coyote_left: float = 0.0
var _squash_tween: Tween

## Corpo (Platform ou TileMapLayer one-way) que o jogador está atravessando para baixo.
var _dropping_through: Node = null
## Y global da base da plataforma atravessada (a colisão volta quando os pés passam dela).
var _drop_bottom_y: float = 0.0
## Corda/escada em que o jogador está agarrado.
var _climbable: Climbable = null
var _grab_cooldown_left: float = 0.0
## Tocando a animação "cast"; o projétil sai no último quadro.
var _casting: bool = false
var _cast_fired: bool = false
var _cast_cooldown_left: float = 0.0
## Habilidade sendo conjurada (null = magia básica do H).
var _cast_skill: SkillData = null
var _cast_anim: StringName = &"cast"
var _mp_regen_acc: float = 0.0
## Escudo mágico ativo (habilidade Escudo), ou null.
var _shield: MagicShield = null


func _ready() -> void:
	add_to_group(&"player")
	max_hp = _calc_max_hp()
	hp = max_hp
	max_mp = _calc_max_mp()
	mp = max_mp
	spawn_position = global_position
	_apply_saved_state()
	_apply_travel.call_deferred()
	Quests.objective_progress.connect(func(_q: QuestData, text: String) -> void:
		DamageNumber.spawn_text(get_tree(), global_position + Vector2(0, -98), text, QUEST_TEXT, 1, 1.6))
	Quests.quest_completed.connect(func(quest: QuestData) -> void:
		DamageNumber.spawn_text(get_tree(), global_position + Vector2(0, -104), "MISSAO CONCLUIDA", QUEST_TEXT, 2, 2.2)
		DamageNumber.spawn_text(get_tree(), global_position + Vector2(0, -88), quest.title.to_upper(), QUEST_TEXT, 1, 2.2))
	PlayerStats.leveled_up.connect(_on_leveled_up)
	PlayerStats.stats_changed.connect(_update_max_hp_mp)
	PlayerStats.job_changed.connect(_on_job_changed)
	equipment.equipment_changed.connect(func(_s: int, _i: EquipmentData) -> void: _update_max_hp_mp())
	visual.frame_changed.connect(_on_visual_frame_changed)
	visual.animation_finished.connect(_on_visual_animation_finished)


## HP, MP e posição do save (SaveGame.pending_player), usados uma vez ao nascer.
## A posição só vale se o save for desta mesma cena e o lugar estiver livre.
func _apply_saved_state() -> void:
	var saved := SaveGame.pending_player
	if saved.is_empty():
		return
	SaveGame.pending_player = {}
	if saved.has("hp"):
		hp = clampi(int(saved.hp), 1, max_hp)
	if saved.has("mp"):
		mp = clampi(int(saved.mp), 0, max_mp)
	var scene := get_tree().current_scene
	if scene != null and saved.get("scene", "") == scene.scene_file_path and saved.has("x"):
		# Adiado: no _ready a física da cena ainda não está pronta para is_spot_free().
		_restore_position.call_deferred(Vector2(float(saved.x), float(saved.y)))


const QUEST_TEXT := Color(1.0, 0.85, 0.3)


## Chegada por viagem (SaveGame.travel_to): nasce no portal pedido e mostra os avisos.
## Adiado: os portais da cena podem ficar prontos depois do Player.
func _apply_travel() -> void:
	var portal_name := SaveGame.pending_portal
	SaveGame.pending_portal = ""
	if portal_name != "":
		for node in get_tree().get_nodes_in_group(&"portals"):
			if node.name == portal_name:
				global_position = (node as Node2D).global_position
				velocity = Vector2.ZERO
				camera.reset_smoothing()
				break
	var notices := SaveGame.pending_notices
	SaveGame.pending_notices = []
	for i in notices.size():
		DamageNumber.spawn_text(get_tree(), global_position + Vector2(0, -100 + i * 16), notices[i][0], notices[i][1],
				2 if i == 0 else 1, 2.5)


func _restore_position(target: Vector2) -> void:
	if is_spot_free(target):
		global_position = target
		camera.reset_smoothing()


## Bônus temporários (buffs): id -> {"stats": {propriedade: n}, "left": s, "name": texto}.
## Usados pelos buffs de habilidade (StatBuff: Foco Arcano, Furia Ignea, Armadura de Gelo).
## Não são salvos.
var _buffs: Dictionary = {}

signal buffs_changed


## Liga (ou renova) um buff: soma `amount` em `stat` ("magic_attack", "weapon_attack", "defense")
## por `duration` s. `extra` = outros atributos do mesmo buff, {propriedade: n} (n pode ser
## negativo, ex.: Furia Ignea tira defesa).
func add_buff(buff_id: StringName, label: String, stat: StringName, amount: int, duration: float,
		extra: Dictionary = {}) -> void:
	var stats := extra.duplicate()
	stats[stat] = int(stats.get(stat, 0)) + amount
	_buffs[buff_id] = {"stats": stats, "left": duration, "total": duration, "name": label}
	buffs_changed.emit()


func buff_total(stat: StringName) -> int:
	var total := 0
	for buff: Dictionary in _buffs.values():
		total += int(buff.stats.get(stat, 0))
	return total


## [[nome, segundos restantes], ...] para o HUD.
func active_buffs() -> Array:
	return _buffs.values().map(func(b: Dictionary) -> Array: return [b.name, b.left])


func _tick_buffs(delta: float) -> void:
	if _buffs.is_empty():
		return
	for buff_id: StringName in _buffs.keys():
		_buffs[buff_id].left -= delta
		if _buffs[buff_id].left <= 0.0:
			_buffs.erase(buff_id)
			buffs_changed.emit()


## Maestria (fração do dano máximo que vira o mínimo) com as passivas aprendidas.
func current_mastery() -> float:
	var mastery := damage_mastery
	for skill in SkillData.all():
		if skill.passive:
			mastery += skill.mastery_bonus_at(skill.current_level())
	return clampf(mastery, 0.0, 0.95)


## Atributo total: pontos do PlayerStats + bônus dos equipamentos. `stat` = PlayerStats.Stat.
func total_stat(stat: int) -> int:
	return PlayerStats.get_stat(stat) + equipment.stat_bonus(stat)


## Defesa total dos equipamentos.
func defense() -> int:
	return equipment.total(&"defense") + buff_total(&"defense")


func _job_bonus(hp_bonus: bool) -> int:
	var job := PlayerStats.job_data()
	return job.total_bonus(hp_bonus) if job != null else 0


func _calc_max_hp() -> int:
	return base_max_hp + (PlayerStats.level - 1) * hp_per_level + equipment.total(&"bonus_hp") + _job_bonus(true)


func _calc_max_mp() -> int:
	return roundi(base_max_mp + (PlayerStats.level - 1) * mp_per_level
			+ total_stat(PlayerStats.Stat.INT) * mp_per_int + equipment.total(&"bonus_mp") + _job_bonus(false))


## Atributos, equipamentos ou classe mudaram: os máximos mudam e o atual sobe junto com o
## aumento (não enche); se o máximo cair, o atual é limitado a ele.
func _update_max_hp_mp() -> void:
	var new_hp := _calc_max_hp()
	if new_hp != max_hp:
		hp = clampi(hp + maxi(new_hp - max_hp, 0), mini(hp, 1), new_hp)
		max_hp = new_hp
		hp_changed.emit(hp, max_hp)
	var new_mp := _calc_max_mp()
	if new_mp != max_mp:
		mp = clampi(mp + maxi(new_mp - max_mp, 0), 0, new_mp)
		max_mp = new_mp
		mp_changed.emit(mp, max_mp)


## Recupera HP/MP (poções). Mostra os números verde/azul acima da cabeça.
func heal(hp_amount: int, mp_amount: int) -> void:
	if hp_amount > 0 and hp < max_hp:
		var gained := mini(hp_amount, max_hp - hp)
		hp += gained
		hp_changed.emit(hp, max_hp)
		DamageNumber.spawn_text(get_tree(), global_position + Vector2(-8, -86), "+%d" % gained, DamageNumber.COLOR_HEAL)
	if mp_amount > 0 and mp < max_mp:
		var gained := mini(mp_amount, max_mp - mp)
		mp += gained
		mp_changed.emit(mp, max_mp)
		DamageNumber.spawn_text(get_tree(), global_position + Vector2(8, -78), "+%d" % gained, DamageNumber.COLOR_SHIELD)


## Usa 1 unidade de um item de uso do inventário. False se não tem ou não pôde usar.
func use_item(item: ItemData) -> bool:
	var consumable := item as ConsumableData
	if consumable == null or hp <= 0:
		return false
	if Inventory.count_of(consumable) <= 0:
		_say("SEM " + consumable.display_name.to_upper())
		return false
	var problem := consumable.use(self)
	if problem != "":
		_say(problem)
		return false
	Inventory.remove_item(consumable, 1)
	return true


## Teclas de atalho de item (quick_item_1/2) -> Inventory.quick_slots.
func _handle_quick_items() -> void:
	for i in Inventory.QUICK_SLOT_COUNT:
		if Input.is_action_just_pressed("quick_item_%d" % (i + 1)) and Inventory.quick_slots[i] != null:
			use_item(Inventory.quick_slots[i])


## Gasta MP se houver o suficiente.
func spend_mp(amount: int) -> bool:
	if amount > mp:
		return false
	mp -= amount
	mp_changed.emit(mp, max_mp)
	return true


func _regen_mp(delta: float) -> void:
	if mp >= max_mp:
		_mp_regen_acc = 0.0
		return
	_mp_regen_acc += mp_regen_per_second * delta
	if _mp_regen_acc >= 1.0:
		var gained := floori(_mp_regen_acc)
		_mp_regen_acc -= gained
		mp = mini(mp + gained, max_mp)
		mp_changed.emit(mp, max_mp)


## Subiu de nível: mais HP/MP máximos e cura total.
func _on_leveled_up(_new_level: int) -> void:
	max_hp = _calc_max_hp()
	hp = max_hp
	hp_changed.emit(hp, max_hp)
	max_mp = _calc_max_mp()
	mp = max_mp
	mp_changed.emit(mp, max_mp)
	DamageNumber.spawn_text(get_tree(), global_position + Vector2(0, -96), "LEVEL UP",
			DamageNumber.COLOR_LEVEL_UP, 2, 1.8)


## Avançou de classe: HP/MP cheios e aviso.
func _on_job_changed(job: JobData) -> void:
	_update_max_hp_mp()
	hp = max_hp
	hp_changed.emit(hp, max_hp)
	mp = max_mp
	mp_changed.emit(mp, max_mp)
	DamageNumber.spawn_text(get_tree(), global_position + Vector2(0, -96), job.display_name.to_upper(),
			DamageNumber.COLOR_LEVEL_UP, 2, 2.5)


func _physics_process(delta: float) -> void:
	_grab_cooldown_left = maxf(_grab_cooldown_left - delta, 0.0)
	_tick_buffs(delta)
	_attack_left = maxf(_attack_left - delta, 0.0)
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	_invincible_left = maxf(_invincible_left - delta, 0.0)
	_pickup_left = maxf(_pickup_left - delta, 0.0)
	_coyote_left = maxf(_coyote_left - delta, 0.0)
	_cast_cooldown_left = maxf(_cast_cooldown_left - delta, 0.0)
	_regen_mp(delta)
	match state:
		State.NORMAL:
			_process_normal(delta)
		State.CLIMBING:
			_process_climbing(delta)
	_update_visuals()


# --- Estado normal -----------------------------------------------------------

## Sem controle do jogador (ex.: loja aberta): só a física continua.
var controls_locked: bool = false
## Painel de dev (DevWindow): não recebe dano. Não é salvo.
var dev_invincible: bool = false


func _process_normal(delta: float) -> void:
	var stunned := _hurt_left > 0.0 or controls_locked
	if not stunned and not _is_busy() and _try_grab_climbable():
		return
	_apply_gravity(delta)
	if stunned:
		# Knockback: sem controle até o atordoamento passar.
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
	else:
		_handle_attack()
		_handle_cast()
		_handle_skill_keys()
		_handle_quick_items()
		_handle_pickup()
		_handle_jump()
		_handle_horizontal(delta)
	var was_on_floor := is_on_floor()
	var fall_speed := velocity.y  # move_and_slide() zera ao bater no chão
	move_and_slide()
	_update_drop_through()
	if is_on_floor():
		_coyote_left = coyote_time
		if not was_on_floor and fall_speed >= land_min_fall_speed:
			_on_landed(fall_speed)


# --- Coleta de drops ---------------------------------------------------------

## Segurando `pickup`, pega o drop mais próximo ao alcance, um por vez.
func _handle_pickup() -> void:
	if not Input.is_action_pressed("pickup") or _pickup_left > 0.0:
		return
	var nearest: Drop = null
	var nearest_dist := INF
	var blocked_by_full := false
	for node in get_tree().get_nodes_in_group(Drop.GROUP):
		var drop := node as Drop
		if drop == null or not drop.can_be_picked_up():
			continue
		var offset := drop.global_position - global_position
		if absf(offset.x) > pickup_range.x or absf(offset.y) > pickup_range.y:
			continue
		if not drop.fits_in_inventory():
			blocked_by_full = true
			continue
		if absf(offset.x) < nearest_dist:
			nearest = drop
			nearest_dist = absf(offset.x)
	if nearest != null:
		var item := nearest.item
		var taken := nearest.collect(self)
		if taken > 0 and item != null:
			_say(item.display_name.to_upper() + (" X%d" % taken if taken > 1 else ""))
		_pickup_left = pickup_interval
	elif blocked_by_full:
		_say("INVENTARIO CHEIO")
		_pickup_left = 1.0  # não repete o aviso a cada frame segurando a tecla


func _apply_gravity(delta: float) -> void:
	# Aplicada também no chão: move_and_slide() zera a velocidade, mas registra a
	# colisão com o piso, que _try_drop_through() usa.
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


func _handle_jump() -> void:
	if _casting or not Input.is_action_just_pressed("jump"):
		return
	if is_on_floor() and Input.is_action_pressed("move_down"):
		# ↓ + pulo: desce da plataforma (no chão sólido não faz nada).
		_try_drop_through()
	elif is_on_floor() or _coyote_left > 0.0:
		# Coyote time: ainda pode pular logo depois de sair da borda.
		velocity.y = jump_velocity
		_coyote_left = 0.0
		_play_squash(jump_stretch, jump_stretch_time)


func _handle_horizontal(delta: float) -> void:
	if _is_busy():
		# Atacando/conjurando: no chão para; no ar mantém o impulso. Não vira.
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
		return
	var direction: float = Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		var accel: float = ground_accel if is_on_floor() else air_accel
		velocity.x = move_toward(velocity.x, direction * move_speed, accel * delta)
		facing = 1 if direction > 0.0 else -1
	elif is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)


# --- Combate -----------------------------------------------------------------

## Faixa de dano (mín, máx) do ataque básico: STR total + ataque dos equipamentos.
func melee_damage_range() -> Vector2i:
	return _damage_range(melee_base_damage + equipment.total(&"weapon_attack") + buff_total(&"weapon_attack"), melee_damage_per_str,
			total_stat(PlayerStats.Stat.STR))


## Faixa de dano (mín, máx) da magia: INT total + magia dos equipamentos.
func magic_damage_range() -> Vector2i:
	return _damage_range(magic_base_damage + equipment.total(&"magic_attack") + buff_total(&"magic_attack"), magic_damage_per_int,
			total_stat(PlayerStats.Stat.INT))


func _damage_range(base: int, per_point: float, stat: int) -> Vector2i:
	var max_damage := maxi(1, roundi(base + stat * per_point))
	var min_damage := clampi(roundi(max_damage * current_mastery()), 1, max_damage)
	return Vector2i(min_damage, max_damage)


static func roll_damage(damage_range: Vector2i) -> int:
	return randi_range(damage_range.x, damage_range.y)


## Golpe corpo a corpo ou magia em andamento.
func _is_busy() -> bool:
	return _attack_left > 0.0 or _casting


func _handle_attack() -> void:
	if Input.is_action_just_pressed("attack") and not _is_busy():
		var direction: float = Input.get_axis("move_left", "move_right")
		if direction != 0.0:
			facing = 1 if direction > 0.0 else -1
		_attack_left = attack_duration
		_hit_monsters()


## Consulta direta da física (sem Area2D), para acertar já no frame do golpe.
func _hit_monsters() -> void:
	var shape := RectangleShape2D.new()
	shape.size = attack_size
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, global_position + Vector2(attack_offset.x * facing, attack_offset.y))
	params.collision_mask = PhysicsLayers.MONSTERS
	var targets: Array[Monster] = []
	for result in get_world_2d().direct_space_state.intersect_shape(params, 16):
		var monster := result.collider as Monster
		if monster != null and monster.state != Monster.State.DEAD and not targets.has(monster):
			targets.append(monster)
	targets.sort_custom(func(a: Monster, b: Monster) -> bool:
		return absf(a.global_position.x - global_position.x) < absf(b.global_position.x - global_position.x))
	for i in mini(attack_max_targets, targets.size()):
		targets[i].take_damage(roll_damage(melee_damage_range()), global_position.x)


## Chamado pelos monstros. `source_x` é a posição x de quem causou o dano (define o knockback);
## `source_level` é o nível do monstro (esquiva pela DEX, ver Combat). Esquivar mostra "MISS"
## e dá uma janela curta sem dano (o dano de contato é checado a cada quadro).
func take_damage(amount: int, source_x: float, source_level: int = 1) -> void:
	if _invincible_left > 0.0 or hp <= 0 or dev_invincible:
		return
	if Combat.roll_dodge(self, source_level):
		DamageNumber.spawn_text(get_tree(), global_position + Vector2(0, -86), "MISS", DamageNumber.COLOR_MISS)
		_invincible_left = invincible_time * 0.5
		return
	amount = maxi(1, amount - floori(defense() * defense_factor))
	if _shield != null and is_instance_valid(_shield) and _shield.is_active():
		var absorbed := amount - _shield.absorb(amount)
		amount -= absorbed
		if absorbed > 0:
			DamageNumber.spawn(get_tree(), global_position + Vector2(0, -86), absorbed, DamageNumber.COLOR_SHIELD)
		if amount <= 0:
			# Tudo absorvido: sem knockback, só uma janela curta para não drenar a cada frame.
			_invincible_left = invincible_time * 0.5
			return
	hp = maxi(hp - amount, 0)
	hp_changed.emit(hp, max_hp)
	DamageNumber.spawn(get_tree(), global_position + Vector2(0, -86), amount, DamageNumber.COLOR_TO_PLAYER)
	if state == State.CLIMBING:
		_stop_climbing()
	if hp == 0:
		_die()
		return
	var away: float = signf(global_position.x - source_x)
	if away == 0.0:
		away = -facing
	velocity = Vector2(away * knockback.x, knockback.y)
	_coyote_left = 0.0
	_attack_left = 0.0
	_cancel_cast()
	_hurt_left = hurt_stun
	_invincible_left = invincible_time


## Por enquanto: renasce no ponto inicial com HP cheio.
func _die() -> void:
	died.emit()
	if _shield != null and is_instance_valid(_shield):
		_shield.end()
	_clear_drop_through()
	state = State.NORMAL
	_climbable = null
	velocity = Vector2.ZERO
	controls_locked = false
	global_position = spawn_position
	camera.reset_smoothing()
	# Penalidade estilo MapleStory: perde parte da EXP do nível (sem cair de nível).
	var lost := PlayerStats.lose_exp(floori(PlayerStats.exp_to_next(PlayerStats.level) * death_exp_penalty))
	hp = maxi(1, roundi(max_hp * respawn_hp_ratio))
	hp_changed.emit(hp, max_hp)
	mp = roundi(max_mp * respawn_mp_ratio)
	mp_changed.emit(mp, max_mp)
	var notices := [["VOCE MORREU", DamageNumber.COLOR_TO_PLAYER]]
	if lost > 0:
		notices.append(["-%d EXP" % lost, DamageNumber.COLOR_EXP])
	# Mapa com cidade de retorno (main.gd `return_scene`): renasce lá, como no MapleStory.
	var level := get_tree().current_scene
	var return_scene: String = str(level.get("return_scene")) if level != null and level.get("return_scene") != null else ""
	if return_scene != "" and return_scene != level.scene_file_path:
		SaveGame.travel_to(return_scene, str(level.get("return_portal")), notices)
	else:
		for i in notices.size():
			DamageNumber.spawn_text(get_tree(), spawn_position + Vector2(0, -100 + i * 16), notices[i][0], notices[i][1],
					2 if i == 0 else 1, 2.5)
	_attack_left = 0.0
	_cancel_cast()
	_hurt_left = 0.0
	_invincible_left = 2.0


# --- Magia -------------------------------------------------------------------

## `cast` (H): toca "cast" do início; o disparo acontece em _on_visual_frame_changed.
func _handle_cast() -> void:
	if not Input.is_action_just_pressed("cast") or _is_busy() or _cast_cooldown_left > 0.0:
		return
	_cast_cooldown_left = cast_cooldown
	_begin_cast(null, &"cast")


## Começa a conjurar: trava o jogador e toca `anim`; o efeito sai no último quadro.
func _begin_cast(skill: SkillData, anim: StringName) -> void:
	var direction: float = Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		facing = 1 if direction > 0.0 else -1
	_casting = true
	_cast_fired = false
	_cast_skill = skill
	_cast_anim = anim
	visual.play(anim, true)


func _on_visual_frame_changed(anim: StringName, frame: int) -> void:
	if _casting and not _cast_fired and anim == _cast_anim and frame == visual.get_frame_count(anim) - 1:
		_cast_fired = true
		if _cast_skill != null:
			_activate_skill(_cast_skill)
		else:
			_fire_projectile()


func _on_visual_animation_finished(anim: StringName) -> void:
	if anim == _cast_anim:
		_casting = false
		_cast_skill = null


# --- Habilidades (hotbar 1–6) --------------------------------------------------

func _handle_skill_keys() -> void:
	for slot in SkillSet.SLOT_COUNT:
		if Input.is_action_just_pressed("skill_%d" % (slot + 1)):
			try_use_skill(slot)
			return


## Tenta usar a habilidade do slot. Gasta MP e inicia a recarga já ao começar a conjurar.
func try_use_skill(slot: int) -> bool:
	var skill := skills.get_skill(slot)
	if skill == null:
		return false
	var lock := skill_lock(skill)
	if lock != "":
		_say(lock)
		return false
	if skills.cooldown_left(slot) > 0.0 or _is_busy() or _hurt_left > 0.0 or state != State.NORMAL:
		return false
	if not spend_mp(skill.current_mp_cost()):
		_say("SEM MP")
		return false
	skills.start_cooldown(slot)
	if skill.cast_animation == &"":
		_activate_skill(skill)  # instantânea (ex.: Teleporte)
	else:
		_begin_cast(skill, skill.cast_animation)
	return true


## Por que `skill` não pode ser usada agora, sem contar recarga e MP ("" = pode).
## Ex.: "SO MAGO", "LV 12", "APRENDA: K", "EM BREVE".
func skill_lock(skill: SkillData) -> String:
	if not PlayerStats.has_job(skill.job):
		var job := JobData.find(skill.job)
		return "SO " + (job.display_name.to_upper() if job != null else String(skill.job).to_upper())
	if PlayerStats.level < skill.min_level:
		return "LV %d" % skill.min_level
	if skill.current_level() <= 0:
		return "APRENDA: " + Settings.short_key_label(&"skill_window", 6)
	if not skill.is_implemented():
		return "EM BREVE"
	if skill.passive:
		return "PASSIVA"
	return ""


## Chamado pelo efeito Escudo: substitui o escudo anterior.
func set_shield(shield: MagicShield) -> void:
	if _shield != null and is_instance_valid(_shield) and _shield != shield:
		_shield.end()
	_shield = shield


## Chamado pelo efeito Teleporte: move direto para `target` (pés), zerando a velocidade.
func teleport_to(target: Vector2) -> void:
	_clear_drop_through()
	global_position = target
	velocity = Vector2.ZERO
	_coyote_left = 0.0


## O jogador caberia com os pés em `feet`? Algo sólido em qualquer parte do corpo bloqueia;
## uma plataforma one-way só bloqueia se os pés ficarem dentro da espessura dela (o
## teleporte então sobe e pousa em cima). Atravessar one-way com o corpo é permitido.
func is_spot_free(feet: Vector2) -> bool:
	var shape_node := $CollisionShape2D as CollisionShape2D
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape_node.shape
	params.transform = Transform2D(0.0, feet + shape_node.position)
	params.collision_mask = PhysicsLayers.STANDABLE
	var body := Rect2(feet + shape_node.position - shape_node.shape.size / 2.0, shape_node.shape.size)
	for result in get_world_2d().direct_space_state.intersect_shape(params, 16):
		var layer := result.collider as TileMapLayer
		if layer != null:
			if _tiles_block(layer, body, feet):
				return false
			continue
		var span := one_way_span(result.collider, feet)
		if span == Vector2.INF:
			return false
		if feet.y > span.x and feet.y <= span.y:
			return false
	return true


## Algum tile de `layer` sob o retângulo `body` bloqueia? Sólido sempre bloqueia; one-way só
## se os pés estiverem dentro da espessura dele.
func _tiles_block(layer: TileMapLayer, body: Rect2, feet: Vector2) -> bool:
	# Encolhe 0,01 px para não contar tiles que só encostam na borda do corpo.
	var from := layer.local_to_map(layer.to_local(body.position + Vector2(0.01, 0.01)))
	var to := layer.local_to_map(layer.to_local(body.end - Vector2(0.01, 0.01)))
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var cell := Vector2i(x, y)
			if not _tile_has_collision(layer, cell):
				continue
			var span := _tile_one_way_span(layer, cell)
			if span == Vector2.INF:
				return true
			if feet.y > span.x and feet.y <= span.y:
				return true
	return false


func _activate_skill(skill: SkillData) -> void:
	var effect := skill.effect_scene.instantiate()
	get_parent().add_child(effect)
	if effect.has_method("activate"):
		effect.activate(self, skill)
	else:
		push_warning("Efeito de %s não tem activate(caster, skill)" % skill.id)


## Aviso curto acima da cabeça (ex.: "SEM MP").
func _say(text: String) -> void:
	DamageNumber.spawn_text(get_tree(), global_position + Vector2(0, -90), text, DamageNumber.COLOR_EXP, 1, 0.8)


func _fire_projectile() -> void:
	if projectile_scene == null:
		push_warning("Player: projectile_scene não definido")
		return
	var at := global_position + Vector2(projectile_spawn_offset.x * facing, projectile_spawn_offset.y)
	MagicProjectile.launch(projectile_scene, get_parent(), at, facing, magic_damage_range())


## Interrompe a magia (ao levar dano ou morrer): não dispara.
func _cancel_cast() -> void:
	_casting = false
	_cast_fired = true
	_cast_skill = null


# --- Game feel ---------------------------------------------------------------

## Aterrissagem: achata proporcionalmente à velocidade da queda e solta poeira.
func _on_landed(fall_speed: float) -> void:
	var range_speed := maxf(max_fall_speed - land_min_fall_speed, 1.0)
	var strength := clampf((fall_speed - land_min_fall_speed) / range_speed, 0.0, 1.0)
	# Mesmo a queda mais leve achata pela metade do máximo.
	var amount := lerpf(0.5, 1.0, strength)
	_play_squash(Vector2.ONE.lerp(land_squash, amount), land_squash_time)
	if dust_enabled:
		_spawn_dust(amount)


## Leva o visual até `target_scale` e volta a (1, 1) com um leve quique.
## As camadas usam `offset` com a origem nos pés, então a escala parte dos pés.
func _play_squash(target_scale: Vector2, time_in: float) -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_tween = create_tween()
	_squash_tween.tween_property(visual, "scale", target_scale, time_in) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(visual, "scale", Vector2.ONE, squash_recover_time) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Nuvem de poeira nos pés. Fica no mundo (não segue o jogador) e se apaga sozinha.
func _spawn_dust(amount: float) -> void:
	var dust := CPUParticles2D.new()
	dust.one_shot = true
	dust.explosiveness = 1.0
	dust.amount = maxi(1, roundi(dust_amount * amount))
	dust.lifetime = dust_lifetime
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(5, 1)
	dust.direction = Vector2.UP
	dust.spread = dust_spread
	dust.initial_velocity_min = dust_speed.x
	dust.initial_velocity_max = dust_speed.y
	dust.gravity = Vector2(0, -15)  # a poeira sobe devagar
	dust.damping_min = 60.0
	dust.damping_max = 90.0
	dust.scale_amount_min = dust_size.x
	dust.scale_amount_max = dust_size.y
	var fade := Gradient.new()
	fade.set_color(0, dust_color)
	fade.set_color(1, Color(dust_color, 0.0))
	dust.color_ramp = fade
	dust.z_index = 1
	dust.finished.connect(dust.queue_free)
	get_parent().add_child(dust)
	dust.global_position = global_position + Vector2(0, -1)
	dust.emitting = true


# --- Visual ------------------------------------------------------------------

func _update_visuals() -> void:
	# A arte olha para a esquerda: espelha quando vira para a direita.
	visual.flip_h = facing > 0
	_update_animation()
	if _invincible_left > 0.0:
		visual.modulate.a = 0.3 if int(_invincible_left * 14.0) % 2 == 0 else 1.0
	else:
		visual.modulate.a = 1.0
	queue_redraw()


## Escolhe a animação pelo estado: parado, andando, subindo ou caindo.
func _update_animation() -> void:
	if state == State.CLIMBING:
		# Ainda não há animação de escalada: fica no primeiro quadro do idle.
		visual.play(&"idle")
		visual.set_paused(true)
		return
	visual.set_paused(false)
	if _casting:
		visual.play(_cast_anim)
		return
	if is_on_floor():
		visual.play(&"walk" if absf(velocity.x) > walk_anim_min_speed else &"idle")
	else:
		visual.play(&"jump" if velocity.y < 0.0 else &"fall")


## Nome embaixo dos pés (como os NPCs) e o golpe provisório: um arco branco que varre na
## frente do jogador.
func _draw() -> void:
	_draw_name_tag()
	if _attack_left <= 0.0:
		return
	var t := 1.0 - _attack_left / attack_duration
	var sweep := clampf(t / 0.5, 0.0, 1.0)
	var start := -PI * 0.65
	var end := lerpf(start, PI * 0.2, sweep)
	if facing < 0:
		start = PI - start
		end = PI - end
	var center := Vector2(6 * facing, -36)
	var color := Color(1, 1, 1, 1.0 - t)
	draw_arc(center, 26.0, start, end, 16, color, 3.0)


const NAME_TAG_BG := Color(0, 0, 0, 0.6)
const NAME_TAG_TEXT := Color(1, 1, 1)


func _draw_name_tag() -> void:
	var tag_text := PlayerStats.character_name
	var w := PixelFont.text_width(tag_text, 1)
	var tag := Rect2(roundf(-w / 2.0) - 3, 3, w + 6, 9)
	draw_rect(tag, NAME_TAG_BG)
	PixelFont.draw_text(self, tag.position + Vector2(3, 2), tag_text, NAME_TAG_TEXT, 1)


# --- Drop-through (↓ + pulo) -------------------------------------------------
# Plataforma-nó (Platform): exceção de colisão com ela. Plataforma de tiles: as plataformas
# one-way ficam na camada física "platforms" (PhysicsLayers.PLATFORMS) e o jogador desliga
# esse bit da máscara. Nos dois casos a colisão volta quando os pés passam da base dela.

func _try_drop_through() -> void:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		if collision.get_normal().dot(up_direction) <= 0.7:
			continue
		# 1 px abaixo do contato = dentro do tile/plataforma em que está pisando.
		var span := one_way_span(collision.get_collider(), collision.get_position() + Vector2(0, 1))
		if span == Vector2.INF:
			continue
		var body := collision.get_collider() as PhysicsBody2D
		if body != null:
			_dropping_through = body
			add_collision_exception_with(body)
		else:
			_dropping_through = collision.get_collider() as Node
			collision_mask &= ~PhysicsLayers.PLATFORMS
		_drop_bottom_y = span.y
		_coyote_left = 0.0
		return


## Topo e base (y global) da superfície one-way `collider` no ponto global `point`, ou
## Vector2.INF se ela for sólida. Aceita Platform e TileMapLayer. Nos tiles, a célula é achada
## pela posição (o TileMapLayer agrupa a colisão em quadrantes; o RID não identifica o tile).
static func one_way_span(collider: Object, point: Vector2) -> Vector2:
	var platform := collider as Platform
	if platform != null:
		if not platform.one_way:
			return Vector2.INF
		return Vector2(platform.global_position.y, platform.global_position.y + platform.size.y)
	var layer := collider as TileMapLayer
	if layer != null:
		return _tile_one_way_span(layer, layer.local_to_map(layer.to_local(point)))
	return Vector2.INF


## Topo e base (y global) do tile em `cell` se ele só tiver colisão one-way; Vector2.INF se
## tiver colisão sólida ou nenhuma.
static func _tile_one_way_span(layer: TileMapLayer, cell: Vector2i) -> Vector2:
	var data := layer.get_cell_tile_data(cell)
	if data == null:
		return Vector2.INF
	var has_one_way := false
	for physics_layer in layer.tile_set.get_physics_layers_count():
		for poly in data.get_collision_polygons_count(physics_layer):
			if not data.is_collision_polygon_one_way(physics_layer, poly):
				return Vector2.INF
			has_one_way = true
	if not has_one_way:
		return Vector2.INF
	var half := layer.tile_set.tile_size.y / 2.0
	var center := layer.to_global(layer.map_to_local(cell)).y
	return Vector2(center - half, center + half)


static func _tile_has_collision(layer: TileMapLayer, cell: Vector2i) -> bool:
	var data := layer.get_cell_tile_data(cell)
	if data == null:
		return false
	for physics_layer in layer.tile_set.get_physics_layers_count():
		if data.get_collision_polygons_count(physics_layer) > 0:
			return true
	return false


## Volta a colidir só depois que os pés passaram da plataforma,
## para o jogador não ser puxado de volta para cima.
func _update_drop_through() -> void:
	if _dropping_through == null:
		return
	if not is_instance_valid(_dropping_through) or global_position.y > _drop_bottom_y:
		_clear_drop_through()


func _clear_drop_through() -> void:
	if _dropping_through is PhysicsBody2D and is_instance_valid(_dropping_through):
		remove_collision_exception_with(_dropping_through)
	collision_mask |= PhysicsLayers.PLATFORMS
	_dropping_through = null


# --- Cordas e escadas --------------------------------------------------------

## ↑ agarra uma corda/escada que está na altura do corpo (no chão ou no ar).
## ↓ agarra uma cujo topo está sob os pés, para descer de uma plataforma.
func _try_grab_climbable() -> bool:
	if _grab_cooldown_left > 0.0:
		return false
	var up := Input.is_action_pressed("move_up")
	var down := Input.is_action_pressed("move_down")
	if not (up or down):
		return false
	var feet: float = global_position.y
	for node in get_tree().get_nodes_in_group(Climbable.GROUP):
		var climbable := node as Climbable
		if climbable == null or absf(global_position.x - climbable.global_position.x) > grab_range:
			continue
		var top := climbable.get_top()
		var bottom := climbable.get_bottom()
		var body_overlaps := feet > top + 2.0 and feet - _body_height < bottom
		var standing_on_top := is_on_floor() and absf(feet - top) <= 3.0
		if (up and body_overlaps) or (down and standing_on_top):
			_start_climbing(climbable)
			return true
	return false


func _start_climbing(climbable: Climbable) -> void:
	_clear_drop_through()
	state = State.CLIMBING
	_climbable = climbable
	velocity = Vector2.ZERO
	_coyote_left = 0.0
	global_position.x = climbable.global_position.x
	global_position.y = clampf(global_position.y, climbable.get_top() + 1.0, climbable.get_bottom() - 1.0)


func _stop_climbing() -> void:
	state = State.NORMAL
	_climbable = null


## Enquanto agarrado, a posição é controlada direto (sem colisão com plataformas).
func _process_climbing(delta: float) -> void:
	if not is_instance_valid(_climbable):
		_stop_climbing()
		return

	if Input.is_action_just_pressed("jump"):
		var direction: float = Input.get_axis("move_left", "move_right")
		if direction != 0.0:
			# Pulo + direção: salta para o lado. Pulo sem direção não faz nada.
			_stop_climbing()
			_grab_cooldown_left = regrab_cooldown
			velocity = Vector2(direction * move_speed, jump_velocity * climb_jump_factor)
			facing = 1 if direction > 0.0 else -1
			return

	var climb_dir: float = Input.get_axis("move_up", "move_down")
	global_position.y += climb_dir * climb_speed * delta

	if global_position.y <= _climbable.get_top():
		# Chegou ao topo: sobe na plataforma.
		global_position.y = _climbable.get_top()
		_stop_climbing()
	elif global_position.y >= _climbable.get_bottom():
		# Passou da ponta de baixo: solta e cai.
		_stop_climbing()
