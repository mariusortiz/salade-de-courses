# ─────────────────────────────────────────────────────────────
#  LA MÉTÉO
#  À chaque course, le temps est tiré au hasard dans la liste du décor (clé "meteos" dans
#  jeu/decor.gd), ou dans celle du circuit s'il en a une (clé "meteos" dans donnees/circuits.gd).
#  Dans le menu, on peut aussi la choisir soi-même.
#  Pour qu'un temps sorte plus souvent, on l'écrit plusieurs fois dans la liste.
#
#    nom          le nom affiché
#    texte        ce qu'on dit au joueur au départ ("" = rien)
#    ciel         la couleur du ciel en haut, puis à l'horizon (si on n'écrit rien : celui du décor)
#    soleil       la force du soleil, par rapport à celle du décor (1 = pareil, 0.5 = moitié moins)
#    teinte       la couleur de la lumière du soleil
#    hauteur      la hauteur du soleil dans le ciel, en degrés (55 = haut, 12 = au ras des collines)
#    lumiere      la force de la lumière partout (1 = pareil)
#    brume        la couleur et l'épaisseur du brouillard
#    adherence    1 = normale, 0.8 = ça glisse un peu
#    tombe        ce qui tombe du ciel : "pluie", "neige" ou "" (rien)
#    eclairs      true = des éclairs de temps en temps
#    mouille      true = la route brille comme si elle était mouillée
# ─────────────────────────────────────────────────────────────
extends RefCounted

const METEOS := {
	"calme": {"nom": "Calme", "texte": ""},
	"soleil": {"nom": "Soleil", "texte": ""},
	"couchant": {
		"nom": "Coucher de soleil", "texte": "",
		"ciel": ["#27306b", "#ff9a5c"], "soleil": 1.05, "teinte": "#ffab73", "hauteur": 13.0,
		"lumiere": 0.95, "brume": ["#f7a37c", 0.0007],
	},
	"pluie": {
		"nom": "Pluie", "texte": "Il pleut : ça glisse un peu !",
		"ciel": ["#56637a", "#9ba8b8"], "soleil": 0.4, "teinte": "#dfe8f5", "lumiere": 0.95,
		"brume": ["#9ba8b8", 0.0045], "adherence": 0.8, "tombe": "pluie", "mouille": true,
	},
	"orage": {
		"nom": "Orage", "texte": "Orage : ça glisse, et ça gronde !",
		"ciel": ["#2b3140", "#5b6577"], "soleil": 0.22, "teinte": "#c9d6ea", "lumiere": 0.75,
		"brume": ["#5b6577", 0.006], "adherence": 0.75, "tombe": "pluie", "eclairs": true, "mouille": true,
	},
	"neige": {
		"nom": "Neige", "texte": "Il neige : ça glisse !",
		"ciel": ["#93a5bb", "#e6eef6"], "soleil": 0.55, "teinte": "#f2f6ff", "lumiere": 1.0,
		"brume": ["#e6eef6", 0.005], "adherence": 0.7, "tombe": "neige",
	},
	"brume": {
		"nom": "Brouillard", "texte": "Du brouillard : on n'y voit pas loin !",
		"ciel": ["#9fb0c0", "#d9e2e8"], "soleil": 0.5, "teinte": "#fff4e0", "lumiere": 0.95,
		"brume": ["#d9e2e8", 0.014],
	},
}

# Les réglages de ce qui tombe du ciel.
const PLUIE_GOUTTES := 500
const NEIGE_FLOCONS := 350
const ECLAIRS_TOUTES_LES := [4.0, 11.0]  # un éclair après un temps tiré au hasard entre ces deux nombres
