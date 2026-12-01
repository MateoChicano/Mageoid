extends Node

## Gestionnaire global des capacites du joueur (autoload `UpgradeManager`).
##
## Il stocke l'etat des deblocages, expose une API simple et emet des signaux
## quand une capacite est obtenue. Les noeuds `Upgrade` (upgrade.tscn) n'ont
## qu'a appeler `UpgradeManager.unlock(ability)`.
##
## Exemple :
##     if UpgradeManager.has_ability(PlayerAbilities.Ability.GRAPPLE_BEAM):
##         ...

signal ability_unlocked(ability: int)
signal ability_locked(ability: int)
signal abilities_changed

const SAVE_PATH := "user://abilities.cfg"

## Passe cette constante a `true` pour tester toutes les capacites des le depart.
const DEBUG_UNLOCK_ALL := false

var _unlocked: Dictionary = {}
var _base: Dictionary = {}

## Active la sauvegarde automatique a chaque deblocage.
## Desactive par defaut pour ne pas garder d'etat entre les sessions de test.
var auto_save := false
var save_path := SAVE_PATH


func _ready() -> void:
	reset_to_defaults()
	if DEBUG_UNLOCK_ALL:
		unlock_all()


## Remet le joueur dans son etat de depart (sans perdre les capacites de base).
func reset_to_defaults() -> void:
	_unlocked.clear()
	_base.clear()
	for ability in PlayerAbilities.BASE_ABILITIES:
		_unlocked[ability] = true
		_base[ability] = true
	abilities_changed.emit()


## Indique si une capacite est actuellement debloquee.
func has_ability(ability: int) -> bool:
	return _unlocked.get(ability, false) == true


## Debloque une capacite. Retourne `true` si elle vient d'etre obtenue.
func unlock(ability: int) -> bool:
	if not PlayerAbilities.Ability.values().has(ability):
		push_warning("Capacite inconnue : %d" % ability)
		return false
	if has_ability(ability):
		return false
	_unlocked[ability] = true
	ability_unlocked.emit(ability)
	abilities_changed.emit()
	if auto_save:
		save_to_file()
	return true


## Debloque toutes les capacites (debug / new game +).
func unlock_all() -> void:
	var changed := false
	for ability in PlayerAbilities.Ability.values():
		if not has_ability(ability):
			_unlocked[ability] = true
			ability_unlocked.emit(ability)
			changed = true
	if changed:
		abilities_changed.emit()
		if auto_save:
			save_to_file()


## Retire une capacite. Les capacites de base ne peuvent pas etre retirees.
func lock(ability: int) -> bool:
	if is_base_ability(ability):
		push_warning("Impossible de retirer la capacite de base : %s" % PlayerAbilities.get_display_name(ability))
		return false
	if not _unlocked.erase(ability):
		return false
	ability_locked.emit(ability)
	abilities_changed.emit()
	if auto_save:
		save_to_file()
	return true


## Indique si une capacite fait partie du kit de depart.
func is_base_ability(ability: int) -> bool:
	return _base.get(ability, false) == true


## Liste triee des capacites debloquees.
func get_unlocked_abilities() -> Array:
	var result := []
	for ability in _unlocked:
		if _unlocked[ability]:
			result.append(ability)
	result.sort()
	return result


## Liste triee des capacites encore a trouver.
func get_locked_abilities() -> Array:
	var result := []
	for ability in PlayerAbilities.Ability.values():
		if not has_ability(ability):
			result.append(ability)
	return result


## Nombre de capacites debloquees.
func get_unlocked_count() -> int:
	return get_unlocked_abilities().size()


## Nombre total de capacites connues.
func get_total_count() -> int:
	return PlayerAbilities.Ability.size()


## Raccourci pratique pour l'UI / les messages.
func get_ability_name(ability: int) -> String:
	return PlayerAbilities.get_display_name(ability)


## Sauvegarde l'etat courant dans un fichier de configuration.
func save_to_file(path: String = "") -> Error:
	var target := path if path != "" else save_path
	var config := ConfigFile.new()
	var keys := []
	for ability in get_unlocked_abilities():
		keys.append(PlayerAbilities.get_key(ability))
	config.set_value("abilities", "unlocked", keys)
	return config.save(target)


## Charge un etat sauvegarde. Retourne `OK` en cas de succes.
func load_from_file(path: String = "") -> Error:
	var target := path if path != "" else save_path
	var config := ConfigFile.new()
	var error := config.load(target)
	if error != OK:
		return error

	reset_to_defaults()
	var keys: Array = config.get_value("abilities", "unlocked", [])
	for key in keys:
		var ability := PlayerAbilities.from_key(str(key))
		if ability >= 0 and PlayerAbilities.Ability.values().has(ability):
			_unlocked[ability] = true
	abilities_changed.emit()
	return OK


## Resume lisible de l'etat (utile pour un ecran debug).
func get_debug_summary() -> String:
	var lines := PackedStringArray()
	lines.append("Capacites : %d / %d" % [get_unlocked_count(), get_total_count()])
	for ability in get_unlocked_abilities():
		lines.append("  [x] %s" % PlayerAbilities.get_display_name(ability))
	for ability in get_locked_abilities():
		lines.append("  [ ] %s" % PlayerAbilities.get_display_name(ability))
	return "\n".join(lines)
