# ─────────────────────────────────────────────────────────────
#  LES CHAPEAUX
#  On les achète au magasin (rayon « Chapeaux »), puis on choisit celui qu'on porte dans le menu.
#  Un chapeau ne change rien à la conduite : c'est juste pour faire le beau !
#
#    nom       le nom affiché
#    forme     "casquette", "bonnet", "haut_de_forme", "pirate", "sorcier", "viking" ou "lapin"
#              (les formes sont fabriquées dans jeu/fruit.gd, fonction _chapeau)
#    couleur   la couleur du chapeau
#    prix      son prix, en graines
#
#  Le premier, « Aucun », c'est la tête nue. Les pilotes du magasin (Draco, Lilicorne...)
#  ont déjà des cornes ou une couronne : ils ne portent pas de chapeau.
# ─────────────────────────────────────────────────────────────
extends RefCounted

const CHAPEAUX := [
	{"nom": "Aucun", "forme": ""},
	{"nom": "Casquette", "forme": "casquette", "couleur": "#e53935", "prix": 150},
	{"nom": "Bonnet", "forme": "bonnet", "couleur": "#1e88e5", "prix": 200},
	{"nom": "Haut-de-forme", "forme": "haut_de_forme", "couleur": "#263238", "prix": 300},
	{"nom": "Oreilles de lapin", "forme": "lapin", "couleur": "#fafafa", "prix": 350},
	{"nom": "Pirate", "forme": "pirate", "couleur": "#212121", "prix": 400},
	{"nom": "Sorcier", "forme": "sorcier", "couleur": "#5e35b1", "prix": 500},
	{"nom": "Viking", "forme": "viking", "couleur": "#90a4ae", "prix": 600},
]
