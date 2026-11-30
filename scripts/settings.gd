extends Node
## Autoload "Settings": configurações do jogador, salvas em user://settings.cfg.
## Por enquanto só o mapeamento de teclas: as ações de REBINDABLE podem receber qualquer
## tecla, exceto as RESERVED_KEYS (setas = movimento fixo, Esc = menu). Os padrões vêm
## do Input Map do project.godot.

signal bindings_changed

const SAVE_PATH := "user://settings.cfg"

## [ação, rótulo no menu], na ordem em que aparecem.
const REBINDABLE := [
	[&"jump", "PULAR"],
	[&"attack", "ATAQUE"],
	[&"cast", "MAGIA BASICA"],
	[&"pickup", "PEGAR ITEM"],
	[&"stats_window", "ATRIBUTOS"],
	[&"inventory_window", "INVENTARIO"],
	[&"equipment_window", "EQUIPAMENTOS"],
	[&"skill_window", "HABILIDADES"],
	[&"quest_window", "MISSOES"],
	[&"interact", "INTERAGIR"],
	[&"quick_item_1", "ITEM RAPIDO 1"],
	[&"quick_item_2", "ITEM RAPIDO 2"],
	[&"skill_1", "HABILIDADE 1"],
	[&"skill_2", "HABILIDADE 2"],
	[&"skill_3", "HABILIDADE 3"],
	[&"skill_4", "HABILIDADE 4"],
	[&"skill_5", "HABILIDADE 5"],
	[&"skill_6", "HABILIDADE 6"],
]

## Teclas físicas que não podem ser atribuídas: setas (movimento) e Esc (menu).
const RESERVED_KEYS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_ESCAPE]

## Nomes em português para algumas teclas (o resto usa o nome do Godot em maiúsculas).
const KEY_NAMES := {
	KEY_SPACE: "ESPACO", KEY_ENTER: "ENTER", KEY_KP_ENTER: "ENTER", KEY_BACKSPACE: "APAGAR",
	KEY_CTRL: "CTRL", KEY_SHIFT: "SHIFT", KEY_ALT: "ALT", KEY_TAB: "TAB", KEY_CAPSLOCK: "CAPS",
	KEY_DELETE: "DEL", KEY_INSERT: "INS", KEY_HOME: "HOME", KEY_END: "END",
	KEY_PAGEUP: "PGUP", KEY_PAGEDOWN: "PGDN",
}

## Teclas padrão de cada ação configurável (capturadas do Input Map ao iniciar).
var _defaults: Dictionary = {}
## physical_keycode -> nome exibido (a hotbar pede todo frame).
var _name_cache: Dictionary = {}


func _ready() -> void:
	for entry in REBINDABLE:
		_defaults[entry[0]] = get_keys(entry[0])
	_load()


## Teclas físicas (physical_keycode) atribuídas à ação.
func get_keys(action: StringName) -> Array[int]:
	var keys: Array[int] = []
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key != null:
			keys.append(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	return keys


## Nome das teclas da ação para exibir ("ESPACO / ALT"), ou "-" se nenhuma.
func key_label(action: StringName) -> String:
	var names := PackedStringArray()
	for physical in get_keys(action):
		names.append(key_name(physical))
	return " / ".join(names) if not names.is_empty() else "-"


## Nome curto da primeira tecla da ação (para a hotbar e dicas do HUD), até `max_len` letras.
func short_key_label(action: StringName, max_len: int = 3) -> String:
	var keys := get_keys(action)
	if keys.is_empty():
		return ""
	return key_name(keys[0]).left(max_len)


## Nome de uma tecla física no layout atual do teclado (ex.: a tecla física Q vira "A"
## num teclado AZERTY). Sem suporte do display server (headless), usa o nome físico.
func key_name(physical: int) -> String:
	if _name_cache.has(physical):
		return _name_cache[physical]
	var keycode := physical as Key
	if DisplayServer.get_name() != "headless":
		var mapped := DisplayServer.keyboard_get_keycode_from_physical(physical as Key)
		if mapped != KEY_NONE:
			keycode = mapped
	var label: String = KEY_NAMES[keycode] if KEY_NAMES.has(keycode) else OS.get_keycode_string(keycode).to_upper()
	_name_cache[physical] = label
	return label


static func is_reserved(physical: int) -> bool:
	return RESERVED_KEYS.has(physical)


## Atribui `physical` à ação, substituindo as teclas dela. Se outra ação configurável já
## usa essa tecla, as duas trocam (a outra recebe a tecla antiga desta).
## Retorna o rótulo da ação com que trocou, "" se não houve troca, ou "RESERVADA".
func rebind(action: StringName, physical: int) -> String:
	if is_reserved(physical):
		return "RESERVADA"
	var old_keys := get_keys(action)
	var swapped_with := ""
	for entry in REBINDABLE:
		var other: StringName = entry[0]
		if other == action:
			continue
		var other_keys := get_keys(other)
		if other_keys.has(physical):
			other_keys.erase(physical)
			if not old_keys.is_empty() and not other_keys.has(old_keys[0]):
				other_keys.insert(0, old_keys[0])
			_apply(other, other_keys)
			swapped_with = entry[1]
	var new_keys: Array[int] = [physical]
	_apply(action, new_keys)
	_save()
	bindings_changed.emit()
	return swapped_with


func reset_to_defaults() -> void:
	for action in _defaults:
		_apply(action, _defaults[action])
	_save()
	bindings_changed.emit()


func _apply(action: StringName, keys: Array[int]) -> void:
	InputMap.action_erase_events(action)
	for physical in keys:
		var event := InputEventKey.new()
		event.physical_keycode = physical as Key
		InputMap.action_add_event(action, event)


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)  # preserva outras seções (configurações futuras)
	for entry in REBINDABLE:
		cfg.set_value("controls", String(entry[0]), get_keys(entry[0]))
	cfg.save(SAVE_PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for entry in REBINDABLE:
		var action: StringName = entry[0]
		# Ação nova (ainda não salva): fica com a tecla padrão do project.godot.
		if not cfg.has_section_key("controls", String(action)):
			continue
		var saved: Variant = cfg.get_value("controls", String(action))
		if saved is Array:
			var keys: Array[int] = []
			for k in saved:
				if typeof(k) == TYPE_INT and not is_reserved(k):
					keys.append(k)
			_apply(action, keys)
