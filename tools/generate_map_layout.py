#!/usr/bin/env python3
"""Génère map_layout.svg et map_layout.png à partir des données de la map Mageoid.

Toutes les capacités de Super Metroid sont represented : chacune est un objet
trouvable ET la clé d'au moins une porte (ou d'un boss). Modifie les tableaux
ci-dessous puis relance le script pour régénérer les deux images.
"""

from __future__ import annotations

import html
import os
from collections import defaultdict

from PIL import Image, ImageDraw, ImageFont

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "docs")

# ---------------------------------------------------------------------------
# Données
# ---------------------------------------------------------------------------

ZONES = {
    "cristalle": {
        "name": "Cristallerie d'Aurore",
        "tag": "DÉPART",
        "color": "#63D6FF",
        "role": "Surface lumineuse, tutoriel et premier boss",
    },
    "marais": {
        "name": "Marais de Mousse",
        "tag": "JUNGLE",
        "color": "#76D96C",
        "role": "Labyrinthe vertical, bombes et saut haut",
    },
    "fournaise": {
        "name": "Fournaise de Rouille",
        "tag": "CHAUD",
        "color": "#F2673C",
        "role": "Combustion, vitesse et armures",
    },
    "abysses": {
        "name": "Abysses de Givre",
        "tag": "EAU / GLACE",
        "color": "#4E7BE8",
        "role": "Zone noyée, gravité, glace et plasma",
    },
    "cathedrale": {
        "name": "Cathédrale d'Améthyste",
        "tag": "HAUTEUR",
        "color": "#B06BE0",
        "role": "Onde, grappin, ressort, space-jump, rayons X",
    },
    "necropole": {
        "name": "Nécropole Mécanique",
        "tag": "RUINES",
        "color": "#9AA9BA",
        "role": "Laboratoire de fusion, réserves et boss blindé",
    },
    "noyau": {
        "name": "Noyau Solaire",
        "tag": "FIN",
        "color": "#F2C24A",
        "role": "Forge de sorts, gardien et boss final",
    },
    "nexus": {
        "name": "Nexus d'Outre-Monde",
        "tag": "SECRET",
        "color": "#C9A8FF",
        "role": "Zone cachée, dernière réserve et ending alternatif",
    },
}

ABILITIES = {
    "CB": ("Charge", "#7FE3FF"),
    "IC": ("Glace", "#9FE8FF"),
    "SP": ("Spazer", "#A8F07A"),
    "PL": ("Plasma", "#FF9B7A"),
    "WV": ("Onde", "#D9A0FF"),
    "MB": ("Morph Ball", "#FFD166"),
    "BM": ("Bombes", "#FFB45C"),
    "PB": ("Power Bomb", "#FF7A7A"),
    "MS": ("Missiles", "#FF8F6B"),
    "SM": ("Super Missiles", "#FF6F9C"),
    "HJ": ("High Jump", "#A6F28C"),
    "SJ": ("Space Jump", "#C7A0FF"),
    "SB": ("Spring Ball", "#8CE8C0"),
    "SA": ("Screw Attack", "#FFC65C"),
    "BO": ("Speed Booster", "#FFE07A"),
    "VS": ("Varia", "#FF8A5C"),
    "GS": ("Gravity", "#6FA8FF"),
    "GR": ("Grappin", "#D8B4FF"),
    "XR": ("Rayons X", "#F0B7FF"),
    "ET": ("Réserve d'énergie", "#FF9AAE"),
    "RT": ("Réserve de missiles", "#FFD08A"),
}

# id, zone, x, y, nom, objet, type
ROOMS = [
    # --- Cristallerie d'Aurore ---------------------------------------------
    ("c_land", "cristalle", 7, 16, "Atterrissage", "", "start"),
    ("c_save", "cristalle", 6, 16, "Relais veilleur", "", "save"),
    ("c_hall", "cristalle", 7, 15, "Hall d'éveil", "CB", "room"),
    ("c_quartz", "cristalle", 6, 15, "Galeries de quartz", "", "room"),
    ("c_bulles", "cristalle", 5, 15, "Conduit des bulles", "MB", "room"),
    ("c_flamme", "cristalle", 7, 14, "Chambre de flamme", "MS", "room"),
    ("c_arche", "cristalle", 8, 14, "Arche brisée", "", "room"),
    ("c_boss", "cristalle", 8, 15, "Gardien de verre", "", "boss"),
    ("c_sortie", "cristalle", 9, 15, "Portail nord", "", "room"),
    ("c_four", "cristalle", 10, 15, "Conduit chaud", "", "room"),
    ("c_porte", "cristalle", 11, 15, "Porte thermique", "", "room"),
    ("c_liaison", "cristalle", 5, 14, "Liaison marais", "", "room"),
    ("c_sud", "cristalle", 12, 15, "Conduit sud", "", "room"),

    # --- Marais de Mousse ---------------------------------------------------
    ("m_bord", "marais", 4, 14, "Bordure humide", "", "room"),
    ("m_racines", "marais", 3, 14, "Racines profondes", "BM", "room"),
    ("m_spores", "marais", 3, 13, "Tunnels de spores", "", "room"),
    ("m_galerie", "marais", 2, 13, "Galerie basse", "", "room"),
    ("m_seve", "marais", 4, 13, "Coffre de sève", "ET", "room"),
    ("m_puits", "marais", 5, 13, "Vieux puits", "", "room"),
    ("m_lianes", "marais", 3, 12, "Escalier de lianes", "", "room"),
    ("m_hautes", "marais", 3, 11, "Hautes frondaisons", "HJ", "room"),
    ("m_serre", "marais", 4, 11, "Serre oubliée", "SP", "room"),
    ("m_champi", "marais", 2, 12, "Cuve fongique", "", "boss"),
    ("m_carrefour", "marais", 2, 11, "Carrefour", "", "room"),
    ("m_save", "marais", 5, 12, "Relais mousse", "", "save"),
    ("m_hall", "marais", 4, 12, "Hall de mousse", "", "room"),
    ("m_nord", "marais", 4, 10, "Passage nord", "", "room"),

    # --- Fournaise de Rouille ----------------------------------------------
    ("f_entree", "fournaise", 11, 14, "Entrée tiède", "", "room"),
    ("f_vestiaire", "fournaise", 11, 13, "Vestiaire thermique", "VS", "room"),
    ("f_incandescent", "fournaise", 12, 13, "Couloir incandescent", "", "room"),
    ("f_forge", "fournaise", 13, 13, "Forge de rouge", "BO", "room"),
    ("f_piste", "fournaise", 14, 13, "Piste de fusion", "", "room"),
    ("f_scories", "fournaise", 14, 12, "Couronne de scories", "SA", "room"),
    ("f_decharges", "fournaise", 13, 12, "Chambre des décharges", "PB", "room"),
    ("f_four", "fournaise", 12, 12, "Four crématoire", "", "boss"),
    ("f_save", "fournaise", 11, 12, "Relais cendre", "", "save"),
    ("f_montee", "fournaise", 11, 11, "Montée nord", "", "room"),
    ("f_cheminee", "fournaise", 12, 11, "Cheminée nord", "", "room"),
    ("f_reserve", "fournaise", 12, 10, "Réserve thermique", "RT", "room"),
    ("f_haut", "fournaise", 11, 10, "Haut four", "", "room"),
    ("f_est", "fournaise", 15, 13, "Conduit est", "", "room"),
    ("f_seuil", "fournaise", 15, 14, "Seuil marin", "", "room"),
    ("f_sud", "fournaise", 13, 15, "Galerie chaude", "", "room"),
    ("f_soupape", "fournaise", 14, 15, "Soupape", "", "room"),

    # --- Abysses de Givre ---------------------------------------------------
    ("a_rivage", "abysses", 16, 14, "Rivage noyé", "", "room"),
    ("a_ecueils", "abysses", 17, 14, "Écueils lumineux", "GS", "room"),
    ("a_save", "abysses", 17, 15, "Relais bulle", "", "save"),
    ("a_canyon", "abysses", 17, 13, "Canyon liquide", "", "room"),
    ("a_glace", "abysses", 18, 13, "Grotte de glace", "IC", "room"),
    ("a_engloutie", "abysses", 18, 12, "Cathédrale engloutie", "PL", "room"),
    ("a_est", "abysses", 19, 12, "Estuaire", "", "room"),
    ("a_tresor", "abysses", 19, 13, "Trésor des marées", "SM", "room"),
    ("a_sirene", "abysses", 17, 12, "Antre de la sirène", "", "boss"),
    ("a_remontee", "abysses", 16, 12, "Remontée", "", "room"),
    ("a_monte", "abysses", 16, 11, "Montée aquatique", "", "room"),
    ("a_pont", "abysses", 17, 11, "Pont submergé", "", "room"),
    ("a_coffre", "abysses", 18, 11, "Coffre des marées", "ET", "room"),
    ("a_faille", "abysses", 15, 15, "Faille sud", "", "room"),

    # --- Cathédrale d'Améthyste --------------------------------------------
    ("v_pied", "cathedrale", 5, 10, "Pied du clocher", "", "room"),
    ("v_vitraux", "cathedrale", 5, 9, "Vitraux fissurés", "WV", "room"),
    ("v_spectral", "cathedrale", 6, 9, "Passage spectral", "", "room"),
    ("v_cloitre", "cathedrale", 6, 8, "Cloître suspendu", "GR", "room"),
    ("v_echos", "cathedrale", 5, 8, "Chambre des échos", "SB", "room"),
    ("v_fleche", "cathedrale", 6, 7, "Flèche haute", "SJ", "room"),
    ("v_biblio", "cathedrale", 5, 7, "Bibliothèque interdite", "XR", "room"),
    ("v_nef", "cathedrale", 7, 9, "Nef centrale", "", "room"),
    ("v_autel", "cathedrale", 7, 8, "Autel de l'onde", "", "boss"),
    ("v_sanctum", "cathedrale", 7, 7, "Sanctum", "", "room"),
    ("v_porte", "cathedrale", 8, 7, "Porte dorée", "", "hub"),
    ("v_escalier", "cathedrale", 9, 7, "Escalier d'or", "", "room"),
    ("v_haut", "cathedrale", 9, 6, "Haute nef", "", "room"),
    ("v_basse", "cathedrale", 8, 9, "Nef basse", "", "room"),
    ("v_jonction", "cathedrale", 8, 10, "Jonction ouest", "", "room"),
    ("v_pont", "cathedrale", 9, 10, "Pont de givre", "", "room"),
    ("v_couloir", "cathedrale", 10, 10, "Couloir de rogne", "", "room"),
    ("v_save", "cathedrale", 6, 6, "Relais du clocher", "", "save"),

    # --- Nécropole Mécanique -----------------------------------------------
    ("n_escalier", "necropole", 19, 9, "Escalier rouillé", "", "room"),
    ("n_acces", "necropole", 18, 10, "Accès nécropole", "", "room"),
    ("n_darse", "necropole", 19, 8, "Darse désaffectée", "", "room"),
    ("n_tour", "necropole", 20, 8, "Tour blindée", "RT", "room"),
    ("n_gardiens", "necropole", 20, 7, "Salle des gardiens", "", "boss"),
    ("n_labo", "necropole", 21, 7, "Laboratoire de fusion", "RT", "room"),
    ("n_obs", "necropole", 19, 7, "Observatoire", "ET", "room"),
    ("n_passerelle", "necropole", 18, 7, "Passerelle nord", "", "room"),
    ("n_couloir", "necropole", 18, 6, "Couloir spectral", "", "room"),
    ("n_pont", "necropole", 18, 5, "Pont nord", "", "room"),
    ("n_save", "necropole", 20, 6, "Relais blindé", "", "save"),

    # --- Noyau Solaire ------------------------------------------------------
    ("o_save", "noyau", 11, 6, "Relais solaire", "", "save"),
    ("o_portique", "noyau", 11, 5, "Portique solaire", "", "room"),
    ("o_cercle", "noyau", 12, 5, "Cercle des sorts", "", "hub"),
    ("o_garde", "noyau", 13, 5, "Dragon de cuivre", "", "boss"),
    ("o_coeur", "noyau", 14, 5, "Cœur illuminate", "", "boss"),
    ("o_est", "noyau", 15, 5, "Aile est", "", "room"),
    ("o_jonction", "noyau", 16, 5, "Jonction est", "", "room"),
    ("o_pont", "noyau", 17, 5, "Pont du noyau", "", "room"),
    ("o_escalier", "noyau", 12, 4, "Escalier d'or", "", "room"),
    ("o_avant", "noyau", 10, 6, "Avant-portique", "", "room"),

    # --- Nexus d'Outre-Monde ------------------------------------------------
    ("x_faille", "nexus", 12, 3, "Faille invisible", "", "room"),
    ("x_miroir", "nexus", 12, 2, "Salle miroir", "ET", "room"),
    ("x_archives", "nexus", 13, 3, "Archives interdites", "RT", "room"),
]

# a, b, porte (code d'aptitude, "BOSS" ou "")
EDGES = [
    # Cristallerie
    ("c_land", "c_save", ""), ("c_land", "c_hall", ""),
    ("c_save", "c_quartz", ""), ("c_hall", "c_quartz", ""),
    ("c_hall", "c_flamme", "CB"), ("c_quartz", "c_bulles", "MB"),
    ("c_bulles", "c_liaison", ""), ("c_bulles", "c_flamme", ""),
    ("c_flamme", "c_arche", ""), ("c_arche", "c_boss", "CB+MS"),
    ("c_boss", "c_sortie", "BOSS"), ("c_sortie", "c_four", "MS"),
    ("c_four", "c_porte", ""), ("c_liaison", "m_bord", "MB"),
    ("c_sud", "c_porte", ""), ("c_sud", "f_sud", ""),

    # Marais
    ("m_bord", "m_racines", ""), ("m_racines", "m_spores", "BM"),
    ("m_spores", "m_galerie", "BM"), ("m_galerie", "m_champi", "BM+MS"),
    ("m_champi", "m_carrefour", "BOSS"), ("m_carrefour", "m_hautes", ""),
    ("m_spores", "m_lianes", ""), ("m_lianes", "m_hautes", "HJ"),
    ("m_hautes", "m_serre", ""), ("m_serre", "m_nord", "SP"),
    ("m_spores", "m_seve", ""), ("m_seve", "m_puits", ""),
    ("m_puits", "m_save", ""), ("m_save", "m_hall", ""),
    ("m_hall", "m_lianes", ""), ("m_hall", "m_serre", ""),
    ("m_nord", "v_pied", "HJ"),

    # Fournaise
    ("c_porte", "f_entree", ""), ("f_entree", "f_vestiaire", ""),
    ("f_vestiaire", "f_incandescent", "VS"),
    ("f_incandescent", "f_forge", ""), ("f_forge", "f_piste", "BO"),
    ("f_piste", "f_scories", "BO"), ("f_scories", "f_decharges", "SA"),
    ("f_decharges", "f_four", "PB"), ("f_four", "f_save", "BOSS"),
    ("f_save", "f_montee", ""), ("f_montee", "f_cheminee", ""),
    ("f_cheminee", "f_reserve", ""), ("f_cheminee", "f_haut", ""),
    ("f_haut", "v_couloir", ""),
    ("f_piste", "f_est", ""), ("f_est", "f_seuil", ""),
    ("f_seuil", "a_rivage", ""), ("f_sud", "f_soupape", ""),
    ("f_soupape", "a_faille", "GS"),

    # Abysses
    ("a_rivage", "a_ecueils", ""), ("a_ecueils", "a_save", ""),
    ("a_ecueils", "a_canyon", "GS"), ("a_canyon", "a_glace", ""),
    ("a_glace", "a_engloutie", "IC"), ("a_engloutie", "a_est", "PL"),
    ("a_est", "a_tresor", "PL"), ("a_canyon", "a_sirene", "WV+GS"),
    ("a_sirene", "a_remontee", "BOSS"), ("a_remontee", "a_monte", ""),
    ("a_monte", "a_pont", "GR"), ("a_pont", "a_coffre", ""),
    ("a_coffre", "n_acces", ""), ("a_faille", "a_rivage", "GS"),

    # Cathédrale
    ("v_pied", "v_vitraux", ""), ("v_vitraux", "v_spectral", "WV"),
    ("v_spectral", "v_cloitre", "WV"), ("v_cloitre", "v_echos", "GR"),
    ("v_echos", "v_save", ""), ("v_save", "v_fleche", "GR+SB"),
    ("v_fleche", "v_biblio", "SJ"), ("v_cloitre", "v_fleche", "GR+SB"),
    ("v_pied", "v_nef", ""), ("v_nef", "v_autel", "WV+SM"),
    ("v_autel", "v_sanctum", "BOSS"), ("v_sanctum", "v_porte", ""),
    ("v_porte", "v_escalier", "5 TIRS+SM"), ("v_escalier", "v_haut", ""),
    ("v_haut", "o_avant", ""), ("v_basse", "v_nef", ""),
    ("v_jonction", "v_basse", ""), ("v_jonction", "v_pont", "IC"),
    ("v_pont", "v_couloir", ""), ("v_basse", "v_jonction", ""),

    # Nécropole
    ("a_pont", "n_acces", ""), ("n_acces", "n_escalier", ""),
    ("n_escalier", "n_darse", ""), ("n_darse", "n_tour", "GR"),
    ("n_tour", "n_gardiens", ""), ("n_gardiens", "n_save", "BOSS"),
    ("n_save", "n_labo", ""), ("n_darse", "n_obs", ""),
    ("n_obs", "n_passerelle", "XR+SJ"), ("n_passerelle", "n_couloir", ""),
    ("n_couloir", "n_pont", ""), ("n_pont", "o_pont", ""),

    # Noyau
    ("o_avant", "o_save", ""), ("o_save", "o_portique", ""),
    ("o_portique", "o_cercle", ""), ("o_cercle", "o_garde", "SA+PL+SM"),
    ("o_garde", "o_coeur", "BOSS"), ("o_coeur", "o_est", "5 TIRS+ET"),
    ("o_est", "o_jonction", ""), ("o_jonction", "o_pont", ""),
    ("o_cercle", "o_escalier", ""),

    # Nexus
    ("o_escalier", "x_faille", "XR"), ("x_faille", "x_miroir", ""),
    ("x_faille", "x_archives", ""),
]

# ---------------------------------------------------------------------------
# Mise en page
# ---------------------------------------------------------------------------

CELL_W, CELL_H = 90, 64
ROOM_W, ROOM_H = 78, 50
ORIGIN_X, ORIGIN_Y = 300, 132
ZONE_PAD = 24

MIN_X = min(r[2] for r in ROOMS)
MAX_X = max(r[2] for r in ROOMS)
MIN_Y = min(r[3] for r in ROOMS)
MAX_Y = max(r[3] for r in ROOMS)

WIDTH = ORIGIN_X + (MAX_X - MIN_X + 1) * CELL_W + 70
MAP_BOTTOM = ORIGIN_Y + (MAX_Y - MIN_Y + 1) * CELL_H + 40
LEGEND_TOP = MAP_BOTTOM + 20
HEIGHT = LEGEND_TOP + 470

ROOM_BY_ID = {r[0]: r for r in ROOMS}


def cx(x: int) -> float:
    return ORIGIN_X + (x - MIN_X + 0.5) * CELL_W


def cy(y: int) -> float:
    return ORIGIN_Y + (y - MIN_Y + 0.5) * CELL_H


def zone_bounds(zone: str):
    rooms = [r for r in ROOMS if r[1] == zone]
    xs = [r[2] for r in rooms]
    ys = [r[3] for r in rooms]
    return (
        cx(min(xs)) - ROOM_W / 2 - ZONE_PAD,
        cy(min(ys)) - ROOM_H / 2 - ZONE_PAD - 16,
        cx(max(xs)) - cx(min(xs)) + ROOM_W + 2 * ZONE_PAD,
        cy(max(ys)) - cy(min(ys)) + ROOM_H + 2 * ZONE_PAD + 16,
    )


def gate_color(gate: str) -> str:
    if gate.startswith("BOSS"):
        return "#FF9AAE"
    code = gate.split("+")[0].split(" ")[0]
    return ABILITIES.get(code, ("", "#C9D4E5"))[1]


def item_color(code: str) -> str:
    return ABILITIES.get(code, ("", "#FFFFFF"))[1]


# ---------------------------------------------------------------------------
# SVG
# ---------------------------------------------------------------------------

def svg() -> str:
    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{WIDTH}" height="{HEIGHT}" '
        f'viewBox="0 0 {WIDTH} {HEIGHT}" font-family="DejaVu Sans, sans-serif">',
        '<rect width="100%" height="100%" fill="#0D1119"/>',
        f'<text x="60" y="62" fill="#F2F6FF" font-size="34" font-weight="bold">'
        'MAGEOID — LAYOUT DE MAP</text>',
        f'<text x="60" y="92" fill="#8C9BB4" font-size="16">'
        '8 zones · 5 sorts de tir · 14 capacités · 4 bosses + boss final · '
        'chaque capacité est une clé</text>',
    ]

    # quadrillage discret
    for gx in range(MIN_X, MAX_X + 1):
        x = ORIGIN_X + (gx - MIN_X) * CELL_W
        out.append(f'<line x1="{x}" y1="{ORIGIN_Y}" x2="{x}" y2="{MAP_BOTTOM}" '
                   'stroke="#1B2330" stroke-width="1"/>')
    for gy in range(MIN_Y, MAX_Y + 1):
        y = ORIGIN_Y + (gy - MIN_Y) * CELL_H
        out.append(f'<line x1="{ORIGIN_X}" y1="{y}" x2="{WIDTH - 70}" y2="{y}" '
                   'stroke="#1B2330" stroke-width="1"/>')

    # zones
    out.append('<g id="zones">')
    for zid, z in ZONES.items():
        x, y, w, h = zone_bounds(zid)
        out.append(
            f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="26" '
            f'fill="{z["color"]}" fill-opacity="0.075" stroke="{z["color"]}" '
            'stroke-opacity="0.75" stroke-width="2.5"/>'
        )
        out.append(
            f'<text x="{x + 16:.1f}" y="{y + 24:.1f}" fill="{z["color"]}" '
            f'font-size="15" font-weight="bold">{html.escape(z["name"].upper())}</text>'
        )
        out.append(
            f'<text x="{x + w - 14:.1f}" y="{y + 24:.1f}" fill="{z["color"]}" '
            f'font-size="11" text-anchor="end" opacity="0.8">'
            f'{html.escape(z["tag"])}</text>'
        )
    out.append('</g>')

    # liens
    out.append('<g id="links">')
    for a, b, gate in EDGES:
        ra, rb = ROOM_BY_ID[a], ROOM_BY_ID[b]
        x1, y1, x2, y2 = cx(ra[2]), cy(ra[3]), cx(rb[2]), cy(rb[3])
        color = gate_color(gate) if gate else "#3B495E"
        width = 2.6 if gate else 2.0
        dash = '' if gate else ' stroke-dasharray="5 5"'
        out.append(
            f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" '
            f'stroke="{color}" stroke-width="{width}"{dash} opacity="0.9"/>'
        )
        if gate:
            mx, my = (x1 + x2) / 2, (y1 + y2) / 2
            label = html.escape(gate)
            tw = max(30, len(gate) * 7 + 12)
            out.append(
                f'<rect x="{mx - tw/2:.1f}" y="{my - 10:.1f}" width="{tw:.1f}" '
                f'height="20" rx="10" fill="#0D1119" stroke="{color}" '
                'stroke-width="1.4"/>'
            )
            out.append(
                f'<text x="{mx:.1f}" y="{my + 4:.1f}" fill="{color}" font-size="10" '
                f'font-weight="bold" text-anchor="middle">{label}</text>'
            )
    out.append('</g>')

    # salles
    out.append('<g id="rooms">')
    for rid, zid, gx, gy, label, item, kind in ROOMS:
        color = ZONES[zid]["color"]
        x, y = cx(gx) - ROOM_W / 2, cy(gy) - ROOM_H / 2
        fill = color if kind in ("boss", "start", "hub") else "#141A25"
        opacity = 0.32 if kind in ("boss", "start", "hub") else 0.96
        stroke_w = 2.4 if kind in ("boss", "start", "hub") else 1.4
        out.append(
            f'<rect x="{x:.1f}" y="{y:.1f}" width="{ROOM_W}" height="{ROOM_H}" rx="9" '
            f'fill="{fill}" fill-opacity="{opacity}" stroke="{color}" '
            f'stroke-width="{stroke_w}"/>'
        )
        short = label if len(label) <= 14 else label[:13] + "…"
        text_color = "#FFFFFF" if kind in ("boss", "start", "hub") else "#D6E0F0"
        out.append(
            f'<text x="{cx(gx):.1f}" y="{cy(gy) - 2:.1f}" fill="{text_color}" '
            f'font-size="9.5" text-anchor="middle">{html.escape(short)}</text>'
        )
        if item:
            out.append(
                f'<circle cx="{cx(gx) + ROOM_W/2 - 12:.1f}" '
                f'cy="{cy(gy) - ROOM_H/2 + 11:.1f}" r="10" fill="#0D1119" '
                f'stroke="{item_color(item)}" stroke-width="1.7"/>'
            )
            out.append(
                f'<text x="{cx(gx) + ROOM_W/2 - 12:.1f}" '
                f'y="{cy(gy) - ROOM_H/2 + 14:.1f}" fill="{item_color(item)}" '
                f'font-size="8.5" font-weight="bold" text-anchor="middle">{item}</text>'
            )
        if kind == "save":
            out.append(
                f'<text x="{cx(gx) - ROOM_W/2 + 9:.1f}" '
                f'y="{cy(gy) + ROOM_H/2 - 8:.1f}" fill="#9BE7C4" '
                'font-size="11" font-weight="bold">⌂</text>'
            )
        if kind == "boss":
            out.append(
                f'<text x="{cx(gx):.1f}" y="{cy(gy) + 14:.1f}" fill="#FFC9C9" '
                'font-size="11" font-weight="bold" text-anchor="middle">★ BOSS</text>'
            )
    out.append('</g>')

    # légende
    out.append('<g id="legend">')
    out.append(f'<line x1="60" y1="{LEGEND_TOP}" x2="{WIDTH - 60}" '
               f'y2="{LEGEND_TOP}" stroke="#263247" stroke-width="2"/>')
    out.append(f'<text x="60" y="{LEGEND_TOP + 36}" fill="#F2F6FF" font-size="18" '
               'font-weight="bold">LÉGENDE — ZONES</text>')
    for i, (zid, z) in enumerate(ZONES.items()):
        col = i % 2
        row = i // 2
        x = 60 + col * 560
        y = LEGEND_TOP + 64 + row * 42
        out.append(
            f'<rect x="{x}" y="{y - 14}" width="26" height="26" rx="6" '
            f'fill="{z["color"]}" fill-opacity="0.25" stroke="{z["color"]}" '
            'stroke-width="2"/>'
        )
        out.append(f'<text x="{x + 40}" y="{y + 4}" fill="#E5ECF8" font-size="14">'
                   f'{html.escape(z["name"])}</text>')
        out.append(f'<text x="{x + 40}" y="{y + 20}" fill="#7E8CA3" font-size="11">'
                   f'{html.escape(z["role"])}</text>')

    lx = 1180
    out.append(f'<text x="{lx}" y="{LEGEND_TOP + 36}" fill="#F2F6FF" font-size="18" '
               'font-weight="bold">LÉGENDE — CAPACITÉS</text>')
    items = list(ABILITIES.items())
    for i, (code, (name, color)) in enumerate(items):
        col = i // 12
        row = i % 12
        x = lx + col * 300
        y = LEGEND_TOP + 66 + row * 34
        out.append(f'<text x="{x}" y="{y}" fill="{color}" font-size="13" '
                   f'font-weight="bold">{code}</text>')
        out.append(f'<text x="{x + 42}" y="{y}" fill="#C3CFE0" font-size="12">'
                   f'{html.escape(name)}</text>')
    out.append('</g>')
    out.append('</svg>')
    return "\n".join(out)


# ---------------------------------------------------------------------------
# PNG (aperçu raster)
# ---------------------------------------------------------------------------

FONT_REG = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FONT_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def font(size: int, bold: bool = False):
    return ImageFont.truetype(FONT_BOLD if bold else FONT_REG, size)


def rgba(hex_color: str, alpha: int):
    h = hex_color.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)


def png(path: str):
    img = Image.new("RGBA", (WIDTH, HEIGHT), (13, 17, 25, 255))
    d = ImageDraw.Draw(img, "RGBA")

    d.text((60, 46), "MAGEOID — LAYOUT DE MAP", font=font(34, True),
           fill=(242, 246, 255, 255))
    d.text((60, 88),
           "8 zones · 5 sorts de tir · 14 capacites · 4 bosses + boss final · "
           "chaque capacite est une cle",
           font=font(16), fill=(140, 155, 180, 255))

    for gx in range(MIN_X, MAX_X + 1):
        x = ORIGIN_X + (gx - MIN_X) * CELL_W
        d.line((x, ORIGIN_Y, x, MAP_BOTTOM), fill=(27, 35, 48, 255))
    for gy in range(MIN_Y, MAX_Y + 1):
        y = ORIGIN_Y + (gy - MIN_Y) * CELL_H
        d.line((ORIGIN_X, y, WIDTH - 70, y), fill=(27, 35, 48, 255))

    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay, "RGBA")
    for zid, z in ZONES.items():
        x, y, w, h = zone_bounds(zid)
        od.rounded_rectangle((x, y, x + w, y + h), radius=26,
                             fill=rgba(z["color"], 20),
                             outline=rgba(z["color"], 190), width=3)
    img = Image.alpha_composite(img, overlay)
    d = ImageDraw.Draw(img, "RGBA")
    for zid, z in ZONES.items():
        x, y, w, h = zone_bounds(zid)
        d.text((x + 16, y + 8), z["name"].upper(), font=font(15, True),
               fill=rgba(z["color"], 255))
        tag = z["tag"]
        tw = d.textlength(tag, font=font(11))
        d.text((x + w - 14 - tw, y + 10), tag, font=font(11),
               fill=rgba(z["color"], 210))

    for a, b, gate in EDGES:
        ra, rb = ROOM_BY_ID[a], ROOM_BY_ID[b]
        x1, y1, x2, y2 = cx(ra[2]), cy(ra[3]), cx(rb[2]), cy(rb[3])
        color = gate_color(gate) if gate else "#3B495E"
        d.line((x1, y1, x2, y2), fill=rgba(color, 230 if gate else 150), width=3)
        if gate:
            mx, my = (x1 + x2) / 2, (y1 + y2) / 2
            tw = d.textlength(gate, font=font(10, True)) + 14
            d.rounded_rectangle((mx - tw / 2, my - 11, mx + tw / 2, my + 11),
                                radius=10, fill=(13, 17, 25, 255),
                                outline=rgba(color, 255), width=2)
            tw2 = d.textlength(gate, font=font(10, True))
            d.text((mx - tw2 / 2, my - 7), gate, font=font(10, True),
                   fill=rgba(color, 255))

    for rid, zid, gx, gy, label, item, kind in ROOMS:
        color = ZONES[zid]["color"]
        x, y = cx(gx) - ROOM_W / 2, cy(gy) - ROOM_H / 2
        special = kind in ("boss", "start", "hub")
        if special:
            d.rounded_rectangle((x, y, x + ROOM_W, y + ROOM_H), radius=9,
                                fill=rgba(color, 85), outline=rgba(color, 255), width=3)
        else:
            d.rounded_rectangle((x, y, x + ROOM_W, y + ROOM_H), radius=9,
                                fill=(20, 26, 37, 245), outline=rgba(color, 255), width=2)
        short = label if len(label) <= 14 else label[:13] + "…"
        tw = d.textlength(short, font=font(10))
        tc = (255, 255, 255, 255) if special else (214, 224, 240, 255)
        d.text((cx(gx) - tw / 2, cy(gy) - 13), short, font=font(10), fill=tc)
        if item:
            ix, iy = cx(gx) + ROOM_W / 2 - 12, cy(gy) - ROOM_H / 2 + 11
            d.ellipse((ix - 10, iy - 10, ix + 10, iy + 10),
                      fill=(13, 17, 25, 255), outline=rgba(item_color(item), 255), width=2)
            tw2 = d.textlength(item, font=font(9, True))
            d.text((ix - tw2 / 2, iy - 6), item, font=font(9, True),
                   fill=rgba(item_color(item), 255))
        if kind == "save":
            d.text((cx(gx) - ROOM_W / 2 + 9, cy(gy) + ROOM_H / 2 - 17), "S",
                   font=font(12, True), fill=(155, 231, 196, 255))
        if kind == "boss":
            tw3 = d.textlength("★ BOSS", font=font(11, True))
            d.text((cx(gx) - tw3 / 2, cy(gy) + 2), "★ BOSS", font=font(11, True),
                   fill=(255, 201, 201, 255))

    d.line((60, LEGEND_TOP, WIDTH - 60, LEGEND_TOP), fill=(38, 50, 71, 255), width=2)
    d.text((60, LEGEND_TOP + 18), "LÉGENDE — ZONES", font=font(18, True),
           fill=(242, 246, 255, 255))
    for i, (zid, z) in enumerate(ZONES.items()):
        col, row = i % 2, i // 2
        x = 60 + col * 560
        y = LEGEND_TOP + 52 + row * 42
        d.rounded_rectangle((x, y, x + 26, y + 26), radius=6,
                            fill=rgba(z["color"], 65), outline=rgba(z["color"], 255), width=2)
        d.text((x + 40, y + 1), z["name"], font=font(14), fill=(229, 236, 248, 255))
        d.text((x + 40, y + 20), z["role"], font=font(11), fill=(126, 140, 163, 255))

    lx = 1180
    d.text((lx, LEGEND_TOP + 18), "LÉGENDE — CAPACITÉS", font=font(18, True),
           fill=(242, 246, 255, 255))
    for i, (code, (name, color)) in enumerate(ABILITIES.items()):
        col, row = i // 12, i % 12
        x = lx + col * 300
        y = LEGEND_TOP + 54 + row * 34
        d.text((x, y), code, font=font(13, True), fill=rgba(color, 255))
        d.text((x + 42, y), name, font=font(12), fill=(195, 207, 224, 255))

    img.convert("RGB").save(path, optimize=True)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    svg_path = os.path.join(OUT_DIR, "map_layout.svg")
    png_path = os.path.join(OUT_DIR, "map_layout.png")
    with open(svg_path, "w", encoding="utf-8") as f:
        f.write(svg())
    png(png_path)

    gated = defaultdict(int)
    for _, _, gate in EDGES:
        for code in gate.replace("BOSS", "").split("+"):
            if code.strip() in ABILITIES:
                gated[code.strip()] += 1
    print(f"SVG : {svg_path}")
    print(f"PNG : {png_path}")
    print(f"{len(ROOMS)} salles, {len(EDGES)} liaisons")
    print("Capacités non utilisées comme clé :",
          sorted(set(ABILITIES) - set(gated)) or "aucune")


if __name__ == "__main__":
    main()
