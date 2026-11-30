extends Node

## Gestionnaire global des capacités du joueur (autoload `UpgradeManager`).
##
## Il stocke l'état des déblocages, expose une API simple et émet des signaux
## quand une capacité est obtenue. Les noeuds `Upgrade` (upgrade.tscn) n'ont
## qu'à appeler `UpgradeManager.unlock(ability)`.
##
## Exemple :
##     if UpgradeManager.has_ability(PlayerAbilities.Ability.GRAPPLE_BEAM):
##         ...

signal ability_unlocked(ability: int)
signal ability_locked(ability: int)
signal abilities_changed

const SAVE_PATH := "user://abilities.cfg"

## Passe cette constante à `true` pour tester toutes les capacités dès le départ.
const DEBUG_UNLOCK_ALL := false

var _unlocked: Dictionary = {}
var _base: Dictionary = {}

## Active la sauvegarde automatique à chaque déblocage.
## Désactivé par défaut pour ne pas garder d'état entre les sessions de test.
var auto_save := false
var save_path := SAVE_PATH


func _ready() -> void:
	reset_to_defaults()
	if DEBUG_UNLOCK_ALL:
		unlock_all()


## Remet le joueur dans son état de départ (sans perdre les capacités de base).
func reset_to_defaults() -> void:
	_unlocked.clear()
	_base.clear()
	for ability in PlayerAbilities.BASE_ABILITIES:
		_unlocked[ability] = true
		_base[ability] = true
	abilities_changed.emit()


## Indique si une capacité est actuellement débloquée.
func has_ability(ability: int) -> bool:
	return _unlocked.get(ability, false) == true


## Débloque une capacité. Retourne `true` si elle vient d'être obtenue.
func unlock(ability: int) -> bool:
	if not PlayerAbilities.Ability.values().has(ability):
		push_warning("Capacité inconnue : %d" % ability)
		return false
	if has_ability(ability):
		return false
	_unlocked[ability] = true
	ability_unlocked.emit(ability)
	abilities_changed.emit()
	if auto_save:
		save_to_file()
	return true


## Débloque toutes les capacités (debug / new game +).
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


## Retire une capacité. Les capacités de base ne peuvent pas être retirées.
func lock(ability: int) -> bool:
	if is_base_ability(ability):
		push_warning("Impossible de retirer la capacité de base : %s" % PlayerAbilities.get_display_name(ability))
		return false
	if not _unlocked.erase(ability):
		return false
	ability_locked.emit(ability)
	abilities_changed.emit()
	if auto_save:
		save_to_file()
	return true


## Indique si une capacité fait partie du kit de départ.
func is_base_ability(ability: int) -> bool:
	return _base.get(ability, false) == true


## Liste triée des capacités débloquées.
func get_unlocked_abilities() -> Array:
	var result := []
	for ability in _unlocked:
		if _unlocked[ability]:
			result.append(ability)
	result.sort()
	return result


## Liste triée des capacités encore à trouver.
func get_locked_abilities() -> Array:
	var result := []
	for ability in PlayerAbilities.Ability.values():
		if not has_ability(ability):
			result.append(ability)
	return result


## Nombre de capacités débloquées.
func get_unlocked_count() -> int:
	return get_unlocked_abilities().size()


## Nombre total de capacités connues.
func get_total_count() -> int:
	return PlayerAbilities.Ability.size()


## Raccourci pratique pour l'UI / les messages.
func get_ability_name(ability: int) -> String:
	return PlayerAbilities.get_display_name(ability)


## Sauvegarde l'état courant dans un fichier de configuration.
func save_to_file(path: String = "") -> Error:
	var target := path if path != "" else save_path
	var config := ConfigFile.new()
	var keys := []
	for ability in get_unlocked_abilities():
		keys.append(PlayerAbilities.get_key(ability))
	config.set_value("abilities", "unlocked", keys)
	return config.save(target)


## Charge un état sauvegardé. Retourne `OK` en cas de succès.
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


## Résumé lisible de l'état (utile pour un écran debug).
func get_debug_summary() -> String:
	var lines := PackedStringArray()
	lines.append("Capacités : %d / %d" % [get_unlocked_count(), get_total_count()])
	for ability in get_unlocked_abilities():
		lines.append("  [x] %s" % PlayerAbilities.get_display_name(ability))
	for ability in get_locked_abilities():
		lines.append("  [ ] %s" % PlayerAbilities.get_display_name(ability))
	return "\n".join(lines)
