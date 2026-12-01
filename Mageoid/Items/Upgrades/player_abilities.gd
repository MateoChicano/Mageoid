class_name PlayerAbilities
extends RefCounted

## Catalogue central des capacites du joueur.
##
## Les capacites de base sont toujours disponibles. Toutes les autres sont
## debloquees par un noeud `Upgrade` (Items/Upgrades/upgrade.tscn).
##
## L'ordre de l'enum est important : il est utilise par Godot pour serialiser
## la propriete exportee `ability` dans les scenes. Ajoutez les nouvelles
## capacites a la fin pour ne pas invalider les scenes existantes.

enum Ability {
	# --- Capacites de base (toujours debloquees) ---
	NORMAL_SHOT,       # Tir normal
	WALL_JUMP,         # Saut mural
	CROUCH,            # Accroupissement
	AIM,               # Visee directionnelle
	AIM_UP,            # Visee vers le haut
	AIM_DIAGONAL,      # Visee en diagonale
	AIM_FREE,          # Visee libre (souris / stick)

	# --- Capacites deblocables ---
	MORPH_BALL,
	BOMBS,
	CHARGE_BEAM,
	MISSILES,
	SUPER_MISSILES,
	ICE_BEAM,
	SPAZER,
	PLASMA_BEAM,
	WAVE_BEAM,
	LIGHTNING_BEAM,
	HIGH_JUMP,
	SPRING_BALL,
	SCREW_ATTACK,
	SPACE_JUMP,
	SPEED_BOOSTER,
	VARIA_SUIT,
	GRAVITY_SUIT,
	GRAPPLE_BEAM,
	XRAY_SCOPE,
	POWER_BOMB,
}

const BASE_ABILITIES := [
	Ability.NORMAL_SHOT,
	Ability.WALL_JUMP,
	Ability.CROUCH,
	Ability.AIM,
	Ability.AIM_UP,
	Ability.AIM_DIAGONAL,
	Ability.AIM_FREE,
]

const DISPLAY_NAMES := {
	Ability.NORMAL_SHOT: "Tir normal",
	Ability.WALL_JUMP: "Saut mural",
	Ability.CROUCH: "Accroupissement",
	Ability.AIM: "Visee",
	Ability.AIM_UP: "Visee vers le haut",
	Ability.AIM_DIAGONAL: "Visee en diagonale",
	Ability.AIM_FREE: "Visee libre",
	Ability.MORPH_BALL: "Morph Ball",
	Ability.BOMBS: "Bombes",
	Ability.CHARGE_BEAM: "Charge",
	Ability.MISSILES: "Missiles",
	Ability.SUPER_MISSILES: "Super Missiles",
	Ability.ICE_BEAM: "Ice Beam",
	Ability.SPAZER: "Spazer",
	Ability.PLASMA_BEAM: "Plasma Beam",
	Ability.WAVE_BEAM: "Wave Beam",
	Ability.LIGHTNING_BEAM: "Lightning Beam",
	Ability.HIGH_JUMP: "High Jump",
	Ability.SPRING_BALL: "Spring Ball",
	Ability.SCREW_ATTACK: "Screw Attack",
	Ability.SPACE_JUMP: "Space Jump",
	Ability.SPEED_BOOSTER: "Speed Booster",
	Ability.VARIA_SUIT: "Varia Suit",
	Ability.GRAVITY_SUIT: "Gravity Suit",
	Ability.GRAPPLE_BEAM: "Grappin",
	Ability.XRAY_SCOPE: "Rayons X",
	Ability.POWER_BOMB: "Power Bomb",
}

const DESCRIPTIONS := {
	Ability.NORMAL_SHOT: "Tir de base du handgun.",
	Ability.WALL_JUMP: "Rebondir sur les murs.",
	Ability.CROUCH: "S'accroupir.",
	Ability.AIM: "Viser dans une direction.",
	Ability.AIM_UP: "Viser vers le haut.",
	Ability.AIM_DIAGONAL: "Viser en diagonale.",
	Ability.AIM_FREE: "Viser librement au stick ou a la souris.",
	Ability.MORPH_BALL: "Se transformer en bille et emprunter les passages etroits.",
	Ability.BOMBS: "Poser des bombes en Morph Ball.",
	Ability.CHARGE_BEAM: "Charger un tir puissant.",
	Ability.MISSILES: "Tirer des missiles qui consomment des munitions.",
	Ability.SUPER_MISSILES: "Tirer des missiles lourds tres puissants.",
	Ability.ICE_BEAM: "Glacer les ennemis.",
	Ability.SPAZER: "Tirer trois projectiles en eventail.",
	Ability.PLASMA_BEAM: "Tir traversant et tres puissant.",
	Ability.WAVE_BEAM: "Tir qui traverse les murs.",
	Ability.LIGHTNING_BEAM: "Tir electrique pouvant traverser les ennemis.",
	Ability.HIGH_JUMP: "Saut plus haut.",
	Ability.SPRING_BALL: "Sauter depuis la Morph Ball.",
	Ability.SCREW_ATTACK: "Saut destructeur.",
	Ability.SPACE_JUMP: "Saut supplementaire en l'air.",
	Ability.SPEED_BOOSTER: "Courir assez vite pour briser les obstacles.",
	Ability.VARIA_SUIT: "Resister a la chaleur et reduire les degats.",
	Ability.GRAVITY_SUIT: "Se deplacer normalement dans l'eau et la lave.",
	Ability.GRAPPLE_BEAM: "S'accrocher et se balancer aux ancres.",
	Ability.XRAY_SCOPE: "Reveler les passages invisibles.",
	Ability.POWER_BOMB: "Detruire les blocs les plus solides.",
}

const GROUP_LABELS := {
	"base": "Base",
	"movement": "Deplacement",
	"beam": "Tir",
	"suit": "Combinaison",
	"utility": "Utilitaire",
}

## Retourne le nom lisible d'une capacite.
static func get_display_name(ability: int) -> String:
	return DISPLAY_NAMES.get(ability, "Capacite inconnue")

## Retourne la description courte d'une capacite.
static func get_description(ability: int) -> String:
	return DESCRIPTIONS.get(ability, "")

## Indique si une capacite fait partie du kit de depart.
static func is_base(ability: int) -> bool:
	return BASE_ABILITIES.has(ability)

## Groupe logique utilise pour l'affichage (icônes, menus, filtres).
static func get_group(ability: int) -> String:
	if ability in [Ability.WALL_JUMP, Ability.HIGH_JUMP, Ability.SPRING_BALL,
			Ability.SPACE_JUMP, Ability.SCREW_ATTACK, Ability.SPEED_BOOSTER,
			Ability.MORPH_BALL]:
		return "movement"
	if ability in [Ability.NORMAL_SHOT, Ability.CHARGE_BEAM, Ability.MISSILES,
			Ability.SUPER_MISSILES, Ability.ICE_BEAM, Ability.SPAZER,
			Ability.PLASMA_BEAM, Ability.WAVE_BEAM, Ability.LIGHTNING_BEAM]:
		return "beam"
	if ability in [Ability.VARIA_SUIT, Ability.GRAVITY_SUIT]:
		return "suit"
	if is_base(ability):
		return "base"
	return "utility"

## Retourne le libelle du groupe d'une capacite.
static func get_group_label(ability: int) -> String:
	return GROUP_LABELS.get(get_group(ability), "Autre")

## Couleur d'accent pratique pour les sprites / l'UI.
static func get_color(ability: int) -> Color:
	match get_group(ability):
		"base":
			return Color(0.55, 0.85, 1.0)
		"movement":
			return Color(0.35, 0.95, 0.55)
		"beam":
			return Color(1.0, 0.82, 0.25)
		"suit":
			return Color(1.0, 0.5, 0.3)
		_:
			return Color(0.75, 0.6, 1.0)

## Cle stable (nom de l'enum) pour les sauvegardes.
static func get_key(ability: int) -> String:
	return String(Ability.find_key(ability))

## Convertit une cle de sauvegarde en capacite (-1 si inconnue).
static func from_key(key: String) -> int:
	return int(Ability.get(key, -1))
