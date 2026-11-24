# Mageoid — layout de map Metroidvania

Carte de monde **schématique** (salles + portes) pensée pour accueillir **toutes les
capacités de Super Metroid**. Principe directeur : chaque capacité est à la fois un
objet à trouver **et** la clé d'au moins une porte, d'un boss ou du boss final.

- [Carte vectorielle (SVG)](map_layout.svg) — éditable, zones délimitées par leur couleur
- [Aperçu PNG](map_layout.png)
- [Générateur](../tools/generate_map_layout.py) — modifier les données puis relancer `python3 tools/generate_map_layout.py`

Statistiques : **100 salles**, **110 liaisons**, **8 zones**, **5 sorts de tir**,
**14 capacités + 4 réserves d'énergie + 4 réserves de missiles**, **4 boss intermédiaires + 1 boss final**.
Un chemin de résolution a été vérifié : toutes les salles et tous les objets sont atteignables sans softlock.

## Les 8 zones

| Couleur | Hex | Zone | Équivalent Super Metroid | Rôle | Entrée |
|---|---|---|---|---|---|
| 🔵 Cyan | `#63D6FF` | **Cristallerie d'Aurore** | Crateria | Surface, tutoriel, premier boss | Départ |
| 🟢 Vert | `#76D96C` | **Marais de Mousse** | Brinstar | Labyrinthe vertical, bombes, saut | Morph Ball |
| 🟠 Orange | `#F2673C` | **Fournaise de Rouille** | Norfair | Chaleur, vitesse, armure | Missiles (porte nord) |
| 🔷 Bleu | `#4E7BE8` | **Abysses de Givre** | Maridia | Eau, glace, gravité | Depuis la Fournaise (côté est) |
| 🟣 Violet | `#B06BE0` | **Cathédrale d'Améthyste** | Tourian haut / Wrecked Ship | Onde, grappin, ressort, rayons X | High Jump + Spazer (ou Ice depuis la Fournaise) |
| ⚪ Gris | `#9AA9BA` | **Nécropole Mécanique** | Wrecked Ship | Laboratoire de fusion, réserves, boss blindé | Depuis les Abysses (Gravity + Grappin + Space Jump) |
| 🟡 Or | `#F2C24A` | **Noyau Solaire** | Tourian | Forge de sorts, gardien, boss final | Porte dorée (5 sorts + Super Missiles) **ou** pont nord (Rayons X) |
| 🟪 Violet pâle | `#C9A8FF` | **Nexus d'Outre-Monde** | Zone secrète | Dernière réserve, ending alternatif | Rayons X (faille invisible) |

## Schéma des flux

```
                                      [NEXUS]  XR, ET4, RT4
                                         ^
                                         | XR
   [MARÉS] --HJ+SP--> [CATHÉDRALE] --5 TIRS+SM--> [NOYAU]
       ^                   ^   ^                    ^  ^
       | MB                |   | IC                 |  | XR+SJ
  [CRISTALLERIE] --MS--> [FOURNAISE] --(est)--> [ABYSSES] --> [NÉCROPOLE]
       |                       |                    |
       +---- Morph ------------+---- GS (sud) ------+
```

Boucles intentionnelles : la Fournaise peut être atteinte depuis la Cristallerie ou
depuis les Abysses (faille sud, Gravity), la Cathédrale depuis le Marais ou depuis la
Fournaise (pont de givre, Ice), et le Noyau depuis la Cathédrale ou depuis la
Nécropole. Ces boucles évitent les retours en arrière forcés.

## Progression

### Acte I — Cristallerie d'Aurore 🔵
`Atterrissage` → **Charge** (`Hall d'éveil`) → **Morph Ball** (`Conduit des bulles`) →
**Missiles** (`Chambre de flamme`, porte Charge) → boss **Gardien de verre** (Charge +
Missiles) → `Portail nord` (Missiles). Relais de sauvegarde à l'atterrissage.

### Acte II — Marais de Mousse 🟢
Le conduit exige la Morph Ball. **Bombes** (`Racines profondes`) ouvrent les tunnels de
spores ; **Réserve d'énergie 1** (`Coffre de sève`) ; **High Jump** (`Hautes frondaisons`)
permet l'escalier de lianes ; **Spazer** (`Serre oubliée`) débloque le passage nord.
Boss **Cuve fongique** (Bombes + Missiles) qui ouvre un raccourci vers les frondaisons.

### Acte III — Fournaise de Rouille 🟠
**Varia** (`Vestiaire thermique`) puis **Speed Booster** (`Forge de rouge`) →
**Screw Attack** (`Couronne de scories`) → **Power Bomb** (`Chambre des décharges`) →
boss **Four crématoire** (Power Bomb). Réserve de missiles dans la `Réserve thermique`.
Deux sorties : le `Pont de givre` vers la Cathédrale (Ice) et le `Seuil marin` vers les Abysses.

### Acte IV — Abysses de Givre 🔷
**Gravity** (`Écueils lumineux`) → **Ice** (`Grotte de glace`) → **Plasma**
(`Cathédrale engloutie`) → **Super Missiles** (`Trésor des marées`) et
**Réserve d'énergie 3** (`Coffre des marées`). Boss **Antre de la sirène**
(Wave + Gravity) qui ouvre la remontée vers la Nécropole. La faille sud permet de
rejoindre la Cristallerie une fois Gravity obtenue.

### Acte V — Cathédrale d'Améthyste 🟣
**Wave** (`Vitraux fissurés`) traverse les murs spectraux → **Grappin** (`Cloître
suspendu`) → **Spring Ball** (`Chambre des échos`) → **Space Jump** (`Flèche haute`) →
**Rayons X** (`Bibliothèque interdite`). Boss **Autel de l'onde** (Wave + Super Missiles).
La `Porte dorée` exige les **5 sorts** (Charge, Ice, Spazer, Plasma, Onde) +
Super Missiles.

### Acte VI — Nécropole Mécanique ⚪
**Réserve de missiles 1** (`Tour blindée`, Grappin), boss **Salle des gardiens**
(Plasma + Power Bomb), **Réserve de missiles 2** (`Laboratoire de fusion`),
**Réserve d'énergie 2** (`Observatoire`). La `Passerelle nord` demande Rayons X +
Space Jump ; elle rejoint le pont du Noyau.

### Acte VII — Noyau Solaire 🟡
`Cercle des sorts` = forge de fusion (phase 2 du pitch). Boss **Dragon de cuivre**
(Screw Attack + Plasma + Super Missiles). Boss final **Cœur illuminate** : 5 sorts +
4 réserves d'énergie. Une victoire « incomplète » est possible sans les 4 réserves.

### Acte VIII — Nexus d'Outre-Monde 🟪
La `Faille invisible` ne s'ouvre qu'avec les Rayons X. **Réserve d'énergie 4** dans la
`Salle miroir`, **Réserve de missiles 4** dans les `Archives interdites`, et ending alternatif.

## Matrice capacité → serrure

| Capacité | Trouvée dans | Débloque (exemples) |
|---|---|---|
| Charge | Hall d'éveil | Chambre de flamme, Gardien de verre |
| Morph Ball | Conduit des bulles | Liaison vers le Marais, galeries étroites |
| Missiles | Chambre de flamme | Portail nord, Cuve fongique |
| Bombes | Racines profondes | Tunnels de spores, galerie basse, Cuve fongique |
| Super Missiles | Trésor des marées | Autel, Porte dorée, Dragon de cuivre |
| Ice Beam | Grotte de glace | Pont de givre, cathédrale engloutie |
| Spazer | Serre oubliée | Passage nord du Marais |
| Plasma Beam | Cathédrale engloutie | Estuaire, Trésor, Salle des gardiens, Dragon |
| Wave Beam | Vitraux fissurés | Passage spectral, Cloître, Autel, Sirène |
| High Jump | Hautes frondaisons | Escalier de lianes, passage vers la Cathédrale |
| Spring Ball | Chambre des échos | Flèche haute |
| Screw Attack | Couronne de scories | Chambre des décharges, Dragon de cuivre |
| Space Jump | Flèche haute | Bibliothèque interdite, passerelle nord |
| Speed Booster | Forge de rouge | Piste de fusion, Couronne de scories |
| Varia Suit | Vestiaire thermique | Couloir incandescent |
| Gravity Suit | Écueils lumineux | Canyon liquide, faille sud |
| Grapple Beam | Cloître suspendu | Chambre des échos, Flèche haute, Pont submergé, Tour blindée |
| X-Ray Scope | Bibliothèque interdite | Passerelle nord, faille invisible du Nexus |
| Power Bomb | Chambre des décharges | Four crématoire, Salle des gardiens |
| Énergie ×4 | Coffre de sève, Observatoire, Coffre des marées, Salle miroir | Cœur illuminate |
| Réserves ×4 | Réserve thermique, Tour blindée, Laboratoire, Archives | Endurance / ending complet |

## Intégration avec le système de fusion

Le `Cercle des sorts` (Noyau) et le `Laboratoire de fusion` (Nécropole) sont les deux
points de craft. La topologie permet de revenir y fusionner à tout moment grâce aux
boucles : glace + missile → missile de glace (utile contre la Sirène), bombe + missile →
missile à large rayon (utile dans la Salle des gardiens), onde + plasma → tir perforant
(utile sur le Dragon de cuivre). Aucune fusion n'est obligatoire pour finir le jeu,
mais chacune raccourcit un boss ou ouvre un raccourci optionnel.

## Légende des marqueurs sur la carte

- `★ BOSS` : salle de boss ; la porte de sortie ne s'ouvre qu'après la victoire.
- `⌂` / `S` : relais de sauvegarde.
- Pastille colorée avec code (ex. `CB`, `PB`) : objet obtenu dans la salle.
- Trait pointillé gris : passage libre. Trait coloré + étiquette : passage conditionné.
  Une étiquette `A+B` exige les deux capacités ; `5 TIRS` exige les 5 sorts de tir.
