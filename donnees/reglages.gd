# ─────────────────────────────────────────────────────────────
#  LES RÉGLAGES
#  Change un nombre, enregistre, relance le jeu, et regarde ce que ça fait.
# ─────────────────────────────────────────────────────────────
extends RefCounted

const TITRE := "Salade de Courses"

# La conduite
const GRAVITE := 2.5          # 1 = comme sur Terre. Plus grand = on retombe plus vite après un saut
const ADHERENCE := 7.0        # petit = le kart glisse dans les virages, grand = il colle à la route
const HERBE := 0.45           # vitesse sur l'herbe (0.45 = 45 % de la vitesse normale)
const TURBO_FORCE := 1.6      # 1.6 = 60 % plus vite pendant un turbo
const TURBO_DUREE := 1.5      # en secondes
const NOMBRE_DE_KARTS := 6    # combien de karts au départ, joueurs compris
const CHOIX_DE_TOURS := [1, 3, 5]  # les nombres de tours proposés dans le menu
const NIVEAU_ORDIS := 0.9     # vitesse des karts de l'ordinateur (1 = aussi rapides que toi)

# Les niveaux de difficulté, choisis dans le menu.
#   ordis      la vitesse des ordinateurs, par rapport à NIVEAU_ORDIS (0.8 = plus lents)
#   obstacles  0.5 = moitié moins d'obstacles, 1 = comme écrit dans le circuit, 2 = deux fois plus
#   bonus      false = les ordinateurs ne tirent pas et n'utilisent pas leurs objets
#   boss       la vitesse des boss de l'histoire (1 = normale)
const NIVEAUX := [
	{"nom": "Facile", "ordis": 0.82, "obstacles": 0.5, "bonus": false, "boss": 0.92},
	{"nom": "Normal", "ordis": 1.0, "obstacles": 1.0, "bonus": true, "boss": 1.0},
	{"nom": "Difficile", "ordis": 1.12, "obstacles": 2.0, "bonus": true, "boss": 1.06},
]

# Le dérapage
const DERAPAGE_GLISSE := 0.35       # petit = le kart glisse beaucoup en dérapage
const DERAPAGE_PETIT_TURBO := 0.8   # secondes de dérapage pour gagner un petit turbo
const DERAPAGE_GRAND_TURBO := 1.8   # secondes de dérapage pour gagner un grand turbo
const COULEUR_ETINCELLES := ["#ffffff", "#ffd54f", "#ff4081"]  # au début, petit turbo, grand turbo

# La jauge de boost : elle se remplit en jouant bien, et on la vide quand on veut avec le bouton du boost
const BOOST_DUREE := 3.0      # secondes de boost avec une jauge pleine
const BOOST_MINIMUM := 0.15   # il faut au moins ça dans la jauge (1 = pleine) pour lancer le boost
const BOOST_DERAPAGE := 0.22  # ce que la jauge gagne à chaque seconde de dérapage
const BOOST_VOL := 0.12       # à chaque seconde passée en l'air (un saut, un tremplin)
const BOOST_CAGETTE := 0.1    # en ramassant une cagette
const BOOST_TIR := 0.2        # en touchant un adversaire avec un pépin
const BOOST_ANNEAU := 0.05    # en avion : à chaque anneau traversé
const COULEUR_BOOST := ["#ffd54f", "#ff6b3d"]  # la jauge qui se remplit, puis la jauge pleine

# Le mode Avions
const AVION_HAUT_MONTE := false  # false = comme un vrai manche : Haut fait piquer, Bas fait monter
const AVION_MANCHE := 1.8     # la vitesse à laquelle l'avion lève ou baisse le nez
const AVION_PLAFOND := 32.0   # la hauteur maximum au-dessus de la route
const ANNEAUX_ECART := 40.0   # la distance entre deux anneaux, à peu près
const COULEUR_ANNEAUX := ["#ffffff", "#ffb300", "#ffee58"]  # normal, turbo, le prochain à traverser

# Les obstacles : les toucher fait faire un tête-à-queue
const OBSTACLES_VITESSE := 1.2  # la vitesse de ceux qui bougent
const OBSTACLES_SAUT := 5.0     # la hauteur des obstacles qui rebondissent (on passe dessous quand ils sont en l'air)
const OBSTACLES_ROULE := 20.0   # ceux qui roulent le long de la route vont jusqu'à 20 m devant et 20 m derrière
const OBSTACLES_AVIONS := 3     # en avion : un obstacle tous les 3 anneaux

# Les graines : la monnaie du magasin
const GRAINES_PAR_PLACE := [50, 30, 20, 10, 10, 10]  # ce qu'on gagne en finissant 1er, 2e, 3e... (pour 3 tours)
const GRAINES_DEFI := 100     # pour un défi de circuit réussi la première fois
const GRAINES_ETOILE := 30    # pour chaque nouvelle étoile du défi du jour

# Les épreuves (voir donnees/modes.gd)
const CHASSE_DUREE := 120.0   # la durée de la chasse aux graines, en secondes
const CHASSE_GRAINES := 60    # combien de graines sur le circuit en même temps
const CHASSE_PEPIN := 2       # combien de graines on perd en recevant un pépin
const PATATE_DUREE := [14.0, 24.0]  # la patate éclate après un temps tiré au hasard entre ces deux nombres
const PATATE_VITESSE := 1.15  # celui qui porte la patate va un peu plus vite, pour rattraper les autres
const PATATE_PEPINS := 3      # les pépins de chacun au départ
const GRAINES_CHRONO := [20, 30]  # contre-la-montre : pour une course finie, puis en plus pour un record

# Le saut
const SAUT_FORCE := 6.5       # plus grand = on saute plus haut (au-dessus de 7, on passe par-dessus les barrières)

# Les bonus : chaque cagette donne une chose au hasard dans cette liste.
# Répète un mot pour qu'il sorte plus souvent. Les mots possibles :
# "pepins" (des pépins à tirer), "turbo", "bouclier", "jus" (une flaque à verser derrière soi),
# "chataigne" (une bogue pleine de piquants à poser derrière soi), "citron" (une giclée dans les yeux
# de tous les autres : ils y voient jaune et ralentissent), "piment" (un très gros turbo : rien n'arrête le kart).
const BONUS := ["pepins", "pepins", "pepins", "turbo", "bouclier", "jus", "chataigne", "chataigne", "citron", "piment"]
const CHATAIGNE_DUREE := 25.0    # secondes pendant lesquelles la bogue de châtaigne reste sur la route
const CITRON_DUREE := 3.5     # secondes pendant lesquelles le citron pique les yeux des autres
const CITRON_RALENTI := 0.7   # leur vitesse pendant ce temps (0.7 = 70 % de la vitesse normale)
const PIMENT_DUREE := 3.0     # secondes de piment
const PIMENT_FORCE := 1.25    # le piment va encore plus vite qu'un turbo (1.25 = 25 % de plus)
const CAGETTE_RETOUR := 4.0   # secondes avant qu'une cagette ramassée revienne
const PEPINS_PAR_BONUS := 3
const PEPINS_MAXIMUM := 9
const PEPIN_VITESSE := 35.0   # la vitesse du pépin, en plus de celle du kart qui tire
const TETE_A_QUEUE := 1.2     # secondes perdues quand on reçoit un pépin
const BOUCLIER_DUREE := 8.0   # secondes de protection (un pépin reçu fait éclater le bouclier)
const JUS_DUREE := 15.0       # secondes pendant lesquelles la flaque reste sur la route
const JUS_RALENTI := 0.5      # vitesse dans le jus (0.5 = moitié moins vite)
const ORDIS_UTILISENT_BONUS := true  # false = les ordinateurs ne tirent pas et ne versent rien

# La musique (des fichiers du dossier musique/). 0 = pas de musique, 1 = fort.
const VOLUME_MUSIQUE := 0.5
const VOLUME_SONS := 0.6      # les bruitages (fabriqués dans jeu/sons.gd). 0 = pas de bruitages
const MUSIQUE_MENU := "res://musique/menu.mp3"
const MUSIQUE_ARRIVEE := "res://musique/arrivee.mp3"

# Le décor
const HAUTEUR_BARRIERES := 0.9
const NOMBRE_ARBRES := 90
const NOMBRE_ROCHERS := 25
const NOMBRE_BUISSONS := 40
const NOMBRE_HERBES := 450    # les touffes d'herbe et les plantes
const NOMBRE_FLEURS := 500
const NOMBRE_NUAGES := 14
const COULEUR_CIEL := ["#3f8fe0", "#bfe6ff"]  # en haut, puis à l'horizon
const COULEUR_HERBE := ["#3f8a30", "#5cb046"]  # deux verts mélangés
const COULEUR_ROUTE := ["#5b6170", "#4f5564"]
const COULEUR_LIGNES := ["#f5f5f5", "#ffd54f"]  # les bords de la route, puis les pointillés du milieu
const COULEUR_BARRIERES := ["#e53935", "#f5f5f5"]
const COULEUR_TURBO := "#ffb300"
const COULEUR_TREMPLIN := "#ff7043"
