"""Génère les maquettes TaskProgress (SVG importables dans Figma) avec la palette choisie.

Usage : python generer_maquettes.py   ->  fichiers dans design/figma/
Chaque fichier SVG = un écran (largeur 360, unités dp Android). Glisser les fichiers dans Figma :
chaque SVG devient un frame avec des calques vectoriels et des textes modifiables.
"""
import os
import re
from xml.sax.saxutils import escape

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "figma")
ICONES_APP = os.path.join(ICI, "..", "mobile-kotlin", "app", "src", "main", "res", "drawable")

# ------------------------------------------------------------------ Palette (choisie par l'utilisatrice)
BRUME, AQUA, LAGON, OCEAN, ABYSSE = "#CEDDDE", "#9CD2D5", "#82CFD8", "#007FA9", "#00334A"
BLANC, FOND, TRAIT = "#FFFFFF", "#F3F7F7", "#DCE7E8"
TEXTE, TEXTE2 = "#12313F", "#5B7480"
ROUGE, ROUGE_BG, VERT, VERT_BG = "#D64545", "#FBEAEA", "#2E9E6B", "#E3F4EB"
OCEAN_BG, LAGON_BG = "#E0F0F6", "#E4F5F7"
POLICE = "IBM Plex Sans"
W = 360

STATUTS = {
    "todo": ("À faire", "#EAF0F1", "#4E6875"),
    "in_progress": ("En cours", OCEAN_BG, OCEAN),
    "pending_review": ("En validation", LAGON_BG, "#00687A"),
    "to_fix": ("À corriger", ROUGE_BG, ROUGE),
    "done": ("Terminée", VERT_BG, VERT),
}
PRIORITES = {"low": ("Basse", TEXTE2), "medium": ("Moyenne", TEXTE2), "high": ("Haute", OCEAN), "critical": ("Critique", ROUGE)}

# ------------------------------------------------------------------ Icônes : celles de l'application + quelques ajouts
ICONES = {}
for f in os.listdir(ICONES_APP):
    if f.startswith("ic_") and "launcher" not in f:
        m = re.search(r'pathData="([^"]+)"', open(os.path.join(ICONES_APP, f), encoding="utf-8").read())
        if m:
            ICONES[f[3:-4]] = m.group(1)
ICONES.update({
    "chevron": "M10,6L8.59,7.41 13.17,12l-4.58,4.59L10,18l6,-6z",
    "eye": "M12,4.5C7,4.5 2.73,7.61 1,12c1.73,4.39 6,7.5 11,7.5s9.27,-3.11 11,-7.5c-1.73,-4.39 -6,-7.5 -11,-7.5zM12,17c-2.76,0 -5,-2.24 -5,-5s2.24,-5 5,-5 5,2.24 5,5 -2.24,5 -5,5zM12,9c-1.66,0 -3,1.34 -3,3s1.34,3 3,3 3,-1.34 3,-3 -1.34,-3 -3,-3z",
    "history": "M13,3c-4.97,0 -9,4.03 -9,9H1l3.89,3.89 0.07,0.14L9,12H6c0,-3.87 3.13,-7 7,-7s7,3.13 7,7 -3.13,7 -7,7c-1.93,0 -3.68,-0.79 -4.94,-2.06l-1.42,1.42C8.27,19.99 10.51,21 13,21c4.97,0 9,-4.03 9,-9s-4.03,-9 -9,-9zM12,8v5l4.28,2.54 0.72,-1.21 -3.5,-2.08V8H12z",
    "expand": "M16.59,8.59L12,13.17 7.41,8.59 6,10l6,6 6,-6z",
    "more": "M12,8c1.1,0 2,-0.9 2,-2s-0.9,-2 -2,-2 -2,0.9 -2,2 0.9,2 2,2zM12,10c-1.1,0 -2,0.9 -2,2s0.9,2 2,2 2,-0.9 2,-2 -0.9,-2 -2,-2zM12,16c-1.1,0 -2,0.9 -2,2s0.9,2 2,2 2,-0.9 2,-2 -0.9,-2 -2,-2z",
    "flag": "M14.4,6L14,4H5v17h2v-7h5.6l0.4,2h7V6z",
})


class Ecran:
    """Accumule les éléments SVG d'un écran."""

    def __init__(self, nom, titre, hauteur=780, fond=FOND):
        self.nom, self.titre, self.h, self.el = nom, titre, hauteur, []
        self.rect(0, 0, W, hauteur, fond)

    # -------------------------------------------------------------- primitives
    def add(self, s):
        self.el.append(s)

    def rect(self, x, y, w, h, fill, r=0, stroke=None, sw=1, opacity=None, dash=None):
        a = f' rx="{r}"' if r else ""
        a += f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
        a += f' opacity="{opacity}"' if opacity is not None else ""
        a += f' stroke-dasharray="{dash}"' if dash else ""
        self.add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}"{a}/>')

    def texte(self, x, y, s, taille=14, poids=400, couleur=TEXTE, ancre="start", opacity=None, espacement=None):
        a = f' text-anchor="{ancre}"' if ancre != "start" else ""
        a += f' opacity="{opacity}"' if opacity is not None else ""
        a += f' letter-spacing="{espacement}"' if espacement else ""
        self.add(f'<text x="{x}" y="{y}" font-family="{POLICE}" font-size="{taille}" font-weight="{poids}" fill="{couleur}"{a}>{escape(s)}</text>')

    def icone(self, nom, x, y, taille=24, couleur=TEXTE):
        s = taille / 24
        self.add(f'<path transform="translate({x} {y}) scale({s:.4f})" d="{ICONES[nom]}" fill="{couleur}"/>')

    def cercle(self, cx, cy, r, fill, stroke=None, sw=1):
        a = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
        self.add(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}"{a}/>')

    def ligne(self, x1, y1, x2, y2, couleur=TRAIT, sw=1):
        self.add(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{couleur}" stroke-width="{sw}"/>')

    # -------------------------------------------------------------- composants
    def barre_etat(self, sombre=False):
        c = BLANC if sombre else TEXTE
        self.texte(20, 19, "9:41", 13, 600, c)
        for i, hh in enumerate((5, 8, 11)):
            self.rect(300 + i * 5, 17 - hh, 3, hh, c, 1)
        self.rect(320, 8, 22, 11, "none", 3, c, 1.4)
        self.rect(322, 10, 15, 7, c, 1.5)

    def barre_haut(self, titre, retour=False, actions=(), y=28):
        self.rect(0, 0, W, y + 56, BLANC)
        self.barre_etat()
        x = 16
        if retour:
            self.icone("arrow_back", 16, y + 16, 24, TEXTE)
            x = 56
        self.texte(x, y + 35, titre, 20, 600, TEXTE)
        ax = W - 16 - 24
        for a in reversed(actions):
            if a == "bell":
                self.icone("notifications", ax, y + 16, 24, TEXTE)
                self.cercle(ax + 19, y + 19, 7, ROUGE)
                self.texte(ax + 19, y + 22.5, "3", 9, 600, BLANC, "middle")
            else:
                self.icone(a, ax, y + 16, 24, TEXTE)
            ax -= 40
        self.ligne(0, y + 56, W, y + 56)

    def nav_bas(self, role, actif):
        y = self.h - 72
        self.rect(0, y, W, 72, BLANC)
        self.ligne(0, y, W, y)
        onglets = ([("dashboard", "Accueil"), ("folder", "Projets"), ("list", "Tâches"), ("fact_check", "Validation"), ("group", "Équipe")]
                   if role == "manager" else
                   [("dashboard", "Accueil"), ("folder", "Projets"), ("list", "Mes tâches"), ("notifications", "Alertes"), ("person", "Profil")])
        lw = W / 5
        for i, (ic, lab) in enumerate(onglets):
            cx = lw * i + lw / 2
            on = i == actif
            if on:
                self.rect(cx - 28, y + 10, 56, 30, LAGON_BG, 15)
            self.icone(ic, cx - 12, y + 13, 24, ABYSSE if on else TEXTE2)
            self.texte(cx, y + 57, lab, 11.5, 600 if on else 500, ABYSSE if on else TEXTE2, "middle")
            if role != "manager" and ic == "notifications":
                self.cercle(cx + 12, y + 14, 8, ROUGE)
                self.texte(cx + 12, y + 17.5, "3", 9.5, 600, BLANC, "middle")
        self.rect(W / 2 - 54, self.h - 8, 108, 4, TEXTE, 2, opacity=0.25)

    def carte(self, x, y, w, h, fill=BLANC, r=16):
        self.rect(x, y, w, h, fill, r, TRAIT)

    def puce(self, x, y, label, bg, fg, taille=12, h=24, poids=600):
        w = len(label) * taille * 0.56 + 20
        self.rect(x, y, w, h, bg, h / 2)
        self.texte(x + w / 2, y + h / 2 + taille * 0.36, label, taille, poids, fg, "middle")
        return w

    def statut(self, x, y, code):
        lab, bg, fg = STATUTS[code]
        w = len(lab) * 12 * 0.56 + 26
        self.rect(x, y, w, 24, bg, 12)
        self.cercle(x + 11, y + 12, 3.5, fg)
        self.texte(x + 19, y + 16.5, lab, 12, 600, fg)
        return w

    def priorite(self, x, y, code):
        lab, c = PRIORITES[code]
        self.icone("flag", x, y - 12, 15, c)
        self.texte(x + 18, y, lab, 12.5, 500, c)

    def progression(self, x, y, w, valeur, couleur=OCEAN, h=6, fond="#E3ECED"):
        self.rect(x, y, w, h, fond, h / 2)
        if valeur:
            self.rect(x, y, max(h, w * valeur / 100), h, couleur, h / 2)

    def anneau(self, cx, cy, r, valeur, couleur=LAGON, fond="#FFFFFF", sw=10, opacity_fond=0.18):
        import math
        self.add(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{fond}" stroke-opacity="{opacity_fond}" stroke-width="{sw}"/>')
        a = 2 * math.pi * valeur / 100 - math.pi / 2
        x2, y2 = cx + r * math.cos(a), cy + r * math.sin(a)
        grand = 1 if valeur > 50 else 0
        self.add(f'<path d="M{cx},{cy - r} A{r},{r} 0 {grand} 1 {x2:.2f},{y2:.2f}" fill="none" stroke="{couleur}" stroke-width="{sw}" stroke-linecap="round"/>')

    def champ(self, x, y, w, label, valeur="", icone=None, h=56, aide=None, erreur=None, multi=False):
        bord = ROUGE if erreur else TRAIT
        self.rect(x, y, w, h, BLANC, 12, bord, 1.2)
        self.texte(x + 14, y + 20, label, 11.5, 500, ROUGE if erreur else TEXTE2)
        self.texte(x + 14, y + 41, valeur, 15, 400, TEXTE if valeur else TEXTE2)
        if icone:
            self.icone(icone, x + w - 36, y + h / 2 - 11, 22, TEXTE2)
        if aide or erreur:
            self.texte(x + 4, y + h + 17, erreur or aide, 11.5, 400, ROUGE if erreur else TEXTE2)

    def bouton(self, x, y, w, label, genre="plein", icone=None, h=52, couleur=OCEAN):
        if genre == "plein":
            self.rect(x, y, w, h, couleur, 14)
            fg = BLANC
        elif genre == "contour":
            self.rect(x, y, w, h, BLANC, 14, TRAIT, 1.4)
            fg = couleur
        else:
            fg = couleur
        tw = len(label) * 15 * 0.55
        tx = x + w / 2 + (14 if icone else 0)
        if icone:
            self.icone(icone, tx - tw / 2 - 30, y + h / 2 - 11, 22, fg)
        self.texte(tx, y + h / 2 + 5.5, label, 15, 600, fg, "middle")

    def avatar(self, cx, cy, r, initiales, bg=AQUA, fg=ABYSSE):
        self.cercle(cx, cy, r, bg)
        self.texte(cx, cy + r * 0.36, initiales, r * 0.85, 600, fg, "middle")

    def section(self, x, y, titre, lien=None):
        self.texte(x, y, titre, 16, 600, TEXTE)
        if lien:
            self.texte(W - 16, y, lien, 13, 600, OCEAN, "end")

    def fab(self, icone="add"):
        self.rect(W - 76, self.h - 72 - 76, 56, 56, OCEAN, 18)
        self.icone(icone, W - 76 + 16, self.h - 72 - 76 + 16, 24, BLANC)

    def svg(self):
        corps = "\n  ".join(self.el)
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{self.h}" viewBox="0 0 {W} {self.h}">\n'
                f'  <title>{escape(self.titre)}</title>\n  {corps}\n</svg>\n')


ECRANS = []


def ecran(nom, titre, hauteur=780, fond=FOND):
    e = Ecran(nom, titre, hauteur, fond)
    ECRANS.append(e)
    return e


# ================================================================== 00 — Design system
def design_system():
    e = Ecran("00_design_system", "Design system", 1180, BLANC)
    e.texte(24, 48, "TaskProgress — Design system", 22, 600, TEXTE)
    e.texte(24, 72, "Palette « Nature · Bleu » + blanc ; rouge et vert réservés aux états.", 13, 400, TEXTE2)
    couleurs = [("Brume", BRUME, "Fonds légers"), ("Aqua", AQUA, "Avatars, accents"), ("Lagon", LAGON, "Graphiques, sélection"),
                ("Océan", OCEAN, "Couleur principale"), ("Abysse", ABYSSE, "En-têtes, titres")]
    for i, (n, c, u) in enumerate(couleurs):
        x = 24 + i * 64
        e.rect(x, 96, 56, 72, c, 12, TRAIT if c in (BRUME,) else None)
        e.texte(x, 186, n, 12, 600, TEXTE)
        e.texte(x, 201, c, 10.5, 400, TEXTE2)
    for i, (n, _, u) in enumerate(couleurs):
        e.texte(24 + (i % 2) * 160, 222 + (i // 2) * 15, f"{n} : {u}", 10.5, 400, TEXTE2)
    e.texte(24, 280, "États", 15, 600, TEXTE)
    x = 24
    for i, code in enumerate(STATUTS):
        w = e.statut(x, 296 + (i // 3) * 34, code)
        x = 24 if i % 3 == 2 else x + w + 8
    e.rect(24, 376, 150, 40, VERT_BG, 10); e.texte(40, 401, "Succès #2E9E6B", 12, 600, VERT)
    e.rect(186, 376, 150, 40, ROUGE_BG, 10); e.texte(202, 401, "Erreur #D64545", 12, 600, ROUGE)
    e.texte(24, 452, "Typographie — IBM Plex Sans", 15, 600, TEXTE)
    for i, (lab, t, p) in enumerate([("Titre écran 24 / 600", 24, 600), ("Titre carte 16 / 600", 16, 600),
                                      ("Texte 14 / 400", 14, 400), ("Légende 12 / 500", 12, 500)]):
        e.texte(24, 486 + i * 34, lab, t, p, TEXTE)
    e.texte(24, 640, "Composants", 15, 600, TEXTE)
    e.bouton(24, 656, 150, "Principal")
    e.bouton(186, 656, 150, "Secondaire", "contour")
    e.champ(24, 726, 312, "Adresse e-mail", "yassine.trabelsi@…")
    e.champ(24, 796, 312, "Mot de passe", "", "eye", erreur="Le mot de passe est obligatoire.")
    e.carte(24, 890, 312, 92)
    e.texte(40, 918, "Carte", 16, 600, TEXTE)
    e.texte(40, 940, "Fond blanc, bord 1 px #DCE7E8, rayon 16", 12.5, 400, TEXTE2)
    e.progression(40, 958, 230, 60)
    e.texte(318, 964, "60 %", 12.5, 600, TEXTE, "end")
    e.texte(24, 1018, "Rayons : boutons et champs 12–14 · cartes 16 · puces 12", 12, 400, TEXTE2)
    e.texte(24, 1038, "Espacements : marges 16 · entre cartes 12 · sections 24", 12, 400, TEXTE2)
    e.texte(24, 1058, "Fond d'écran #F3F7F7 · traits #DCE7E8 · texte #12313F / #5B7480", 12, 400, TEXTE2)
    e.anneau(280, 1110, 30, 60, OCEAN, ABYSSE, 8, 0.12)
    e.texte(280, 1115, "60 %", 13, 600, TEXTE, "middle")
    e.texte(24, 1115, "Anneau d'avancement (tableaux de bord)", 12, 400, TEXTE2)
    ECRANS.insert(0, e)


# ================================================================== 01 — Splash
def splash():
    e = ecran("01_splash", "Splash", 780, ABYSSE)
    e.barre_etat(True)
    e.rect(W / 2 - 40, 300, 80, 80, OCEAN, 24)
    e.icone("check_circle", W / 2 - 22, 318, 44, BLANC)
    e.texte(W / 2, 420, "TaskProgress", 28, 600, BLANC, "middle")
    e.texte(W / 2, 446, "Vos projets, vos tâches, en temps réel", 14, 400, AQUA, "middle")
    e.add(f'<circle cx="{W/2}" cy="640" r="14" fill="none" stroke="{BLANC}" stroke-opacity="0.2" stroke-width="3"/>')
    e.add(f'<path d="M{W/2},626 A14,14 0 0 1 {W/2+14},640" fill="none" stroke="{LAGON}" stroke-width="3" stroke-linecap="round"/>')


# ================================================================== 02 — Connexion
def connexion():
    e = ecran("02_connexion", "Connexion", 780, ABYSSE)
    e.barre_etat(True)
    e.rect(24, 72, 52, 52, OCEAN, 16)
    e.icone("check_circle", 37, 85, 26, BLANC)
    e.texte(24, 164, "Bon retour", 28, 600, BLANC)
    e.texte(24, 190, "Connectez-vous avec votre adresse professionnelle.", 14, 400, AQUA)
    e.rect(0, 230, W, 560, BLANC, 28)
    e.texte(24, 276, "Connexion", 20, 600, TEXTE)
    e.champ(24, 296, 312, "Adresse e-mail", "yassine.trabelsi@taskprogress.test")
    e.champ(24, 368, 312, "Mot de passe", "••••••••••", "eye")
    e.rect(24, 444, 20, 20, OCEAN, 5); e.icone("check", 26, 446, 16, BLANC)
    e.texte(54, 459, "Se souvenir de mon e-mail", 14, 400, TEXTE)
    e.bouton(24, 490, 312, "Se connecter")
    e.ligne(24, 580, 336, 580)
    e.icone("settings", 24, 600, 18, TEXTE2)
    e.texte(48, 614, "Serveur : 10.0.2.2:8000", 13, 400, TEXTE2)
    e.texte(336, 614, "Modifier", 13, 600, OCEAN, "end")


# ================================================================== 03 — Tableau de bord manager
def dashboard_manager():
    e = ecran("03_dashboard_manager", "Tableau de bord — manager", 1290)
    e.rect(0, 0, W, 250, ABYSSE)
    e.barre_etat(True)
    e.texte(16, 70, "Lundi 30 novembre", 13, 400, AQUA)
    e.texte(16, 98, "Bonjour, Sami", 24, 600, BLANC)
    e.icone("notifications", 276, 74, 24, BLANC); e.cercle(295, 77, 7, ROUGE); e.texte(295, 80.5, "6", 9, 600, BLANC, "middle")
    e.avatar(328, 86, 18, "SB", AQUA)
    # Carte avancement global
    e.rect(16, 124, 328, 108, "#0A4560", 18)
    e.anneau(70, 178, 34, 60, LAGON, BLANC, 9)
    e.texte(70, 184, "60 %", 16, 600, BLANC, "middle")
    e.texte(122, 160, "Avancement global", 15, 600, BLANC)
    e.texte(122, 182, "3 projets actifs · 10 tâches", 13, 400, AQUA)
    e.texte(122, 204, "2 en retard · 1 livrable à valider", 13, 400, AQUA)
    # Indicateurs 3 x 2
    stats = [("3", "Projets actifs", TEXTE), ("10", "Tâches", TEXTE), ("3", "Terminées", VERT),
             ("4", "En cours", OCEAN), ("2", "En retard", ROUGE), ("1", "À valider", "#00687A")]
    for i, (v, lab, c) in enumerate(stats):
        x, y = 16 + (i % 3) * 112, 264 + (i // 3) * 84
        e.carte(x, y, 104, 74, r=14)
        e.texte(x + 14, y + 34, v, 24, 600, c)
        e.texte(x + 14, y + 57, lab, 12, 500, TEXTE2)
    # Répartition
    y = 456
    e.section(16, y, "Répartition par statut")
    e.carte(16, y + 14, 328, 196)
    parts = [("todo", 2), ("in_progress", 3), ("pending_review", 1), ("to_fix", 1), ("done", 3)]
    x = 32
    for code, n in parts:
        w = 296 * n / 10
        e.rect(x, y + 34, w - 2, 12, STATUTS[code][2], 3)
        x += w
    for i, (code, n) in enumerate(parts):
        yy = y + 74 + i * 26
        e.rect(32, yy - 10, 10, 10, STATUTS[code][2], 3)
        e.texte(52, yy, STATUTS[code][0], 13.5, 400, TEXTE)
        e.texte(280, yy, str(n), 13.5, 600, TEXTE, "end")
        e.texte(328, yy, f"{n * 10} %", 13, 400, TEXTE2, "end")
    # Avancement par projet
    y = 694
    e.section(16, y, "Avancement par projet", "Tout voir")
    projets = [("Refonte du portail client", 64, "1/5 tâches · 1 en retard"), ("Application de suivi logistique", 44, "1/4 tâches · 1 en retard"),
               ("Portail fournisseurs", 100, "1/1 tâche terminée")]
    for i, (n, v, m) in enumerate(projets):
        yy = y + 16 + i * 84
        e.carte(16, yy, 328, 74, r=14)
        e.texte(32, yy + 26, n, 14.5, 600, TEXTE)
        e.texte(328, yy + 26, f"{v} %", 14, 600, VERT if v == 100 else OCEAN, "end")
        e.progression(32, yy + 38, 296, v, VERT if v == 100 else OCEAN)
        e.texte(32, yy + 62, m, 12, 400, ROUGE if "retard" in m else TEXTE2)
    # Charge par employé
    y = 980
    e.section(16, y, "Charge par employé")
    e.carte(16, y + 14, 328, 196)
    gens = [("YT", "Yassine Trabelsi", 3, 2), ("KH", "Karim Haddad", 2, 0), ("AG", "Amira Gharbi", 1, 0), ("NJ", "Nour Jebali", 1, 0)]
    for i, (ini, n, o, r) in enumerate(gens):
        yy = y + 50 + i * 44
        e.avatar(44, yy, 15, ini, [AQUA, LAGON, BRUME, AQUA][i])
        e.texte(70, yy - 2, n, 14, 500, TEXTE)
        e.progression(70, yy + 8, 180, o * 30, LAGON)
        e.texte(328, yy + 2, f"{o} ouverte(s)", 12.5, 500, TEXTE2, "end")
        if r:
            e.texte(328, yy + 18, f"{r} en retard", 11.5, 600, ROUGE, "end")
    e.nav_bas("manager", 0)


# ================================================================== 04 — Tableau de bord employé
def dashboard_employe():
    e = ecran("04_dashboard_employe", "Tableau de bord — employé", 1000)
    e.rect(0, 0, W, 250, ABYSSE)
    e.barre_etat(True)
    e.texte(16, 70, "Lundi 30 novembre", 13, 400, AQUA)
    e.texte(16, 98, "Bonjour, Yassine", 24, 600, BLANC)
    e.avatar(328, 86, 18, "YT", AQUA)
    e.rect(16, 124, 328, 108, "#0A4560", 18)
    e.anneau(70, 178, 34, 50, LAGON, BLANC, 9)
    e.texte(70, 184, "50 %", 16, 600, BLANC, "middle")
    e.texte(122, 160, "Mon avancement", 15, 600, BLANC)
    e.texte(122, 182, "1 terminée sur 4", 13, 400, AQUA)
    e.texte(122, 204, "0 en attente de validation", 13, 400, AQUA)
    stats = [("4", "Attribuées", TEXTE), ("2", "En cours", OCEAN), ("1", "Terminée", VERT), ("2", "En retard", ROUGE)]
    for i, (v, lab, c) in enumerate(stats):
        x = 16 + (i % 2) * 168
        y = 264 + (i // 2) * 84
        e.carte(x, y, 160, 74, r=14)
        e.texte(x + 16, y + 34, v, 24, 600, c)
        e.texte(x + 16, y + 57, lab, 12.5, 500, TEXTE2)
    y = 456
    e.section(16, y, "Prochaines échéances", "Mes tâches")
    taches = [("Correction des formulaires", "Refonte du portail client", "to_fix", "high", 70, "En retard de 2 j", True),
              ("Module de géolocalisation", "Application de suivi logistique", "in_progress", "critical", 30, "En retard de 1 j", True),
              ("Intégration du tableau de bord", "Refonte du portail client", "todo", "medium", 0, "Dans 12 j", False)]
    for i, (t, p, s, pr, v, d, retard) in enumerate(taches):
        yy = y + 16 + i * 132
        e.carte(16, yy, 328, 122)
        e.texte(32, yy + 24, p.upper(), 10.5, 600, TEXTE2, espacement="0.6")
        e.texte(32, yy + 46, t, 15.5, 600, TEXTE)
        e.statut(32, yy + 58, s)
        e.priorite(190, yy + 75, pr)
        e.progression(32, yy + 98, 170, v)
        e.texte(210, yy + 103, f"{v} %", 12.5, 600, TEXTE)
        lab = d.replace("En retard de ", "+")
        e.icone("schedule", 328 - len(lab) * 12.5 * 0.56 - 20, yy + 90, 15, ROUGE if retard else TEXTE2)
        e.texte(328, yy + 103, lab, 12.5, 600, ROUGE if retard else TEXTE2, "end")
    e.nav_bas("employe", 0)


# ================================================================== 05 — Projets
def projets():
    e = ecran("05_projets", "Projets", 860)
    e.barre_haut("Projets", actions=("search",))
    e.rect(16, 100, 328, 40, BLANC, 20, TRAIT)
    e.rect(18, 102, 162, 36, ABYSSE, 18)
    e.texte(99, 125, "En cours", 13.5, 600, BLANC, "middle")
    e.texte(262, 125, "Archivés", 13.5, 500, TEXTE2, "middle")
    data = [("Refonte du portail client", "Actif", "31/10 → 14/01", 64, "1/5 tâches · 3 membres", "1 en retard"),
            ("Portail fournisseurs", "Actif", "30/11 → 20/01", 100, "1/1 tâche · 2 membres", None),
            ("Application de suivi logistique", "Actif", "20/11 → 29/01", 44, "1/4 tâches · 3 membres", "1 en retard"),
            ("Audit sécurité 2026", "Terminé", "01/09 → 30/10", 100, "2/2 tâches · 2 membres", None)]
    for i, (n, st, dt, v, m, r) in enumerate(data):
        y = 156 + i * 132
        e.carte(16, y, 328, 120)
        e.rect(32, y + 16, 40, 40, LAGON_BG, 12)
        e.icone("folder", 41, y + 25, 22, OCEAN)
        e.texte(84, y + 33, n, 14.5, 600, TEXTE)
        e.texte(84, y + 52, dt + " · Sami Ben Ali", 12, 400, TEXTE2)
        e.puce(272 if st == "Actif" else 256, y + 38, st, VERT_BG if st == "Terminé" else OCEAN_BG, VERT if st == "Terminé" else OCEAN, 11.5, 22)
        e.progression(32, y + 74, 250, v, VERT if v == 100 else OCEAN)
        e.texte(328, y + 80, f"{v} %", 13, 600, TEXTE, "end")
        e.texte(32, y + 104, m, 12, 400, TEXTE2)
        if r:
            e.texte(328, y + 104, r, 12, 600, ROUGE, "end")
    e.fab()
    e.nav_bas("manager", 1)


# ================================================================== 06 — Détail d'un projet
def detail_projet():
    e = ecran("06_detail_projet", "Détail d'un projet", 900)
    e.barre_haut("Projet", True, ("edit", "more"))
    e.carte(16, 100, 328, 196)
    e.puce(32, 116, "Actif", OCEAN_BG, OCEAN, 11.5, 22)
    e.texte(32, 164, "Portail fournisseurs", 20, 600, TEXTE)
    e.texte(32, 188, "Dépôt et suivi des factures fournisseurs.", 13.5, 400, TEXTE2)
    for i, (ic, lab, val) in enumerate([("calendar", "Début", "30/11/2026"), ("calendar", "Fin", "20/01/2027")]):
        x = 32 + i * 150
        e.icone(ic, x, 206, 18, TEXTE2)
        e.texte(x + 24, 219, lab, 11.5, 500, TEXTE2)
        e.texte(x + 24, 236, val, 13.5, 600, TEXTE)
    e.progression(32, 260, 250, 100, VERT)
    e.texte(328, 266, "100 %", 13, 600, VERT, "end")
    e.texte(32, 284, "1 tâche sur 1 terminée", 12, 400, TEXTE2)
    # onglets
    for i, (lab, on) in enumerate([("Tâches (1)", True), ("Membres (2)", False), ("Activité", False)]):
        x = 16 + i * 110
        e.texte(x + 55, 332, lab, 14, 600 if on else 500, OCEAN if on else TEXTE2, "middle")
        if on:
            e.rect(x + 20, 342, 70, 3, OCEAN, 1.5)
    e.ligne(16, 346, 344, 346)
    e.carte(16, 362, 328, 96)
    e.texte(32, 388, "Formulaire de dépôt des factures", 15, 600, TEXTE)
    e.statut(32, 400, "done")
    e.avatar(318, 412, 13, "YT")
    e.texte(32, 446, "Échéance 15/12/2026 · Priorité haute", 12, 400, TEXTE2)
    e.section(16, 498, "Membres")
    for i, (ini, n, j) in enumerate([("YT", "Yassine Trabelsi", "Développeur mobile"), ("KH", "Karim Haddad", "Développeur backend")]):
        y = 514 + i * 64
        e.carte(16, y, 328, 56, r=14)
        e.avatar(44, y + 28, 16, ini, [AQUA, LAGON][i])
        e.texte(70, y + 25, n, 14, 600, TEXTE)
        e.texte(70, y + 43, j, 12, 400, TEXTE2)
        e.icone("close", 312, y + 18, 20, TEXTE2)
    e.bouton(16, 652, 328, "Ajouter un membre", "contour", "person_add")
    e.bouton(16, 716, 328, "Nouvelle tâche", icone="add")
    e.bouton(16, 780, 328, "Archiver le projet", "texte", couleur=ROUGE)


# ================================================================== 07 — Formulaire projet
def form_projet():
    e = ecran("07_formulaire_projet", "Nouveau projet", 860, BLANC)
    e.barre_haut("Nouveau projet", True)
    e.champ(16, 104, 328, "Nom du projet *", "Portail fournisseurs")
    e.champ(16, 176, 328, "Description", "Dépôt et suivi des factures", h=88)
    e.champ(16, 280, 158, "Début *", "30/11/2026", "calendar")
    e.champ(186, 280, 158, "Fin *", "20/01/2027", "calendar")
    e.champ(16, 352, 328, "Statut", "Actif", "expand")
    e.texte(16, 448, "Membres", 14, 600, TEXTE)
    e.texte(16, 468, "Les tâches ne peuvent être attribuées qu'aux membres.", 12, 400, TEXTE2)
    membres = [("Yassine Trabelsi", True), ("Karim Haddad", True), ("Amira Gharbi", False), ("Nour Jebali", False)]
    x, y = 16, 484
    for n, on in membres:
        w = len(n) * 13 * 0.56 + 44
        if x + w > 344:
            x, y = 16, y + 44
        e.rect(x, y, w, 34, LAGON_BG if on else BLANC, 17, OCEAN if on else TRAIT, 1.2)
        if on:
            e.icone("check", x + 10, y + 8, 18, OCEAN)
        e.texte(x + (32 if on else 16), y + 22, n, 13, 500, ABYSSE if on else TEXTE)
        x += w + 8
    e.bouton(16, 780, 328, "Créer le projet")


# ================================================================== 08 — Tâches
def taches():
    e = ecran("08_taches", "Tâches", 900)
    e.barre_haut("Mes tâches")
    e.rect(16, 100, 328, 44, BLANC, 22, TRAIT)
    e.icone("search", 30, 110, 22, TEXTE2)
    e.texte(62, 127, "Rechercher une tâche…", 14, 400, TEXTE2)
    x = 16
    for i, (lab, on) in enumerate([("Toutes", True), ("En cours", False), ("En validation", False), ("En retard", False)]):
        w = len(lab) * 13 * 0.56 + 28
        e.rect(x, 156, w, 32, ABYSSE if on else BLANC, 16, None if on else TRAIT)
        e.texte(x + w / 2, 177, lab, 13, 600 if on else 500, BLANC if on else TEXTE, "middle")
        x += w + 8
    data = [("Correction des formulaires", "Refonte du portail client", "to_fix", "high", 70, "+2 j", True),
            ("Module de géolocalisation", "Application de suivi logistique", "in_progress", "critical", 30, "+1 j", True),
            ("Intégration du tableau de bord", "Refonte du portail client", "todo", "medium", 0, "12/12", False),
            ("Formulaire de dépôt des factures", "Portail fournisseurs", "done", "high", 100, "15/12", False),
            ("Guide de style", "Refonte du portail client", "pending_review", "medium", 90, "01/12", False)]
    for i, (t, p, s, pr, v, d, r) in enumerate(data):
        y = 204 + i * 116
        e.carte(16, y, 328, 106)
        e.rect(16, y + 16, 4, 74, STATUTS[s][2], 2)
        e.texte(34, y + 26, t, 15, 600, TEXTE)
        e.texte(34, y + 45, p, 12, 400, TEXTE2)
        e.statut(34, y + 56, s)
        e.priorite(178, y + 73, pr)
        e.icone("schedule", 280, y + 61, 15, ROUGE if r else TEXTE2)
        e.texte(328, y + 73, d, 12.5, 600, ROUGE if r else TEXTE2, "end")
        e.progression(34, y + 92, 254, v, VERT if v == 100 else OCEAN, 4)
        e.texte(328, y + 96, f"{v} %", 11.5, 600, TEXTE2, "end")
    e.nav_bas("employe", 2)


# ================================================================== 09 — Détail d'une tâche
def detail_tache():
    e = ecran("09_detail_tache", "Détail d'une tâche", 1240)
    e.barre_haut("Tâche", True, ("more",))
    e.rect(0, 85, W, 230, BLANC)
    e.texte(16, 118, "PORTAIL FOURNISSEURS", 11, 600, TEXTE2, espacement="0.8")
    e.texte(16, 146, "Formulaire de dépôt des factures", 20, 600, TEXTE)
    e.statut(16, 160, "pending_review")
    e.priorite(150, 177, "high")
    e.progression(16, 204, 280, 60)
    e.texte(344, 210, "60 %", 13, 600, TEXTE, "end")
    infos = [("person", "Responsable", "Yassine Trabelsi"), ("person", "Créée par", "Sami Ben Ali"),
             ("calendar", "Début", "30/11/2026"), ("schedule", "Échéance", "15/12 · dans 15 j")]
    for i, (ic, lab, val) in enumerate(infos):
        x, y = 16 + (i % 2) * 168, 230 + (i // 2) * 44
        e.icone(ic, x, y, 18, TEXTE2)
        e.texte(x + 26, y + 6, lab, 11.5, 500, TEXTE2)
        e.texte(x + 26, y + 24, val, 13.5, 600, TEXTE)
    e.ligne(0, 315, W, 315)
    e.rect(16, 331, 328, 52, LAGON_BG, 12)
    e.icone("schedule", 30, 345, 22, "#00687A")
    e.texte(62, 362, "Livrable en attente de validation", 13.5, 600, "#00687A")
    e.bouton(16, 399, 158, "Mettre à jour", icone="edit")
    e.bouton(186, 399, 158, "Livrable", "contour", "upload")
    e.section(16, 486, "Description")
    e.texte(16, 510, "Formulaire avec contrôle du format PDF et", 14, 400, TEXTE)
    e.texte(16, 530, "de la taille du fichier.", 14, 400, TEXTE)
    e.section(16, 576, "Livrables (2)")
    for i, (n, meta, st, bg, fg) in enumerate([("rapport_conges_v2.pdf", "v2 · 640 o · 30/11 à 16:32", "En attente", LAGON_BG, "#00687A"),
                                                ("rapport_conges_v1.pdf", "v1 · 665 o · 30/11 à 06:31", "Correction demandée", ROUGE_BG, ROUGE)]):
        y = 592 + i * 120
        e.carte(16, y, 328, 108)
        e.rect(32, y + 16, 40, 40, ROUGE_BG, 10)
        e.texte(52, y + 41, "PDF", 11, 600, ROUGE, "middle")
        e.texte(84, y + 33, n, 14.5, 600, TEXTE)
        e.texte(84, y + 51, meta, 12, 400, TEXTE2)
        e.puce(32, y + 70, st, bg, fg, 11.5, 24)
        e.texte(328, y + 87, "Ouvrir", 13.5, 600, OCEAN, "end")
    e.section(16, 870, "Commentaires (2)")
    e.avatar(32, 904, 14, "SB", LAGON)
    e.rect(54, 888, 290, 64, BLANC, 14, TRAIT)
    e.texte(66, 908, "Sami Ben Ali · hier", 11.5, 600, TEXTE2)
    e.texte(66, 930, "Ajouter le contrôle de taille du fichier.", 13.5, 400, TEXTE)
    e.avatar(32, 984, 14, "YT", AQUA)
    e.rect(54, 968, 290, 64, OCEAN_BG, 14)
    e.texte(66, 988, "Yassine Trabelsi · à l'instant", 11.5, 600, TEXTE2)
    e.texte(66, 1010, "Contrôle ajouté (10 Mo maximum).", 13.5, 400, TEXTE)
    e.rect(0, 1168, W, 72, BLANC)
    e.ligne(0, 1168, W, 1168)
    e.rect(16, 1180, 276, 46, FOND, 23, TRAIT)
    e.texte(34, 1208, "Écrire un commentaire…", 14, 400, TEXTE2)
    e.cercle(322, 1203, 23, OCEAN)
    e.icone("send", 311, 1192, 22, BLANC)


# ================================================================== 10 — Formulaire tâche
def form_tache():
    e = ecran("10_formulaire_tache", "Nouvelle tâche", 900, BLANC)
    e.barre_haut("Nouvelle tâche", True)
    e.champ(16, 104, 328, "Titre *", "Formulaire de dépôt des factures")
    e.champ(16, 176, 328, "Description", "Formulaire avec contrôle du format PDF.", h=88)
    e.champ(16, 280, 328, "Projet *", "Portail fournisseurs", "expand")
    e.champ(16, 352, 328, "Responsable *", "Yassine Trabelsi", "expand")
    e.texte(16, 448, "Priorité", 14, 600, TEXTE)
    x = 16
    for lab, on in [("Basse", False), ("Moyenne", False), ("Haute", True), ("Critique", False)]:
        e.rect(x, 460, 76, 38, ABYSSE if on else BLANC, 12, None if on else TRAIT)
        e.texte(x + 38, 484, lab, 13, 600 if on else 500, BLANC if on else TEXTE, "middle")
        x += 84
    e.champ(16, 516, 158, "Début", "30/11/2026", "calendar")
    e.champ(186, 516, 158, "Échéance *", "15/12/2026", "calendar")
    e.champ(16, 588, 328, "Livrables attendus", "Rapport PDF", aide="Ce que l'employé devra déposer.")
    e.bouton(16, 820, 328, "Créer et attribuer")


# ================================================================== 11 — Mise à jour d'une tâche
def maj_tache():
    e = ecran("11_mise_a_jour", "Mettre à jour la tâche", 780, BLANC)
    e.barre_haut("Mettre à jour", True)
    e.texte(16, 118, "Formulaire de dépôt des factures", 16, 600, TEXTE)
    e.texte(16, 152, "Statut", 14, 600, TEXTE)
    for i, (lab, desc, on) in enumerate([("À faire", "Pas encore commencée", False), ("En cours", "Travail en cours", True)]):
        x = 16 + i * 168
        e.rect(x, 164, 160, 72, LAGON_BG if on else BLANC, 14, OCEAN if on else TRAIT, 1.4 if on else 1)
        e.cercle(x + 22, 186, 8, BLANC, OCEAN if on else TRAIT, 2)
        if on:
            e.cercle(x + 22, 186, 4, OCEAN)
        e.texte(x + 38, 191, lab, 14, 600, TEXTE)
        e.texte(x + 16, 222, desc, 12, 400, TEXTE2)
    e.texte(16, 256, "« Terminée » est attribué après la validation", 11.5, 400, TEXTE2)
    e.texte(16, 272, "du livrable par le manager.", 11.5, 400, TEXTE2)
    e.texte(16, 300, "Avancement", 14, 600, TEXTE)
    e.texte(344, 300, "60 %", 20, 600, OCEAN, "end")
    e.rect(16, 322, 328, 8, "#E3ECED", 4)
    e.rect(16, 322, 197, 8, OCEAN, 4)
    e.cercle(213, 326, 12, BLANC, OCEAN, 3)
    for i, v in enumerate(("0", "25", "50", "75", "100")):
        e.texte(16 + i * 82, 356, v, 11, 400, TEXTE2, "middle" if 0 < i < 4 else ("start" if i == 0 else "end"))
    e.champ(16, 384, 328, "Commentaire (facultatif)", "Formulaire créé, reste le contrôle PDF.", h=96)
    e.bouton(16, 700, 328, "Enregistrer")


# ================================================================== 12 — Dépôt d'un livrable
def depot():
    e = ecran("12_depot_livrable", "Déposer un livrable", 780, BLANC)
    e.barre_haut("Déposer un livrable", True)
    e.texte(16, 118, "PORTAIL FOURNISSEURS", 11, 600, TEXTE2, espacement="0.8")
    e.texte(16, 142, "Formulaire de dépôt des factures", 16, 600, TEXTE)
    e.rect(16, 160, 328, 44, LAGON_BG, 12)
    e.texte(30, 187, "Attendu : Rapport PDF", 13, 600, "#00687A")
    e.rect(16, 220, 328, 150, FOND, 16, LAGON, 1.6, dash="6 5")
    e.cercle(180, 266, 24, BLANC, TRAIT)
    e.icone("upload", 168, 254, 24, OCEAN)
    e.texte(180, 312, "Choisir un fichier", 15, 600, OCEAN, "middle")
    e.texte(180, 334, "PDF, DOCX, XLSX, PNG ou JPG · 10 Mo max.", 12, 400, TEXTE2, "middle")
    e.carte(16, 386, 328, 68, r=14)
    e.rect(30, 400, 40, 40, ROUGE_BG, 10)
    e.texte(50, 425, "PDF", 11, 600, ROUGE, "middle")
    e.texte(82, 416, "rapport_conges_v2.pdf", 14, 600, TEXTE)
    e.texte(82, 434, "640 o · prêt à être déposé", 12, 400, VERT)
    e.icone("close", 312, 410, 20, TEXTE2)
    e.champ(16, 472, 328, "Note pour le manager (facultatif)", "Version corrigée : contrôle de taille ajouté.", h=88)
    e.texte(16, 590, "Après le dépôt, la tâche passe « En validation ».", 12, 400, TEXTE2)
    e.bouton(16, 700, 328, "Déposer le livrable", icone="upload")


# ================================================================== 13 — Validation des livrables
def validation():
    e = ecran("13_validation", "Validation des livrables")
    e.barre_haut("Validation", actions=("bell",))
    e.rect(16, 100, 328, 40, BLANC, 20, TRAIT)
    e.rect(18, 102, 162, 36, ABYSSE, 18)
    e.texte(99, 125, "À valider (2)", 13.5, 600, BLANC, "middle")
    e.texte(262, 125, "Historique", 13.5, 500, TEXTE2, "middle")
    data = [("rapport_conges_v2.pdf", "Formulaire de dépôt des factures", "YT", "Yassine Trabelsi · v2 · à l'instant"),
            ("guide_de_style_v1.pdf", "Guide de style", "AG", "Amira Gharbi · v1 · hier")]
    for i, (f, t, ini, m) in enumerate(data):
        y = 156 + i * 122
        e.carte(16, y, 328, 110)
        e.rect(32, y + 16, 44, 44, ROUGE_BG, 12)
        e.texte(54, y + 43, "PDF", 11.5, 600, ROUGE, "middle")
        e.texte(90, y + 33, f, 14.5, 600, TEXTE)
        e.texte(90, y + 52, t, 12.5, 400, TEXTE2)
        e.avatar(44, y + 86, 11, ini, AQUA)
        e.texte(62, y + 90, m, 12, 400, TEXTE2)
        e.icone("chevron", 316, y + 30, 20, TEXTE2)
        e.puce(258, y + 74, "En attente", LAGON_BG, "#00687A", 11, 22)
    e.rect(16, 412, 328, 76, OCEAN_BG, 14)
    e.icone("fact_check", 30, 434, 24, OCEAN)
    e.texte(66, 444, "Validez ou demandez une correction :", 13, 600, ABYSSE)
    e.texte(66, 464, "l'employé est notifié immédiatement.", 13, 400, ABYSSE)
    e.nav_bas("manager", 3)


# ================================================================== 14 — Examen d'un livrable
def examen():
    e = ecran("14_examen_livrable", "Examiner le livrable", 1010)
    e.barre_haut("Examiner le livrable", True)
    e.texte(16, 118, "PORTAIL FOURNISSEURS", 11, 600, TEXTE2, espacement="0.8")
    e.texte(16, 142, "Formulaire de dépôt des factures", 16, 600, TEXTE)
    e.texte(16, 162, "Voir la tâche", 13, 600, OCEAN)
    e.carte(16, 180, 328, 168)
    e.rect(32, 196, 44, 44, ROUGE_BG, 12)
    e.texte(54, 223, "PDF", 11.5, 600, ROUGE, "middle")
    e.texte(90, 213, "rapport_conges_v2.pdf", 14.5, 600, TEXTE)
    e.texte(90, 232, "v2 · 640 o · Yassine Trabelsi", 12, 400, TEXTE2)
    e.rect(32, 252, 296, 40, FOND, 10)
    e.texte(44, 277, "« Version corrigée : contrôle de taille ajouté. »", 12.5, 400, TEXTE)
    e.bouton(32, 304, 296, "Ouvrir le document", "contour", "download", h=36)
    e.section(16, 386, "Décision")
    choix = [("Valider le livrable", "La tâche passe « Terminée » (100 %).", VERT, VERT_BG, True),
             ("Demander une correction", "L'employé dépose une nouvelle version.", OCEAN, OCEAN_BG, False),
             ("Refuser le livrable", "La tâche repasse « À corriger ».", ROUGE, ROUGE_BG, False)]
    for i, (t, d, c, bg, on) in enumerate(choix):
        y = 402 + i * 80
        e.rect(16, y, 328, 70, bg if on else BLANC, 14, c if on else TRAIT, 1.6 if on else 1)
        e.cercle(40, y + 35, 9, BLANC, c if on else TRAIT, 2)
        if on:
            e.cercle(40, y + 35, 4.5, c)
        e.texte(62, y + 31, t, 14.5, 600, c if on else TEXTE)
        e.texte(62, y + 51, d, 12, 400, TEXTE2)
    e.champ(16, 652, 328, "Commentaire (facultatif)", "Validé, merci.", h=88)
    e.bouton(16, 930, 328, "Enregistrer la décision", couleur=VERT)


# ================================================================== 15 — Équipe
def equipe():
    e = ecran("15_equipe", "Équipe", 900)
    e.barre_haut("Équipe", actions=("shield",))
    e.rect(16, 100, 328, 44, BLANC, 22, TRAIT)
    e.icone("search", 30, 110, 22, TEXTE2)
    e.texte(62, 127, "Nom, e-mail ou département", 14, 400, TEXTE2)
    x = 16
    for lab, on in [("Tous", True), ("Employés", False), ("Managers", False), ("Désactivés", False)]:
        w = len(lab) * 13 * 0.56 + 28
        e.rect(x, 156, w, 32, ABYSSE if on else BLANC, 16, None if on else TRAIT)
        e.texte(x + w / 2, 177, lab, 13, 600 if on else 500, BLANC if on else TEXTE, "middle")
        x += w + 8
    gens = [("SB", "Sami Ben Ali", "Chef de projet · Direction", "Manager", None),
            ("AG", "Amira Gharbi", "Designer UX/UI · Produit", "Employé", 1),
            ("KH", "Karim Haddad", "Développeur backend · Informatique", "Employé", 3),
            ("NJ", "Nour Jebali", "Analyste qualité · Qualité", "Employé", 2),
            ("YT", "Yassine Trabelsi", "Développeur mobile · Informatique", "Employé", 3),
            ("MS", "Mehdi Saidi", "Comptable · Finance", "Désactivé", None)]
    e.carte(16, 204, 328, 6 * 72)
    for i, (ini, n, j, r, o) in enumerate(gens):
        y = 204 + i * 72
        if i:
            e.ligne(32, y, 328, y)
        off = r == "Désactivé"
        e.avatar(44, y + 36, 18, ini, BRUME if off else [LAGON, AQUA][i % 2])
        e.texte(72, y + 32, n, 14.5, 600, TEXTE2 if off else TEXTE)
        e.texte(72, y + 51, j.split(" · ")[0], 12, 400, TEXTE2)
        bg, fg = {"Manager": (ABYSSE, BLANC), "Employé": (OCEAN_BG, OCEAN), "Désactivé": ("#EAF0F1", TEXTE2)}[r]
        w = len(r) * 11 * 0.56 + 20
        e.rect(328 - w, y + 14, w, 22, bg, 11)
        e.texte(328 - w / 2, y + 29, r, 11, 600, fg, "middle")
        if o:
            e.texte(328, y + 56, f"{o} ouverte(s)", 11.5, 500, TEXTE2, "end")
    e.fab("person_add")
    e.nav_bas("manager", 4)


# ================================================================== 16 — Formulaire employé
def form_employe():
    e = ecran("16_formulaire_employe", "Nouveau compte", 820, BLANC)
    e.barre_haut("Nouveau compte", True)
    e.champ(16, 104, 158, "Prénom *", "Nour")
    e.champ(186, 104, 158, "Nom *", "Jebali")
    e.champ(16, 176, 328, "E-mail professionnel *", "nour.jebali@taskprogress.test")
    e.champ(16, 248, 158, "Fonction", "Analyste qualité")
    e.champ(186, 248, 158, "Département", "Qualité")
    e.champ(16, 320, 328, "Rôle *", "Employé", "expand")
    e.champ(16, 392, 328, "Mot de passe initial *", "••••••••", "eye", aide="8 caractères minimum, dont une lettre et un chiffre.")
    e.rect(16, 488, 328, 64, OCEAN_BG, 12)
    e.icone("shield", 30, 508, 22, OCEAN)
    e.texte(62, 514, "Le mot de passe est haché (bcrypt) :", 12.5, 600, ABYSSE)
    e.texte(62, 533, "personne ne peut le relire, même l'admin.", 12.5, 400, ABYSSE)
    e.bouton(16, 740, 328, "Créer le compte")


# ================================================================== 17 — Rôles
def roles():
    e = ecran("17_roles", "Rôles et autorisations", 900)
    e.barre_haut("Rôles et autorisations", True)
    e.rect(16, 100, 328, 64, OCEAN_BG, 12)
    e.icone("shield", 30, 120, 22, OCEAN)
    e.texte(62, 126, "Les droits sont vérifiés par le serveur", 12.5, 600, ABYSSE)
    e.texte(62, 145, "à chaque requête.", 12.5, 400, ABYSSE)
    for k, (role, nb, droits, c) in enumerate([
            ("Manager", "2 comptes", ["Créer, modifier et archiver des projets", "Créer et attribuer des tâches",
                                      "Valider ou refuser les livrables", "Gérer les comptes et les rôles"], ABYSSE),
            ("Employé", "5 comptes", ["Consulter ses projets et ses tâches", "Mettre à jour l'avancement",
                                      "Déposer des livrables", "Commenter les tâches"], OCEAN)]):
        y = 184 + k * 300
        e.carte(16, y, 328, 284)
        e.rect(32, y + 18, 40, 40, c, 12)
        e.icone("shield" if k == 0 else "person", 41, y + 27, 22, BLANC)
        e.texte(84, y + 36, role, 17, 600, TEXTE)
        e.texte(84, y + 54, nb, 12.5, 400, TEXTE2)
        for i, d in enumerate(droits):
            yy = y + 92 + i * 34
            e.icone("check_circle", 32, yy - 14, 18, VERT)
            e.texte(58, yy, d, 13.5, 400, TEXTE)
        e.ligne(32, y + 234, 328, y + 234)
        e.texte(32, y + 262, "Voir les comptes", 13.5, 600, OCEAN)
        e.icone("chevron", 308, y + 248, 20, OCEAN)


# ================================================================== 18 — Notifications
def notifications():
    e = ecran("18_notifications", "Notifications", 900)
    e.barre_haut("Notifications")
    e.texte(16, 118, "3 non lues", 13, 500, TEXTE2)
    e.texte(344, 118, "Tout marquer comme lu", 13, 600, OCEAN, "end")
    items = [("Aujourd'hui", None), ("check_circle", ("Livrable validé", "« Formulaire de dépôt des factures » est terminé.", "à l'instant", VERT, VERT_BG, True)),
             ("error", ("Correction demandée", "Ajouter le contrôle de taille du fichier.", "il y a 2 h", ROUGE, ROUGE_BG, True)),
             ("schedule", ("Échéance dépassée", "« Module de géolocalisation » devait être terminée le 29/11.", "il y a 9 h", ROUGE, ROUGE_BG, True)),
             ("Plus tôt", None), ("add", ("Nouvelle tâche", "« Formulaire de dépôt des factures » vous a été attribuée.", "hier", OCEAN, OCEAN_BG, False)),
             ("chat", ("Nouveau commentaire", "Sami Ben Ali a commenté « Guide de style ».", "il y a 2 j", OCEAN, OCEAN_BG, False))]
    y = 140
    for ic, d in items:
        if d is None:
            e.texte(16, y + 18, ic.upper(), 11, 600, TEXTE2, espacement="0.8")
            y += 32
            continue
        t, m, q, c, bg, nonlu = d
        e.carte(16, y, 328, 86, BLANC if not nonlu else BLANC)
        if nonlu:
            e.rect(16, y, 4, 86, OCEAN, 2)
        e.cercle(48, y + 34, 18, bg)
        e.icone(ic, 37, y + 23, 22, c)
        e.texte(78, y + 28, t, 14.5, 600, TEXTE)
        mots, lignes, cur = m.split(), [], ""
        for mot in mots:
            if len(cur + " " + mot) > 36:
                lignes.append(cur); cur = mot
            else:
                cur = (cur + " " + mot).strip()
        lignes.append(cur)
        for j, l in enumerate(lignes[:2]):
            e.texte(78, y + 48 + j * 17, l, 12.5, 400, TEXTE2)
        e.texte(328, y + 28, q, 11.5, 400, TEXTE2, "end")
        if nonlu:
            e.cercle(328, y + 62, 4.5, OCEAN)
        y += 96
    e.nav_bas("employe", 3)


# ================================================================== 19 — Profil
def profil():
    e = ecran("19_profil", "Profil", 1000)
    e.rect(0, 0, W, 268, ABYSSE)
    e.barre_etat(True)
    e.icone("settings", 320, 44, 24, BLANC)
    e.avatar(W / 2, 112, 40, "YT", AQUA)
    e.texte(W / 2, 182, "Yassine Trabelsi", 20, 600, BLANC, "middle")
    e.texte(W / 2, 204, "yassine.trabelsi@taskprogress.test", 13, 400, AQUA, "middle")
    e.puce(W / 2 - 40, 214, "Employé", LAGON, ABYSSE, 12, 24)
    e.carte(16, 252, 328, 84)
    for i, (v, lab, c) in enumerate([("4", "Attribuées", TEXTE), ("1", "Terminée", VERT), ("2", "En retard", ROUGE), ("50 %", "Moyenne", OCEAN)]):
        x = 16 + i * 82 + 41
        e.texte(x, 290, v, 20, 600, c, "middle")
        e.texte(x, 314, lab, 11.5, 500, TEXTE2, "middle")
        if i:
            e.ligne(16 + i * 82, 268, 16 + i * 82, 320)
    e.section(16, 372, "Informations")
    e.carte(16, 386, 328, 176)
    for i, (lab, v) in enumerate([("Fonction", "Développeur mobile"), ("Département", "Informatique"),
                                  ("Membre depuis", "22/08/2026"), ("Dernière connexion", "30/11/2026 à 16:27")]):
        y = 386 + i * 44
        if i:
            e.ligne(32, y, 328, y)
        e.texte(32, y + 27, lab, 13.5, 400, TEXTE2)
        e.texte(328, y + 27, v, 13.5, 600, TEXTE, "end")
    e.section(16, 598, "Activité récente", "Tout voir")
    for i, (t, m) in enumerate([("Livrable rapport_conges_v2.pdf déposé (v2)", "Portail fournisseurs · à l'instant"),
                                ("Avancement : 95 %", "Portail fournisseurs · il y a 5 min")]):
        y = 614 + i * 70
        e.carte(16, y, 328, 60, r=14)
        e.cercle(40, y + 30, 5, OCEAN)
        e.texte(56, y + 26, t, 13.5, 500, TEXTE)
        e.texte(56, y + 45, m, 12, 400, TEXTE2)
    e.bouton(16, 776, 328, "Se déconnecter", "contour", "logout", couleur=ROUGE)
    e.nav_bas("employe", 4)


# ================================================================== 20 — Historique
def historique():
    e = ecran("20_historique", "Historique d'activité", 820)
    e.barre_haut("Historique", True)
    ev = [("Statut : Terminée", "En validation → Terminée", "Sami Ben Ali · à l'instant", VERT),
          ("Livrable rapport_conges_v2.pdf validé", "En attente → Validé", "Sami Ben Ali · à l'instant", VERT),
          ("Livrable rapport_conges_v2.pdf déposé (v2)", "Version 2", "Yassine Trabelsi · il y a 3 min", OCEAN),
          ("Avancement : 95 %", "60 % → 95 %", "Yassine Trabelsi · il y a 5 min", OCEAN),
          ("Correction demandée", "En attente → Correction demandée", "Sami Ben Ali · il y a 2 h", ROUGE),
          ("Tâche créée et attribuée", "Formulaire de dépôt des factures", "Sami Ben Ali · hier", ABYSSE)]
    e.ligne(36, 128, 36, 128 + 5 * 104, TRAIT, 2)
    for i, (t, d, m, c) in enumerate(ev):
        y = 108 + i * 104
        e.cercle(36, y + 20, 8, BLANC, c, 3)
        e.carte(60, y, 284, 90, r=14)
        e.texte(76, y + 26, t if len(t) < 34 else t[:32] + "…", 14, 600, TEXTE)
        e.rect(76, y + 36, len(d) * 12 * 0.55 + 16, 22, FOND, 11)
        e.texte(84, y + 51, d, 12, 500, c)
        e.texte(76, y + 78, m, 12, 400, TEXTE2)


# ================================================================== 21 — Paramètres
def parametres():
    e = ecran("21_parametres", "Paramètres", 1000, FOND)
    e.barre_haut("Paramètres", True)
    e.section(16, 122, "Serveur")
    e.carte(16, 136, 328, 176)
    e.champ(32, 152, 296, "Adresse de l'API", "http://10.0.2.2:8000/api")
    e.cercle(40, 238, 5, VERT)
    e.texte(52, 243, "Connecté — adresse enregistrée", 12.5, 600, VERT)
    e.bouton(32, 258, 140, "Tester", h=40)
    e.bouton(184, 258, 144, "Par défaut", "contour", h=40)
    e.section(16, 348, "Connexion")
    e.carte(16, 362, 328, 64)
    e.texte(32, 390, "Se souvenir de mon e-mail", 14, 500, TEXTE)
    e.texte(32, 410, "Le mot de passe n'est jamais enregistré.", 12, 400, TEXTE2)
    e.rect(288, 380, 40, 24, OCEAN, 12)
    e.cercle(316, 392, 9, BLANC)
    e.section(16, 462, "Mot de passe")
    e.carte(16, 476, 328, 292)
    e.champ(32, 492, 296, "Mot de passe actuel", "••••••••", "eye")
    e.champ(32, 560, 296, "Nouveau mot de passe", "", "eye")
    e.champ(32, 628, 296, "Confirmer", "", "eye")
    e.bouton(32, 704, 296, "Modifier le mot de passe", h=44)
    e.section(16, 804, "À propos")
    e.carte(16, 818, 328, 96)
    for i, (lab, v) in enumerate([("Application", "TaskProgress 1.0 (Kotlin)"), ("Compte", "yassine.trabelsi@…")]):
        y = 818 + i * 48
        if i:
            e.ligne(32, y, 328, y)
        e.texte(32, y + 29, lab, 13.5, 400, TEXTE2)
        e.texte(328, y + 29, v, 13.5, 600, TEXTE, "end")


if __name__ == "__main__":
    for f in (splash, connexion, dashboard_manager, dashboard_employe, projets, detail_projet, form_projet, taches,
              detail_tache, form_tache, maj_tache, depot, validation, examen, equipe, form_employe, roles,
              notifications, profil, historique, parametres):
        f()
    design_system()
    os.makedirs(SORTIE, exist_ok=True)
    for e in ECRANS:
        with open(os.path.join(SORTIE, e.nom + ".svg"), "w", encoding="utf-8", newline="\n") as fh:
            fh.write(e.svg())
    # Planche d'aperçu (navigateur) : tous les écrans côte à côte
    # SVG intégrés (et non en <img>) pour que l'aperçu utilise la police IBM Plex Sans de l'application
    cartes = "\n".join(f'<figure><div class="ecran">{e.svg()}</div><figcaption>{escape(e.nom[:2])} · {escape(e.titre)}</figcaption></figure>' for e in ECRANS)
    with open(os.path.join(ICI, "apercu.html"), "w", encoding="utf-8", newline="\n") as fh:
        fh.write(f"""<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>TaskProgress — maquettes</title>
<style>body{{margin:0;padding:32px;background:#E8EEEF;font-family:"IBM Plex Sans",system-ui,sans-serif;color:{TEXTE}}}
h1{{font-size:22px;margin:0 0 6px}}p{{margin:0 0 24px;color:{TEXTE2}}}
main{{display:flex;flex-wrap:wrap;gap:28px;align-items:flex-start}}figure{{margin:0}}
@font-face{{font-family:"IBM Plex Sans";src:url(polices/plex_regular.ttf);font-weight:400}}
@font-face{{font-family:"IBM Plex Sans";src:url(polices/plex_medium.ttf);font-weight:500}}
@font-face{{font-family:"IBM Plex Sans";src:url(polices/plex_semibold.ttf);font-weight:600}}
.ecran svg{{width:300px;height:auto;display:block;border-radius:22px;box-shadow:0 10px 30px -14px rgba(0,51,74,.45);background:#fff}}
figcaption{{font-size:13px;margin-top:10px;color:{TEXTE2}}}</style></head><body>
<h1>TaskProgress — maquettes ({len(ECRANS) - 1} écrans + design system)</h1>
<p>Palette : {BRUME} · {AQUA} · {LAGON} · {OCEAN} · {ABYSSE} + blanc ; rouge et vert pour les états.</p>
<main>{cartes}</main></body></html>""")
    print(len(ECRANS), "fichiers SVG générés dans", SORTIE)
