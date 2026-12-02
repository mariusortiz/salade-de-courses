# ─────────────────────────────────────────────────────────────
#  L'HISTOIRE
#  Un chapitre par circuit. Dans chaque chapitre, il y a une course : si on finit sur le
#  podium, le boss du circuit vient nous défier en duel. Il faut le battre pour ouvrir
#  le chapitre suivant.
#
#  Le duel : on est seul contre le boss. On gagne en vidant sa barre de vie avec des pépins
#  (il est alors K.-O.), ou en passant la ligne d'arrivée avant lui. Chaque pépin qui le
#  touche lui fait faire un tête-à-queue.
#
#    circuit    le numéro du circuit (0 = le premier de donnees/circuits.gd)
#    nom        le nom du boss
#    allure     son apparence : "ver", "guepe", "navet", "yeti", "chauve-souris", "piment",
#               "poulpe", "glacon" ou "mixeur" (elles sont fabriquées dans jeu/boss.gd)
#    couleur    sa couleur, puis celle de son char
#    vie        combien de pépins il faut pour le mettre K.-O.
#    niveau     sa vitesse : 1 = aussi rapide que toi, 1.05 = un peu plus
#    rythme     toutes les combien de secondes il attaque
#    attaques   ses attaques, qu'il fait l'une après l'autre :
#                 "flaque"    il verse une flaque derrière lui, qui ralentit
#                 "tir"       il tire trois projectiles vers le joueur (on peut sauter par-dessus)
#                 "pluie"     trois choses tombent du ciel sur la route, là où un rond rouge apparaît
#                 "mine"      il lâche un piège derrière lui, qui reste un moment sur la route
#                 "encre"     il crache de l'encre sur l'écran du joueur
#                 "onde"      une onde de choc autour de lui : il faut sauter, ou rester loin
#                 "charge"    il fonce en turbo
#                 "bouclier"  il se protège quelques secondes
#    defi       ce qu'il dit avant le duel
#    battu      ce qu'il dit quand il a perdu
# ─────────────────────────────────────────────────────────────
extends RefCounted

const DEBUT := "Le Grand Mixeur veut transformer tous les fruits en smoothie ! Ses lieutenants gardent les circuits : bats-les un par un pour arriver jusqu'à lui."
const FIN := "Le Grand Mixeur est débranché : tous les fruits sont sauvés. Bravo, championne ou champion !"

const TOURS := 2              # le nombre de tours de la course du chapitre
const PODIUM := 3             # il faut finir au moins à cette place pour défier le boss
const TOURS_DU_DUEL := 3
const PEPINS_DU_DUEL := 5     # les pépins du joueur au départ du duel
const GRAINES_BOSS := 150     # pour un boss battu la première fois
const GRAINES_REVANCHE := 30  # pour un boss déjà battu
const GRAINES_FIN := 500      # en plus, pour le dernier boss, la première fois

# L'élastique : le boss ralentit un peu quand il est loin devant, et accélère quand il est loin
# derrière. Comme ça, le duel reste serré.
const ELASTIQUE := [0.8, 1.15]  # sa vitesse quand il a 60 m d'avance, puis 60 m de retard
const ELASTIQUE_DISTANCE := 60.0

# Les réglages des attaques.
const TIR_PORTEE := 70.0      # il ne tire que si le joueur est à moins de 70 m
const PLUIE_DELAI := 1.5      # secondes entre le rond rouge et la chute
const PLUIE_RAYON := 3.4
const MINE_DUREE := 14.0      # secondes pendant lesquelles un piège reste sur la route
const ENCRE_DUREE := 3.0
const ENCRE_PORTEE := 80.0
const ONDE_DELAI := 1.1       # secondes entre l'avertissement et l'onde
const ONDE_RAYON := 15.0
const CHARGE_DUREE := 2.0
const BOUCLIER_DUREE := 4.0

const CHAPITRES := [
	{
		"circuit": 0,  # Le Verger
		"boss": {"nom": "Gros Ver", "allure": "ver", "couleur": ["#9ccc65", "#6d4c41"], "vie": 3, "niveau": 0.97,
			"rythme": 6.0, "attaques": ["flaque"],
			"defi": "Miam, des fruits bien mûrs ! Vous ne passerez pas mon verger.",
			"battu": "Aïe aïe aïe ! Je retourne dans ma pomme..."},
	},
	{
		"circuit": 1,  # Le Grand Huit
		"boss": {"nom": "Sergent Guêpe", "allure": "guepe", "couleur": ["#fdd835", "#212121"], "vie": 3, "niveau": 0.99,
			"rythme": 5.5, "attaques": ["tir", "charge"],
			"defi": "Garde-à-vous ! Mes dards piquent plus fort que tes pépins.",
			"battu": "Bzzz... Repli ! Repli !"},
	},
	{
		"circuit": 2,  # La Comète
		"boss": {"nom": "Astro-Navet", "allure": "navet", "couleur": ["#ba68c8", "#455a64"], "vie": 4, "niveau": 1.0,
			"rythme": 5.5, "attaques": ["pluie", "tir"],
			"defi": "Dans l'espace, personne ne t'entendra déraper.",
			"battu": "Houston, on a un pépin !"},
	},
	{
		"circuit": 3,  # Le Grand Pic
		"boss": {"nom": "Yéti Givré", "allure": "yeti", "couleur": ["#eceff1", "#4fc3f7"], "vie": 4, "niveau": 1.0,
			"rythme": 5.0, "attaques": ["mine", "pluie", "charge"],
			"defi": "GROOAR ! Ma montagne, mes boules de neige !",
			"battu": "Brrr... Yéti a froid aux pieds."},
	},
	{
		"circuit": 4,  # La Grotte aux Cristaux
		"boss": {"nom": "Comtesse Chauve-Souris", "allure": "chauve-souris", "couleur": ["#5e35b1", "#263238"], "vie": 4, "niveau": 1.01,
			"rythme": 5.0, "attaques": ["pluie", "bouclier", "tir"],
			"defi": "Dans le noir, c'est moi qui vois le mieux, mon petit fruit.",
			"battu": "Mes cristaux ! Éteignez la lumière !"},
	},
	{
		"circuit": 5,  # La Pizza Géante
		"boss": {"nom": "Chef Piment", "allure": "piment", "couleur": ["#e53935", "#fafafa"], "vie": 5, "niveau": 1.02,
			"rythme": 4.5, "attaques": ["flaque", "mine", "charge"],
			"defi": "Ma pizza est BRÛLANTE ! Et toi, tu vas finir en garniture.",
			"battu": "Mamma mia, c'est trop épicé même pour moi !"},
	},
	{
		"circuit": 6,  # L'Aquarium
		"boss": {"nom": "Poulpe Encre", "allure": "poulpe", "couleur": ["#ec407a", "#1565c0"], "vie": 5, "niveau": 1.02,
			"rythme": 4.5, "attaques": ["encre", "tir", "bouclier"],
			"defi": "Huit bras pour conduire, et de l'encre plein les yeux !",
			"battu": "Blub blub... Je me cache dans mon château."},
	},
	{
		"circuit": 7,  # Le Frigo
		"boss": {"nom": "Baron Glaçon", "allure": "glacon", "couleur": ["#81d4fa", "#1e88e5"], "vie": 5, "niveau": 1.03,
			"rythme": 4.5, "attaques": ["mine", "onde", "pluie"],
			"defi": "Ici, on reste au frais. Tu vas glisser, petit fruit !",
			"battu": "Je fonds... Je fonds de honte !"},
	},
	{
		"circuit": 8,  # Le Potager Géant
		"boss": {"nom": "Le Grand Mixeur", "allure": "mixeur", "couleur": ["#b0bec5", "#c62828"], "vie": 6, "niveau": 1.04,
			"rythme": 4.0, "attaques": ["onde", "tir", "charge", "pluie", "bouclier"],
			"defi": "VRRRR ! Fruits détectés. Recette du jour : SMOOTHIE.",
			"battu": "Erreur... Erreur... Couvercle mal fermé... Bzzt."},
	},
]
