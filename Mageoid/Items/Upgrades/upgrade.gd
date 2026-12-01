class_name Upgrade extends Node2D

## Objet ramassable generique.
##
## Pour debloquer une capacite, laissez `type` sur ABILITY puis choisissez
## simplement `ability` dans l'inspecteur. Le reste est gere par
## `UpgradeManager` (autoload).
##
## Les types HEALTH / WEAPON / BULLET restent disponibles pour les anciens
## objets (soin, arme, changement de projectile).

enum UpgradeType {
	HEALTH,
	WEAPON,
	BULLET,
	ABILITY,
}

@export var type : UpgradeType = UpgradeType.ABILITY

## Capacite debloquee quand `type == ABILITY`.
@export var ability : PlayerAbilities.Ability = PlayerAbilities.Ability.MORPH_BALL

## Couleur d'accent. Laisser transparent/invisible pour utiliser la couleur
## automatique de la capacite.
@export var custom_color : Color = Color(0, 0, 0, 0)

@onready var sprite : Sprite2D = get_node_or_null("Sprite2D")
@onready var mesh : MeshInstance2D = get_node_or_null("MeshInstance2D")


func _ready() -> void:
	_refresh_visual()


func _refresh_visual() -> void:
	var accent := custom_color
	if accent.a == 0.0:
		match type:
			UpgradeType.ABILITY:
				accent = PlayerAbilities.get_color(ability)
			UpgradeType.HEALTH:
				accent = Color.GREEN
			UpgradeType.WEAPON:
				accent = Color.ORANGE
			UpgradeType.BULLET:
				accent = Color.CYAN

	if sprite:
		sprite.modulate = accent
	if mesh:
		mesh.modulate = accent


func _on_upgrade_area_entered(area: Area2D) -> void:
	var cplayer = area.owner
	if not cplayer:
		return

	match type:
		UpgradeType.HEALTH:
			cplayer.max_health += 100
			cplayer.health += 100
			if cplayer.heads_up_display:
				cplayer.heads_up_display.set_health(cplayer.health)

		UpgradeType.WEAPON:
			var chandgun = cplayer.get_node_or_null("handgun")
			if chandgun:
				var weapon_name : String = UpgradeManager.get_ability_name(self.ability)
				print(weapon_name)
				if not chandgun.available_weapons.has(weapon_name):
					chandgun.available_weapons.append(weapon_name)
					cplayer.heads_up_display.add_weapon(weapon_name)
					chandgun.refresh_weapons()
				else:
					chandgun.max_ammo += 5
					chandgun.ammo += 5
					cplayer.heads_up_display.set_ammo(chandgun.ammo)

		UpgradeType.BULLET:
			var chandgun = cplayer.get_node_or_null("handgun")
			var bullet_name : String = UpgradeManager.get_ability_name(self.ability).to_snake_case()
			if chandgun:
				chandgun.set_bullet(bullet_name)

		UpgradeType.ABILITY:
			UpgradeManager.unlock(ability)

	queue_free()
