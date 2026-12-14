<p align="center">
  <img src="Mageoid/icon.jpg" width="180" alt="Super Mageoid">
</p>

<h1 align="center">Super Mageoid</h1>

<p align="center">
  <em>Un petit magicien. Une région inconnue. Toute la magie à recomposer.</em>
</p>

<p align="center">
  <img alt="Godot 4.7" src="https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white">
  <img alt="Metroidvania" src="https://img.shields.io/badge/Genre-Metroidvania-8A5CF5">
  <img alt="Prototype" src="https://img.shields.io/badge/Statut-Prototype-F2C24A">
</p>

---

## ✨ Le pitch

Un jeune magicien débarque dans une région qu'il ne connaît pas, attiré par des
formes de magie encore inconnues. Pour avancer, il devra **rassembler ces
connaissances**, les combiner et forger ses propres sorts.

Super Mageoid est un **Metroidvania 2D** : un monde interconnecté à explorer,
des capacités à trouver pour ouvrir de nouvelles routes, des boss à vaincre et
un arsenal qui évolue au fil de l'aventure.

L'objectif est de retrouver la nervosité et la liberté d'un grand Metroidvania,
avec des idées en plus :

- des **déplacements plus réactifs** et des contrôles modernes ;
- une **visée libre**, directionnelle ou en diagonale ;
- un **kit de base** complet dès le départ, puis des capacités qui transforment
  la façon de traverser le monde ;
- un **système de fusion de sorts** : glace + missile, bombe + missile, onde +
  plasma… chaque combinaison ouvre de nouvelles possibilités.

> **En résumé :** explorer, comprendre, fusionner, devenir plus puissant.

---

## 🎮 Contrôles

| Action | Clavier / Souris | Manette |
|---|---|---|
| Se déplacer | `←` `→` / `A` `D` (ZQSD selon clavier) | Stick gauche |
| S'accroupir | `↓` / `S` | Stick bas |
| Sauter | `Espace` | `A` |
| Attaquer | Clic gauche / `I` | `X` |
| Viser | Clic droit / `U` | Gâchette `LT` |
| Changer d'arme | `O` | Gâchette `RT` |
| Sélectionner une arme | `P` | `LB` |
| Grappin | `L` | — |
| Pause | `Échap` | `Start` |

Les touches sont entièrement configurables dans
**Projet > Paramètres du projet > Input Map**.

---

## 🧙 Le kit du magicien

Au départ, le mage sait déjà se débrouiller :

| Capacité | Effet |
|---|---|
| **Tir normal** | Le projectile de base, tiré du bout des doigts |
| **Saut mural** | Rebondir sur les parois pour grimper |
| **Accroupissement** | Se faufiler sous les obstacles |
| **Visée** | Tirer vers le haut, en diagonale ou librement au stick / à la souris |

Le reste se débloque dans le monde, caché dans des salles à trouver :

| Famille | Capacités |
|---|---|
| **Déplacement** | Morph Ball, Bombes, High Jump, Spring Ball, Screw Attack, Space Jump, Speed Booster |
| **Tirs** | Charge, Missiles, Super Missiles, Ice Beam, Spazer, Plasma Beam, Wave Beam, Lightning Beam |
| **Combinaisons** | Varia Suit, Gravity Suit |
| **Utilitaires** | Grappin, Rayons X, Power Bomb |

Chaque capacité est aussi une **clé** : elle ouvre un passage, un raccourci ou
l'accès à un boss. Rien n'est décoratif.

---

## 🗺️ Le monde

La carte est pensée comme un grand terrain de jeu où chaque zone a sa couleur,
son ambiance et ses règles : chaleur, eau, gravité, murs spectraux, passages
invisibles…

| Zone | Ambiance |
|---|---|
| 🔵 **Cristallerie d'Aurore** | La surface, le tutoriel, les premiers secrets |
| 🟢 **Marais de Mousse** | Un labyrinthe vertical de racines et de spores |
| 🟠 **Fournaise de Rouille** | Chaleur, vitesse et armures |
| 🔷 **Abysses de Givre** | Eau, glace et gravité capricieuse |
| 🟣 **Cathédrale d'Améthyste** | Vitraux, ondes et passages spectraux |
| ⚪ **Nécropole Mécanique** | Un laboratoire de fusion gardé par des machines |
| 🟡 **Noyau Solaire** | La forge des sorts et le dernier gardien |
| 🟪 **Nexus d'Outre-Monde** | La zone secrète, pour ceux qui cherchent vraiment |

Les zones se répondent : plusieurs routes permettent d'atteindre un même
objectif, et les capacités obtenues transforment les raccourcis en boucles
naturelles.

---

## 🚀 Lancer le prototype

1. Installer **Godot 4.7**.
2. Importer le dossier `Mageoid/` (il contient `project.godot`).
3. Lancer la scène `res://Interface/Menus/TitleScreen.tscn`.

> Le projet est un **prototype** : le monde, les capacités et les fusions
> évoluent encore au fil du développement.

---

<p align="center">
  <em>La magie n'attend pas. Elle se combine.</em>
</p>
