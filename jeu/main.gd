# Le chef d'orchestre : le menu, le lancement d'une course, le classement.
extends Node

const R = preload("res://donnees/reglages.gd")
const Circuits = preload("res://donnees/circuits.gd")
const Pilotes = preload("res://donnees/pilotes.gd")
const Vehicules = preload("res://donnees/vehicules.gd")
const Defis = preload("res://donnees/defis.gd")
const Modes = preload("res://donnees/modes.gd")
const Course = preload("res://jeu/course.gd")
const Decor = preload("res://jeu/decor.gd")
const Fruit = preload("res://jeu/fruit.gd")
const Defi = preload("res://jeu/defi.gd")
const Magasin = preload("res://jeu/magasin.gd")
const Skate = preload("res://jeu/skate.gd")
const Fleche = preload("res://jeu/fleche.gd")
const S = preload("res://donnees/skate.gd")
const Coupes = preload("res://donnees/coupes.gd")
const Coupe = preload("res://jeu/coupe.gd")
const H = preload("res://donnees/histoire.gd")
const Histoire = preload("res://jeu/histoire.gd")
const Boss = preload("res://jeu/boss.gd")
const Meteo = preload("res://donnees/meteo.gd")

# Les couleurs du menu : un fond bleu, des cartes blanches, des boutons bien colorés.
const FOND := Color("#1e6fe0")        # le bas du fond (le haut est plus clair)
const FOND_HAUT := Color("#3fb4ff")
const CARTE := Color("#ffffff")
const CARTE_CLAIRE := Color("#e4ebf7")  # les boutons au repos, les pastilles vides
const ACCENT := Color("#ff4b3e")        # le bouton principal
const JAUNE := Color("#ffd21f")         # ce qui est choisi, ce qui est gagné
const OR := Color("#e07f00")            # le jaune, quand c'est du texte sur une carte blanche
const TEXTE := Color("#1b2a4a")
const DISCRET := Color("#6b7a99")

const Polices = preload("res://jeu/polices.gd")
const Modeles = preload("res://jeu/modeles.gd")
const Sons = preload("res://jeu/sons.gd")
const Chapeaux = preload("res://donnees/chapeaux.gd")

var GRAS: Font = Polices.gras()     # les boutons, les petits titres
var TITRE: Font = Polices.titre()   # les grands titres
var rayures: TextureRect            # les rayures du fond, qui glissent doucement
var scene_titre: Node3D             # l'écran titre : sa scène en 3D
var titre_ecran: Control            # et ce qui est écrit dessus
var logo: Control
var defilants: Array = []           # le décor de l'écran titre, qui défile
var bolides: Array = []             # les karts de l'écran titre

var choix := {"joueurs": 1, "pilotes": [0, 1], "vehicules": [0, 0], "circuit": 0, "tours": 3, "avions": false, "onglet": 0, "epreuve": 1, "skate": false, "planches": [0, 0], "coupe": 0, "skins": [0, 0], "chapitre": -1, "meteo": "", "auto": false, "niveau": 1, "chapeaux": [0, 0]}
var menu: Control
var resultats: Control
var course: Node
var defi := {}             # le défi du jour, quand on est en train de le jouer
var grand_prix := {}       # la coupe en cours : son numéro, la course, les adversaires, les points
var aventure := {}         # l'histoire en cours : le numéro du chapitre, et si on en est au duel contre le boss
var tournants: Array = []  # les plateaux du menu, qui tournent pour montrer les pilotes
var angle := 0.0
var au_magasin := false     # true = on regarde le magasin au lieu du menu
var rayon_avions := false   # le rayon du magasin : les voitures ou les avions
var rayon_pilotes := false  # ou bien le rayon des pilotes à acheter
var rayon_chapeaux := false # ou celui des chapeaux
var sauteurs: Array = []    # les fruits du podium, qui sautent de joie
var en_demo := false

# Pour les essais automatiques (voir le README, partie « Vérifier »).
var essai_circuit := -1
var capture := ""
var essai_derapage := ""
var essai_bonus := ""
var essai_objet := ""   # avec --essai-bonus : l'objet à essayer ("chataigne", "citron", "piment"...)
var essai_trace := 0.0
var essai_raccourci := ""
var essai_secret := false
var essai_skate := ""
var essai_coupe := ""   # "-" = sans capture, sinon le fichier de la capture du classement final
var essai_duel := ""    # pareil, pour un duel contre un boss
var essai_meteo := ""   # pour les essais : la météo de toutes les courses
var essai_touches := false  # pour les essais : ouvrir l'écran des touches
var essai_tactile := false  # pour les essais : les boutons tactiles, pilotés à la souris
var essai_chapeau := false  # pour les essais : porter un chapeau sans l'avoir acheté
var musique := AudioStreamPlayer.new()


func _ready() -> void:
	get_window().title = R.TITRE
	# La police de tous les textes du jeu.
	ThemeDB.get_default_theme().default_font = Polices.corps()
	add_child(musique)
	var garde: Dictionary = Defi._lire()
	choix["auto"] = bool(garde.get("acceleration_auto", false))
	choix["niveau"] = clampi(int(garde.get("niveau", 1)), 0, R.NIVEAUX.size() - 1)
	if garde.get("chapeaux") is Array and garde["chapeaux"].size() == 2:
		choix["chapeaux"] = garde["chapeaux"].map(func(c): return clampi(int(c), 0, Chapeaux.CHAPEAUX.size() - 1))
	for option in OS.get_cmdline_user_args():
		if option == "--simulation":
			essai_circuit = 0
		elif option.begins_with("--simulation="):
			essai_circuit = int(option.trim_prefix("--simulation="))  # on commence à ce circuit
		elif option.begins_with("--capture="):
			capture = option.trim_prefix("--capture=")
		elif option.begins_with("--essai-bonus="):
			essai_bonus = option.trim_prefix("--essai-bonus=")
		elif option.begins_with("--essai-derapage="):
			essai_derapage = option.trim_prefix("--essai-derapage=")
		elif option.begins_with("--titre="):
			_montrer_titre()
			await get_tree().create_timer(1.5).timeout
			get_viewport().get_texture().get_image().save_png(option.trim_prefix("--titre="))
			get_tree().quit()
			return
		elif option.begins_with("--menu="):
			_montrer_menu()
			await get_tree().create_timer(1.0).timeout
			get_viewport().get_texture().get_image().save_png(option.trim_prefix("--menu="))
			get_tree().quit()
			return
		elif option.begins_with("--galerie="):
			_galerie(option.trim_prefix("--galerie="))
			return
		elif option.begins_with("--galerie-boss="):
			_galerie(option.trim_prefix("--galerie-boss="), true)
			return
		elif option.begins_with("--resultats="):
			var essai := {"touches": 1, "retours": 0, "tirs": 3, "cagettes": 2, "glisses": 0}
			defi = {"circuit": 0, "avions": false, "tours": 3, "regle": {"effet": ""}, "epreuve": Defi.du_circuit(0)[1]}
			_montrer_resultats([{"nom": "Pastek", "temps": 61.2, "humain": false}.merged(essai), {"nom": "Pépin", "temps": 63.9, "humain": true}.merged(essai), {"nom": "Mimi", "temps": -1.0, "humain": false}.merged(essai)])
			await get_tree().create_timer(1.0).timeout
			get_viewport().get_texture().get_image().save_png(option.trim_prefix("--resultats="))
			get_tree().quit()
			return
		elif option == "--defi":
			defi = Defi.du_jour()
			print("Défi du jour : ", defi)
		elif option == "--avions":
			choix["avions"] = true
		elif option.begins_with("--vehicule="):
			choix["vehicules"] = [int(option.trim_prefix("--vehicule=")), int(option.trim_prefix("--vehicule="))]
		elif option.begins_with("--circuit="):
			choix["circuit"] = int(option.trim_prefix("--circuit="))
		elif option == "--skate":
			choix["skate"] = true
		elif option.begins_with("--essai-skate="):
			choix["skate"] = true
			essai_skate = option.trim_prefix("--essai-skate=")
		elif option.begins_with("--essai-coupe"):
			# L'ordinateur joue une coupe entière à la place du joueur.
			essai_coupe = option.trim_prefix("--essai-coupe").trim_prefix("=")
			essai_coupe = "-" if essai_coupe == "" else essai_coupe
			choix["epreuve"] = Modes.EPREUVES.map(func(e): return e["cle"]).find("coupe")
		elif option.begins_with("--histoire="):
			# Le mode Histoire, au chapitre de ce numéro (0 = le premier).
			choix["epreuve"] = Modes.EPREUVES.map(func(e): return e["cle"]).find("histoire")
			choix["chapitre"] = int(option.trim_prefix("--histoire="))
		elif option == "--duel":
			aventure = {"chapitre": maxi(0, choix["chapitre"]), "duel": true}  # tout de suite le duel contre le boss
		elif option.begins_with("--essai-duel"):
			# L'ordinateur joue le duel à la place du joueur.
			essai_duel = option.trim_prefix("--essai-duel").trim_prefix("=")
			essai_duel = "-" if essai_duel == "" else essai_duel
			choix["epreuve"] = Modes.EPREUVES.map(func(e): return e["cle"]).find("histoire")
			aventure = {"chapitre": maxi(0, choix["chapitre"]), "duel": true}
		elif option.begins_with("--meteo="):
			essai_meteo = option.trim_prefix("--meteo=")
		elif option.begins_with("--skin="):
			choix["skins"] = [int(option.trim_prefix("--skin=")), int(option.trim_prefix("--skin=")) + 1]
		elif option.begins_with("--coupe="):
			choix["coupe"] = int(option.trim_prefix("--coupe="))
		elif option == "--secret":
			essai_secret = true
		elif option.begins_with("--essai-raccourci="):
			essai_raccourci = option.trim_prefix("--essai-raccourci=")
		elif option.begins_with("--epreuve="):
			choix["epreuve"] = int(option.trim_prefix("--epreuve="))
		elif option.begins_with("--pilote="):
			choix["pilotes"] = [int(option.trim_prefix("--pilote=")), 0]  # pour les essais : n'importe quel pilote, même pas acheté
		elif option.begins_with("--objet="):
			essai_objet = option.trim_prefix("--objet=")
		elif option.begins_with("--chapeau="):
			choix["chapeaux"] = [int(option.trim_prefix("--chapeau=")), int(option.trim_prefix("--chapeau="))]  # pour les essais
			essai_chapeau = true
		elif option == "--magasin-chapeaux":
			au_magasin = true
			rayon_chapeaux = true
		elif option == "--tactile":
			essai_tactile = true
			Input.emulate_touch_from_mouse = true
		elif option == "--touches":
			essai_touches = true
		elif option == "--magasin-pilotes":
			au_magasin = true
			rayon_pilotes = true
		elif option == "--magasin":
			au_magasin = true
			rayon_avions = choix["avions"]
		elif option.begins_with("--graines="):
			Magasin.gagner(int(option.trim_prefix("--graines=")))
		elif option.begins_with("--onglet="):
			choix["onglet"] = int(option.trim_prefix("--onglet="))
		elif option.begins_with("--joueurs="):
			choix["joueurs"] = int(option.trim_prefix("--joueurs="))
	if essai_circuit >= 0:
		_simuler()
	elif capture != "":
		_lancer(true)
	elif essai_tactile:
		_lancer(false)
	elif essai_coupe != "" or essai_duel != "":
		_lancer(false)
	elif essai_skate != "":
		# L'ordinateur fait une démonstration, et on écrit toutes ses figures.
		_lancer(true)
		en_demo = false  # pour voir aussi le record et les graines à la fin
		course.skateurs[0].bavard = true
		course.duree = 14.0
	elif essai_raccourci != "":
		# Le joueur 1 est posé à l'entrée du premier raccourci et roule tout droit.
		_lancer(false)
		course.scenario = func(_t: float) -> Array:
			return [Vector2(0.0, 1.0), [false, false, false, false]]
	elif essai_bonus != "":
		_lancer(false)
		# Le joueur 1 roule tout droit, saute à 1 s, puis tire et utilise son objet sans arrêt.
		course.scenario = func(t: float) -> Array:
			var clic := int(t * 4.0) % 2 == 0
			return [Vector2(0.0, 1.0), [false, t >= 1.0 and t < 1.2, t > 3.0 and clic, t > 3.0 and clic]]
	elif essai_derapage != "":
		_lancer(false)
		# Le joueur 1 accélère, dérape à droite de 2 s à 3 s en contre-braquant, relâche, puis lâche son boost à 4,5 s.
		course.scenario = func(t: float) -> Array:
			var volant := 0.0
			if t >= 2.0 and t < 2.1:
				volant = 1.0
			elif t >= 2.1 and t < 3.0:
				volant = -1.0
			return [Vector2(volant, 1.0), [t >= 2.0 and t < 3.0, false, false, false, t >= 4.5]]
	else:
		_montrer_titre()


# ── L'écran titre ────────────────────────────────────────────

# L'écran titre : les fruits foncent vers nous sur une route qui défile, sous le nom du jeu.
func _montrer_titre() -> void:
	_nettoyer()
	_jouer(R.MUSIQUE_MENU)
	scene_titre = Node3D.new()
	add_child(scene_titre)

	# Le ciel et le soleil.
	var bleu := ProceduralSkyMaterial.new()
	bleu.sky_top_color = Color(R.COULEUR_CIEL[0])
	bleu.sky_horizon_color = Color(R.COULEUR_CIEL[1])
	bleu.ground_horizon_color = Color(R.COULEUR_CIEL[1])
	bleu.ground_bottom_color = Color(R.COULEUR_HERBE[0])
	var ciel := Sky.new()
	ciel.sky_material = bleu
	var air := Environment.new()
	air.background_mode = Environment.BG_SKY
	air.sky = ciel
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("#dbe9ff")
	air.ambient_light_energy = 0.75
	air.fog_enabled = true
	air.fog_light_color = Color(R.COULEUR_CIEL[1])
	air.fog_density = 0.004
	var monde := WorldEnvironment.new()
	monde.environment = air
	scene_titre.add_child(monde)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-48, 150, 0)
	soleil.shadow_enabled = true
	soleil.light_color = Color("#fff4dc")
	scene_titre.add_child(soleil)

	# L'herbe et la route.
	var pre := PlaneMesh.new()
	pre.size = Vector2(900, 900)
	_poser_au_titre(pre, Color(R.COULEUR_HERBE[1]).darkened(0.12), Vector3(0, -0.05, 150))
	var route := BoxMesh.new()
	route.size = Vector3(15, 0.1, 700)
	_poser_au_titre(route, Color(R.COULEUR_ROUTE[0]), Vector3(0, -0.04, 150))
	# Ce qui défile : les pointillés, les vibreurs rouges et blancs, les arbres.
	var tiret := BoxMesh.new()
	tiret.size = Vector3(0.4, 0.04, 4.0)
	var bloc := BoxMesh.new()
	bloc.size = Vector3(1.0, 0.24, 5.0)
	for i in 24:
		defilants.append(_poser_au_titre(tiret, Color(R.COULEUR_LIGNES[1]), Vector3(0, 0.03, -20.0 + i * 10.0)))
		for cote: float in [-1.0, 1.0]:
			defilants.append(_poser_au_titre(bloc, Color(R.COULEUR_BARRIERES[i % 2]), Vector3(cote * 8.0, 0.08, -20.0 + i * 10.0)))
	var arbres := ["nature/CommonTree_1", "nature/PineTree_2", "nature/CommonTree_3", "potager/Apple_4", "nature/BirchTree_1", "nature/PineTree_4", "nature/CommonTree_5", "potager/Orange_4"]
	for i in 26:
		var cote := -1.0 if i % 2 == 0 else 1.0
		var ou := Vector3(cote * (13.0 + (i * 7) % 23), 0, -20.0 + i * 9.2)
		defilants.append(Modeles.poser(scene_titre, arbres[i % arbres.size()], Modeles.ici(ou, i * 1.3, 2.6 + (i % 3) * 0.6)))

	# Les fruits, en flèche : [numéro du pilote, numéro du véhicule, où].
	for b in [[0, 0, Vector3(0, 0, -1.0)], [4, 2, Vector3(-3.7, 0, 1.2)], [2, 1, Vector3(3.7, 0, 1.2)], [3, 5, Vector3(-7.2, 0, 4.0)], [5, 0, Vector3(7.2, 0, 4.0)], [1, 4, Vector3(0, 0, 6.0)]]:
		var kart: Node3D = Fruit.creer(Pilotes.PILOTES[b[0]], Vehicules.VEHICULES[b[1]])
		kart.position = b[2]
		scene_titre.add_child(kart)
		bolides.append(kart)
	var camera := Camera3D.new()
	camera.fov = 48.0
	scene_titre.add_child(camera)
	camera.position = Vector3(0, 1.9, -12.5)
	camera.look_at(Vector3(0, 2.7, 0))
	camera.current = true

	# Le nom du jeu, et le bouton pour jouer.
	titre_ecran = Control.new()
	titre_ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(titre_ecran)
	logo = VBoxContainer.new()
	logo.add_theme_constant_override("separation", -34)
	logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	logo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	logo.offset_top = 22
	titre_ecran.add_child(logo)
	var mots: Array = R.TITRE.split(" ", false, 1)
	for i in mots.size():
		var mot := _texte(logo, str(mots[i]), 150 if i == 0 else 100, Color.WHITE if i > 0 else JAUNE.lightened(0.1), true)
		mot.add_theme_color_override("font_color", JAUNE if i == 0 else Color.WHITE)
		mot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mot.add_theme_color_override("font_outline_color", TEXTE)
		mot.add_theme_constant_override("outline_size", 26 if i == 0 else 20)
		mot.add_theme_color_override("font_shadow_color", Color(TEXTE, 0.55))
		mot.add_theme_constant_override("shadow_offset_y", 10)
		mot.add_theme_constant_override("shadow_offset_x", 0)
		mot.add_theme_constant_override("shadow_outline_size", 26 if i == 0 else 20)
	var bas := VBoxContainer.new()
	bas.add_theme_constant_override("separation", 10)
	bas.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bas.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bas.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bas.offset_bottom = -16
	titre_ecran.add_child(bas)
	var jouer := _bouton("Jouer", ACCENT, Color.WHITE, 36)
	jouer.custom_minimum_size.x = 280
	jouer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	jouer.pressed.connect(_montrer_menu)
	bas.add_child(jouer)
	jouer.grab_focus()
	var astuce := _texte(bas, "Clique, ou appuie sur Entrée", 17, Color.WHITE, true)
	astuce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	astuce.add_theme_color_override("font_color", Color.WHITE)
	astuce.add_theme_color_override("font_outline_color", TEXTE)
	astuce.add_theme_constant_override("outline_size", 8)


func _poser_au_titre(forme: Mesh, couleur: Color, ou: Vector3) -> MeshInstance3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	var m := MeshInstance3D.new()
	m.mesh = forme
	m.material_override = matiere
	m.position = ou
	scene_titre.add_child(m)
	return m


# Sur l'écran titre, n'importe quelle touche ou n'importe quel bouton de manette lance le menu.
func _unhandled_input(evenement: InputEvent) -> void:
	if scene_titre != null and is_instance_valid(scene_titre) and (evenement is InputEventKey or evenement is InputEventJoypadButton) and evenement.is_pressed():
		_montrer_menu()
	# Échap arrête la course et revient au menu.
	elif course != null and is_instance_valid(course) and evenement is InputEventKey and evenement.is_pressed() and evenement.physical_keycode == KEY_ESCAPE:
		_montrer_menu()


# L'écran titre bouge : le décor défile, les karts se balancent, le nom du jeu respire.
func _animer_le_titre(dt: float) -> void:
	for d in defilants:
		d.position.z += 26.0 * dt
		if d.position.z > 220.0:
			d.position.z -= 240.0
	for i in bolides.size():
		var kart: Node3D = bolides[i]
		kart.position.y = 0.06 * absf(sin(angle * 9.0 + i * 1.7))
		kart.position.x += sin(angle * 1.3 + i * 2.1) * 0.25 * dt
		kart.rotation.z = sin(angle * 1.3 + i * 2.1 + 1.0) * 0.04
		kart.rotation.y = sin(angle * 1.3 + i * 2.1 + 1.6) * 0.07
		for roue in kart.get_meta("roues", []):
			roue.rotate_x(-26.0 * dt / 0.34)
	logo.pivot_offset = logo.size / 2.0
	logo.rotation = deg_to_rad(-3.0 + sin(angle * 1.4) * 1.2)
	logo.scale = Vector2.ONE * (1.0 + 0.025 * sin(angle * 2.8))


# ── Le menu ──────────────────────────────────────────────────

func _montrer_menu() -> void:
	_nettoyer()
	_jouer(R.MUSIQUE_MENU)
	defi = {}
	grand_prix = {}
	aventure = {}
	tournants.clear()
	menu = _fond()
	var marge := MarginContainer.new()
	marge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for cote in ["left", "right"]:
		marge.add_theme_constant_override("margin_" + cote, 28)
	for cote in ["top", "bottom"]:
		marge.add_theme_constant_override("margin_" + cote, 18)
	menu.add_child(marge)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	marge.add_child(page)
	if au_magasin:
		_montrer_le_magasin(page)
		return
	# Certaines épreuves ne se jouent qu'en kart, ou qu'à un seul joueur.
	var epreuve: Dictionary = Modes.EPREUVES[choix["epreuve"]]
	if not epreuve["avions"] and not choix["skate"]:
		choix["avions"] = false
	if epreuve["seul"] and not choix["skate"]:
		choix["joueurs"] = 1
	# Si le véhicule choisi n'est pas (ou plus) dans le garage, on reprend le premier.
	for j in 2:
		if not Magasin.possede(choix["vehicules"][j], choix["avions"]):
			choix["vehicules"][j] = 0

	# En haut : le titre, puis le mode, le nombre de joueurs et le nombre de tours.
	var haut := _bandeau(page, true)
	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 12)
	haut.add_child(entete)
	var nom_du_jeu := _texte(entete, R.TITRE, 32, TEXTE, true)
	nom_du_jeu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texte(entete, "%d graines" % Magasin.graines(), 17, JAUNE, true).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var boutique := _bouton("Magasin", CARTE_CLAIRE, JAUNE, 17)
	boutique.pressed.connect(func():
		au_magasin = true
		rayon_avions = choix["avions"]
		_montrer_menu())
	entete.add_child(boutique)
	_reglette(entete, "Mode", ["Karts", "Avions", "Skate"], 2 if choix["skate"] else (1 if choix["avions"] else 0), func(i):
		choix["avions"] = i == 1
		choix["skate"] = i == 2)
	_reglette(entete, "Joueurs", ["1", "2"], choix["joueurs"] - 1, func(i): choix["joueurs"] = i + 1)
	if choix["skate"]:
		_menu_du_skate(page)
		return
	var en_coupe: bool = epreuve["cle"] == "coupe"
	var en_histoire: bool = epreuve["cle"] == "histoire"
	if not en_coupe and not en_histoire:
		_reglette(entete, "Tours", R.CHOIX_DE_TOURS.map(func(t): return str(t)), R.CHOIX_DE_TOURS.find(choix["tours"]), func(i): choix["tours"] = R.CHOIX_DE_TOURS[i])

	# Juste dessous : l'épreuve, et sa règle.
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 16)
	haut.add_child(ligne)
	_reglette(ligne, "Épreuve", Modes.EPREUVES.map(func(e): return e["nom"]), choix["epreuve"], func(i): choix["epreuve"] = i)
	var regle := _texte(ligne, epreuve["texte"] + ("" if epreuve["avions"] else " (En kart seulement.)"), 14, DISCRET)
	regle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	regle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	regle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# Au milieu : une carte par joueur, puis le circuit et le défi du jour.
	var corps := HBoxContainer.new()
	corps.add_theme_constant_override("separation", 14)
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(corps)
	for j in choix["joueurs"]:
		_carte_du_joueur(corps, j)
	var droite := VBoxContainer.new()
	droite.add_theme_constant_override("separation", 14)
	droite.custom_minimum_size.x = 400 if choix["joueurs"] == 1 else 340
	corps.add_child(droite)
	if en_coupe:
		_carte_de_la_coupe(droite)  # les défis n'ont rien à voir avec les coupes : on ne les montre pas
	elif en_histoire:
		_carte_de_l_histoire(droite)
	else:
		_carte_du_circuit(droite)
		_carte_des_defis(droite)

	# En bas : le rappel des touches et le bouton pour partir.
	var pied := _bandeau(page)
	var touches := _bouton("Les touches", CARTE_CLAIRE, TEXTE, 17)
	touches.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	touches.pressed.connect(_montrer_les_touches)
	pied.add_child(touches)
	var vide := Control.new()
	vide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pied.add_child(vide)
	var ferme := ""
	if not en_coupe and not en_histoire and not _circuit_ouvert(choix["circuit"]):
		ferme = "Circuit fermé"
	if en_coupe and not Coupe.ouverte(Coupes.COUPES[choix["coupe"]]):
		ferme = "Coupe fermée"
	if en_histoire and not Histoire.ouvert(choix["chapitre"]):
		ferme = "Chapitre fermé"
	if ferme != "":
		var fermee := _bouton(ferme, CARTE_CLAIRE, DISCRET, 26)
		fermee.disabled = true
		fermee.add_theme_color_override("font_disabled_color", DISCRET)
		fermee.add_theme_stylebox_override("disabled", fermee.get_theme_stylebox("normal"))
		pied.add_child(fermee)
		return
	var depart := "Démarrer la coupe" if en_coupe else "Démarrer la course"
	if en_histoire:
		var boss: Dictionary = H.CHAPITRES[choix["chapitre"]]["boss"]
		depart = ("Défier " + boss["nom"]) if Histoire.qualifie(choix["chapitre"]) else "Démarrer le chapitre"
	# L'accélération automatique : le kart avance tout seul, il ne reste qu'à tourner.
	if not choix["avions"]:
		_reglette(pied, "Accélérer", ["Flèche", "Tout seul"], 1 if choix["auto"] else 0, func(i):
			choix["auto"] = i == 1
			var tout := Defi._lire()
			tout["acceleration_auto"] = choix["auto"]
			Defi._ecrire(tout))
	# La difficulté : la vitesse des ordinateurs et des boss, et le nombre d'obstacles.
	_reglette(pied, "Niveau", R.NIVEAUX.map(func(n): return n["nom"]), choix["niveau"], func(i):
		choix["niveau"] = i
		var tout := Defi._lire()
		tout["niveau"] = i
		Defi._ecrire(tout))
	var demarrer := _bouton(depart, ACCENT, Color.WHITE, 26)
	demarrer.pressed.connect(func(): _lancer(false))
	pied.add_child(demarrer)
	demarrer.grab_focus()
	if essai_touches:
		_montrer_les_touches()


# Joue-t-on sur un écran tactile (une tablette) ? Alors la course affiche ses boutons à l'écran.
func _tactile() -> bool:
	return essai_tactile or DisplayServer.is_touchscreen_available()


# Un circuit peut être fermé tant qu'on n'a pas battu assez de boss (clé "boss" dans donnees/circuits.gd).
func _circuit_ouvert(numero: int) -> bool:
	return Histoire.battus() >= int(Circuits.CIRCUITS[numero].get("boss", 0))


# Le chapeau que porte un joueur : celui qu'il a choisi, s'il est bien à lui ({} = aucun).
func _chapeau_du_joueur(j: int) -> Dictionary:
	var chapeau: Dictionary = Chapeaux.CHAPEAUX[choix["chapeaux"][j]]
	return chapeau if chapeau["forme"] != "" and (Magasin.possede_chapeau(chapeau) or essai_chapeau) else {}


# ── L'écran des touches ──────────────────────────────────────

const FLECHES := {"↑": Vector2.UP, "↓": Vector2.DOWN, "←": Vector2.LEFT, "→": Vector2.RIGHT}
const COULEURS_TOUCHES := {"conduire": "#42a5f5", "sauter": "#66bb6a", "utiliser": "#ffa726", "boost": "#ef5350"}

# Le clavier dessiné, avec les touches du jeu en couleur. Il s'ouvre par-dessus le menu.
func _montrer_les_touches() -> void:
	var voile := ColorRect.new()
	voile.color = Color(TEXTE, 0.6)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.add_child(centre)
	var carte := _carte(centre, "Les touches")
	var deux: bool = choix["joueurs"] == 2
	# Ce que fait chaque touche : [l'action, le numéro du joueur ("" = tout seul)].
	var roles := {}
	for t in ["↑", "↓", "←", "→"]:
		roles[t] = ["conduire", "1" if deux else ""]
	for t in ["Z", "Q", "S", "D"]:
		roles[t] = ["conduire", "2" if deux else ""]
	roles["K"] = ["sauter", "1" if deux else ""]
	roles["L"] = ["utiliser", "1" if deux else ""]
	roles["M"] = ["boost", "1" if deux else ""]
	roles["Espace"] = ["sauter", "2" if deux else ""]
	roles["C"] = ["utiliser", "2" if deux else ""]
	roles["V"] = ["boost", "2" if deux else ""]
	if not deux:
		roles["Entrée"] = ["utiliser", ""]
	var rangees := [
		["A", "Z", "E", "R", "T", "Y", "U", "I", "O", "P", "Entrée"],
		["Q", "S", "D", "F", "G", "H", "J", "K", "L", "M", ""],
		["W", "X", "C", "V", "B", "N", ",", ";", ":", "↑", ""],
		["", "", "Espace", "", "←", "↓", "→"],
	]
	var clavier := VBoxContainer.new()
	clavier.add_theme_constant_override("separation", 6)
	carte.add_child(clavier)
	for r in rangees.size():
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)
		clavier.add_child(ligne)
		# Chaque rangée d'un clavier est un peu décalée par rapport à celle du dessus.
		var decalage := Control.new()
		decalage.custom_minimum_size.x = [0, 16, 40, 0][r]
		ligne.add_child(decalage)
		for nom in rangees[r]:
			var touche := PanelContainer.new()
			touche.custom_minimum_size = Vector2(52, 46)
			if nom == "Espace":
				touche.custom_minimum_size.x = 52 * 6 + 30
			elif nom == "Entrée":
				touche.custom_minimum_size.x = 96
			elif nom == "" and r == 3:
				touche.custom_minimum_size.x = 62
			var style := StyleBoxFlat.new()
			style.set_corner_radius_all(10)
			style.bg_color = CARTE_CLAIRE
			style.border_width_bottom = 4
			style.border_color = CARTE_CLAIRE.darkened(0.15)
			var encre := DISCRET
			if roles.has(nom):
				style.bg_color = Color(COULEURS_TOUCHES[roles[nom][0]])
				style.border_color = style.bg_color.darkened(0.25)
				encre = Color.WHITE
			if nom == "":
				style.bg_color = Color(0, 0, 0, 0)
				style.border_color = Color(0, 0, 0, 0)
			touche.add_theme_stylebox_override("panel", style)
			ligne.add_child(touche)
			var lettre := _texte(touche, nom + ((" · J" + roles[nom][1]) if roles.has(nom) and roles[nom][1] != "" and nom.length() > 1 else ""), 17, encre, true)
			lettre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lettre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if FLECHES.has(nom):
				# Les flèches sont dessinées : les polices du jeu n'en ont pas.
				lettre.text = ""
				touche.add_child(Fleche.creer(FLECHES[nom], 9.0, encre))
	# La légende : une pastille de couleur par action.
	var en_avion: bool = choix["avions"]
	var legende := GridContainer.new()
	legende.columns = 2
	legende.add_theme_constant_override("h_separation", 12)
	legende.add_theme_constant_override("v_separation", 8)
	carte.add_child(legende)
	for ligne in [
			["conduire", "Piloter : gauche et droite pour tourner, haut pour piquer, bas pour monter." if en_avion else "Conduire : haut pour avancer, bas pour freiner, gauche et droite pour tourner."],
			["sauter", "Freiner." if en_avion else "Sauter. Si on la tient en tournant : déraper (et gagner un turbo en la lâchant)."],
			["utiliser", "Utiliser son objet. Si on n'en a pas : tirer un pépin."],
			["boost", "Lâcher le boost, quand la jauge en bas à droite est remplie."]]:
		var pastille := Panel.new()
		pastille.custom_minimum_size = Vector2(34, 24)
		pastille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var rond := StyleBoxFlat.new()
		rond.bg_color = Color(COULEURS_TOUCHES[ligne[0]])
		rond.set_corner_radius_all(8)
		pastille.add_theme_stylebox_override("panel", rond)
		legende.add_child(pastille)
		_texte(legende, ligne[1], 16, TEXTE)
	var plus := "À deux : le joueur 1 a les flèches et K, L, M. Le joueur 2 a Z, Q, S, D et Espace, C, V." if deux else "Tout seul, on a le choix : les flèches avec Espace, C, V (main gauche), ou bien Z, Q, S, D avec K, L, M (main droite)."
	if _tactile():
		plus = "Sur tablette : pendant la course, les boutons sont sur l'écran (flèches et frein à gauche, Saut, Objet et Boost à droite), et le kart accélère tout seul.\n" + plus
	var note := _texte(carte, plus + "\nManette : stick pour tourner, A accélérer, B freiner, LB sauter, RB déraper, X pépin, Y objet, gâchette gauche boost.", 14, DISCRET)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 640
	var fermer := _bouton("J'ai compris !", ACCENT, Color.WHITE, 22)
	fermer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fermer.pressed.connect(voile.queue_free)
	carte.add_child(fermer)
	fermer.grab_focus()


# Le menu du mode Skate : les joueurs à gauche, les règles et les figures à droite.
func _menu_du_skate(page: Control) -> void:
	var corps := HBoxContainer.new()
	corps.add_theme_constant_override("separation", 14)
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(corps)
	for j in choix["joueurs"]:
		_carte_du_joueur(corps, j)

	var carte := _carte(corps, "Le skatepark des fruits")
	carte.get_parent().custom_minimum_size.x = 430 if choix["joueurs"] == 1 else 380
	var regle := _texte(carte, "Tu as %d minutes pour marquer le plus de points en faisant des figures. Tout ce que tu enchaînes sans retoucher le sol forme un combo : les points sont multipliés par le nombre de figures. Si tu tombes, le combo est perdu !" % int(S.DUREE / 60.0), 15, TEXTE)
	regle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texte(carte, "LES FIGURES", 13, DISCRET, true)
	var figures := GridContainer.new()
	figures.columns = 2
	figures.add_theme_constant_override("h_separation", 14)
	figures.add_theme_constant_override("v_separation", 5)
	carte.add_child(figures)
	for ligne in [
			["toupie", "en l'air, gauche ou droite", "par demi-tour"],
			["salto", "en l'air, haut ou bas", "par tour complet"],
			["tonneau", "en l'air, le bouton tonneau", ""],
			["attrape", "en l'air, tenir le bouton attraper", "par seconde"],
			["glissade", "retomber sur une barre", "par seconde"],
			["grand_saut", "sauter très haut", "par mètre"]]:
		var figure: Dictionary = S.FIGURES[ligne[0]]
		_texte(figures, figure["nom"], 16, JAUNE, true)
		_texte(figures, "%s — %d points %s" % [ligne[1], figure["points"], ligne[2]], 14, DISCRET)
	var meilleur := int(Defi.record("Skatepark").get("temps", 0))
	var bas := _texte(carte, ("Ton record : %d points" % meilleur) if meilleur > 0 else "Pas encore de record : à toi de jouer !", 18, JAUNE, true)
	bas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bas.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM

	var pied := _bandeau(page)
	var aide := _texte(pied, _aide(), 15, DISCRET)
	aide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aide.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var demarrer := _bouton("Démarrer la session", ACCENT, Color.WHITE, 26)
	demarrer.pressed.connect(func(): _lancer(false))
	pied.add_child(demarrer)
	demarrer.grab_focus()


func _aide() -> String:
	if choix["skate"]:
		if choix["joueurs"] == 2:
			return "Joueur 1 : les flèches. K sauter, L tonneau, M attraper.   Joueur 2 : Z Q S D. Espace sauter, C tonneau, V attraper.\nEn l'air : gauche et droite pour la toupie, haut et bas pour le salto. Il faut finir ses figures avant de retomber !"
		return "Rouler : les flèches ou Z Q S D (haut pour pousser, bas pour freiner). Espace sauter, C tonneau, V attraper la planche.\nEn l'air : gauche et droite pour la toupie, haut et bas pour le salto. Il faut finir ses figures avant de retomber !"
	if choix["avions"]:
		var vol := "Traverse les anneaux dans l'ordre : le prochain est entouré de jaune. L'avion avance tout seul. Haut = piquer, Bas = monter.\n"
		if choix["joueurs"] == 2:
			return vol + "Joueur 1 : les flèches, K freiner, L objet ou pépin, M boost.   Joueur 2 : Z Q S D, Espace freiner, C objet ou pépin, V boost."
		return vol + "Les flèches pour piloter. Espace freiner, C utiliser l'objet ou tirer un pépin, V lâcher le boost."
	if choix["joueurs"] == 2:
		return "Joueur 1 : flèches, K sauter (tenue en tournant : déraper), L objet ou pépin, M boost.\nJoueur 2 : Z Q S D, Espace sauter ou déraper, C objet ou pépin, V boost."
	return "Flèches : conduire.   Espace : sauter (la tenir en tournant : déraper).\nC : objet ou pépin.   V : boost, quand la jauge est remplie."


# La carte d'un joueur : son pilote et son véhicule qui tournent, les flèches pour en changer,
# et les points de vitesse, d'accélération et de maniabilité.
func _carte_du_joueur(parent: Control, j: int) -> void:
	var carte := _carte(parent, "Joueur %d" % (j + 1) if choix["joueurs"] == 2 else "Ton pilote")
	carte.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pilote: Dictionary = Pilotes.PILOTES[choix["pilotes"][j]]
	var avec_skins := Coupe.cadeau_gagne("skins")
	if avec_skins:
		pilote = Coupe.habiller(pilote, choix["skins"][j])
	var vehicule: Dictionary = Vehicules.VEHICULES[choix["vehicules"][j]]
	if choix["skate"]:
		vehicule = S.PLANCHES[choix["planches"][j]]

	var chapeau := _chapeau_du_joueur(j)
	_apercu(carte, pilote.merged({"chapeau": chapeau}, true) if not chapeau.is_empty() else pilote, vehicule, choix["avions"] and not choix["skate"])

	_selecteur(carte, pilote["nom"], Color(pilote["couleur"]).lightened(0.2), 28,
		func(): choix["pilotes"][j] = _pilote_voisin(choix["pilotes"][j], -1),
		func(): choix["pilotes"][j] = _pilote_voisin(choix["pilotes"][j], 1))
	if avec_skins:
		# Un cadeau de la coupe : les skins changent les couleurs du pilote.
		var skins := Coupes.SKINS.size()
		_selecteur(carte, "Skin : " + Coupes.SKINS[choix["skins"][j]]["nom"], TEXTE, 18,
			func(): choix["skins"][j] = (choix["skins"][j] + skins - 1) % skins,
			func(): choix["skins"][j] = (choix["skins"][j] + 1) % skins)
	# Les chapeaux achetés au magasin (les pilotes du magasin n'en portent pas).
	var coiffes: Array = range(Chapeaux.CHAPEAUX.size()).filter(func(c): return Magasin.possede_chapeau(Chapeaux.CHAPEAUX[c]) or essai_chapeau)
	if coiffes.size() > 1 and not pilote.has("prix") and not choix["skate"]:
		var rang_chapeau: int = maxi(0, coiffes.find(choix["chapeaux"][j]))
		_selecteur(carte, "Chapeau : " + str(Chapeaux.CHAPEAUX[coiffes[rang_chapeau]]["nom"]).to_lower(), DISCRET, 15,
			func(): _choisir_un_chapeau(j, coiffes[(rang_chapeau + coiffes.size() - 1) % coiffes.size()]),
			func(): _choisir_un_chapeau(j, coiffes[(rang_chapeau + 1) % coiffes.size()]), 34)
	if choix["skate"]:
		# En skate, on choisit seulement sa planche : elles roulent toutes pareil.
		var planches: int = S.PLANCHES.size()
		_selecteur(carte, vehicule["nom"], TEXTE, 20,
			func(): choix["planches"][j] = (choix["planches"][j] + planches - 1) % planches,
			func(): choix["planches"][j] = (choix["planches"][j] + 1) % planches)
		return
	# On ne peut choisir que les véhicules de son garage (les autres s'achètent au magasin).
	var garage: Array = Magasin.garage(choix["avions"])
	var rang: int = maxi(0, garage.find(choix["vehicules"][j]))
	_selecteur(carte, vehicule["avion"] if choix["avions"] else vehicule["nom"], TEXTE, 20,
		func(): choix["vehicules"][j] = garage[(rang + garage.size() - 1) % garage.size()],
		func(): choix["vehicules"][j] = garage[(rang + 1) % garage.size()])

	# Les points : ceux du pilote, plus ou moins ceux du véhicule.
	var points := GridContainer.new()
	points.columns = 2
	points.add_theme_constant_override("h_separation", 14)
	points.add_theme_constant_override("v_separation", 6)
	points.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	carte.add_child(points)
	for qualite in [["Vitesse", "vitesse"], ["Accélération", "acceleration"], ["Maniabilité", "maniabilite"]]:
		_texte(points, qualite[0], 15, DISCRET)
		_pastilles(points, pilote[qualite[1]] + vehicule[qualite[1]], 6, JAUNE)


# Le pilote suivant (sens = 1) ou précédent (sens = -1), en sautant ceux qu'il faut gagner en coupe.
func _pilote_voisin(numero: int, sens: int) -> int:
	var nombre := Pilotes.PILOTES.size()
	for pas in range(1, nombre + 1):
		var voisin := (numero + sens * pas + nombre * pas) % nombre
		if Coupe.debloque(Pilotes.PILOTES[voisin]) and Magasin.possede_pilote(Pilotes.PILOTES[voisin]):
			return voisin
	return numero


# Montre un pilote dans son véhicule, en 3D, sur un plateau qui tourne.
# etroit : true quand la carte est plus haute que large (au magasin).
func _apercu(parent: Control, pilote: Dictionary, vehicule: Dictionary, en_avion: bool, etroit := false) -> void:
	_plateau(parent, Fruit.creer(pilote, vehicule, en_avion), Color(pilote["couleur"]), en_avion, etroit)


# Le plateau qui tourne, avec ce qu'on pose dessus : un pilote dans son véhicule, ou un boss.
# grand : true pour ce qui prend de la place (un avion, un boss), la caméra recule.
# boss : true pour un boss, plus haut qu'un pilote.
func _plateau(parent: Control, modele: Node3D, couleur: Color, grand: bool, etroit := false, boss := false) -> void:
	var cadre := SubViewportContainer.new()
	cadre.stretch = true
	cadre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(cadre)
	var scene := SubViewport.new()
	scene.own_world_3d = true
	scene.transparent_bg = true
	scene.msaa_3d = Viewport.MSAA_4X
	cadre.add_child(scene)
	var air := Environment.new()
	air.background_mode = Environment.BG_CLEAR_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("#dfe6ff")
	air.ambient_light_energy = 0.8
	var monde := WorldEnvironment.new()
	monde.environment = air
	scene.add_child(monde)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-45, 150, 0)
	scene.add_child(soleil)
	var plateau := Node3D.new()
	scene.add_child(plateau)
	tournants.append(plateau)
	var socle := CylinderMesh.new()
	socle.top_radius = 5.4 if grand else (3.3 if boss else 2.7)
	socle.bottom_radius = socle.top_radius + 0.2
	socle.height = 0.2
	var disque := MeshInstance3D.new()
	disque.mesh = socle
	var teinte := StandardMaterial3D.new()
	teinte.albedo_color = couleur.lerp(CARTE, 0.55)
	disque.material_override = teinte
	disque.position.y = -0.5 if grand else -0.1
	plateau.add_child(disque)
	plateau.add_child(modele)
	var camera := Camera3D.new()
	camera.fov = 40.0
	scene.add_child(camera)
	camera.position = Vector3(0, 4.0, -11.5) if grand else Vector3(0, 2.7, -6.8)
	camera.look_at(Vector3(0, 1.1, 0))
	if boss:
		camera.position = Vector3(0, 3.6, -9.4)
		camera.look_at(Vector3(0, 1.75, 0))
	if etroit:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.fov = 46.0 if grand else 33.0


# ── Le magasin ───────────────────────────────────────────────

# Le magasin a deux rayons : les voitures et les avions. On paie avec les graines gagnées en course.
func _montrer_le_magasin(page: Control) -> void:
	var entete := _bandeau(page)
	var nom_du_rayon := _texte(entete, "Le magasin", 34, TEXTE, true)
	nom_du_rayon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var graines: int = Magasin.graines()
	_texte(entete, "%d graines" % graines, 20, JAUNE, true).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_reglette(entete, "Rayon", ["Voitures", "Avions", "Pilotes", "Chapeaux"], 3 if rayon_chapeaux else (2 if rayon_pilotes else (1 if rayon_avions else 0)), func(i):
		rayon_avions = i == 1
		rayon_pilotes = i == 2
		rayon_chapeaux = i == 3)
	var retour := _bouton("Retour au menu", ACCENT, Color.WHITE, 17)
	retour.pressed.connect(func():
		au_magasin = false
		_montrer_menu())
	entete.add_child(retour)

	if rayon_pilotes:
		_rayon_des_pilotes(page, graines)
		return
	if rayon_chapeaux:
		_rayon_des_chapeaux(page, graines)
		return

	# Les véhicules sont rangés sur deux étagères.
	var rayon := GridContainer.new()
	rayon.columns = int(ceil(Vehicules.VEHICULES.size() / 2.0))
	rayon.add_theme_constant_override("h_separation", 8)
	rayon.add_theme_constant_override("v_separation", 8)
	rayon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(rayon)
	var pilote: Dictionary = Pilotes.PILOTES[choix["pilotes"][0]]
	for numero in Vehicules.VEHICULES.size():
		var vehicule: Dictionary = Vehicules.VEHICULES[numero]
		var carte := _carte(rayon, vehicule["avion"] if rayon_avions else vehicule["nom"])
		carte.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		carte.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
		_apercu(carte, pilote, vehicule, rayon_avions, true)
		# Ses forces et ses faiblesses, sur une seule ligne pour laisser la place à l'image.
		var qualites := HBoxContainer.new()
		qualites.alignment = BoxContainer.ALIGNMENT_CENTER
		qualites.add_theme_constant_override("separation", 10)
		carte.add_child(qualites)
		for qualite in [["Vit.", "vitesse"], ["Acc.", "acceleration"], ["Man.", "maniabilite"]]:
			var plus: int = vehicule[qualite[1]]
			_texte(qualites, "%s %s" % [qualite[0], ("+%d" % plus) if plus > 0 else ("%d" % plus if plus < 0 else "=")], 13, JAUNE if plus > 0 else (ACCENT if plus < 0 else DISCRET))
		var prix: int = Magasin.prix(numero, rayon_avions)
		if vehicule.has("coupe") and not Magasin.possede(numero, rayon_avions):
			# Un cadeau de coupe ne s'achète pas.
			var cadeau := _texte(carte, "À gagner :\n" + vehicule["coupe"], 15, JAUNE, true)
			cadeau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			continue
		if Magasin.possede(numero, rayon_avions):
			var a_nous := _bouton("Dans ton garage", CARTE, JAUNE, 16)
			a_nous.disabled = true
			a_nous.add_theme_color_override("font_disabled_color", OR)
			a_nous.add_theme_stylebox_override("disabled", a_nous.get_theme_stylebox("normal"))
			carte.add_child(a_nous)
		else:
			_texte(carte, "%d graines" % prix, 16, JAUNE, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if Magasin.possede(numero, rayon_avions):
			pass
		elif graines >= prix:
			var acheter := _bouton("Acheter", ACCENT, Color.WHITE, 16)
			acheter.pressed.connect(func():
				if Magasin.acheter(numero, rayon_avions):
					Sons.jouer(self, "achat")
				_montrer_menu())
			carte.add_child(acheter)
		else:
			var trop_cher := _bouton("Il manque %d" % (prix - graines), CARTE_CLAIRE, DISCRET, 14)
			trop_cher.disabled = true
			trop_cher.add_theme_color_override("font_disabled_color", DISCRET)
			trop_cher.add_theme_stylebox_override("disabled", trop_cher.get_theme_stylebox("normal"))
			carte.add_child(trop_cher)

	var aide := _texte(page, "On gagne des graines en finissant une course (plus on est bien classé, plus on en gagne), en réussissant les défis des circuits et en gagnant des étoiles au défi du jour.", 15, Color.WHITE)
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


# Le rayon des chapeaux (donnees/chapeaux.gd) : on les voit sur la tête de son pilote.
func _rayon_des_chapeaux(page: Control, graines: int) -> void:
	var rayon := GridContainer.new()
	rayon.columns = 4
	rayon.add_theme_constant_override("h_separation", 8)
	rayon.add_theme_constant_override("v_separation", 8)
	rayon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(rayon)
	var pilote: Dictionary = Pilotes.PILOTES[choix["pilotes"][0]]
	if pilote.has("prix"):
		pilote = Pilotes.PILOTES[0]  # les pilotes du magasin ne portent pas de chapeau : on montre le premier fruit
	for numero in range(1, Chapeaux.CHAPEAUX.size()):
		var chapeau: Dictionary = Chapeaux.CHAPEAUX[numero]
		var carte := _carte(rayon, chapeau["nom"])
		carte.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		carte.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
		_apercu(carte, pilote.merged({"chapeau": chapeau}, true), Vehicules.VEHICULES[0], false, true)
		var prix := int(chapeau["prix"])
		if Magasin.possede_chapeau(chapeau):
			var porte: bool = choix["chapeaux"][0] == numero
			var mettre := _bouton("Sur ta tête" if porte else "Le mettre", CARTE if porte else CARTE_CLAIRE, JAUNE if porte else TEXTE, 16)
			mettre.pressed.connect(func():
				_choisir_un_chapeau(0, 0 if porte else numero)
				_montrer_menu())
			carte.add_child(mettre)
		elif graines >= prix:
			_texte(carte, "%d graines" % prix, 16, JAUNE, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var acheter := _bouton("Acheter", ACCENT, Color.WHITE, 16)
			acheter.pressed.connect(func():
				if Magasin.acheter_chapeau(chapeau):
					_choisir_un_chapeau(0, numero)
					Sons.jouer(self, "achat")
				_montrer_menu())
			carte.add_child(acheter)
		else:
			_texte(carte, "%d graines" % prix, 16, JAUNE, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var trop_cher := _bouton("Il manque %d" % (prix - graines), CARTE_CLAIRE, DISCRET, 14)
			trop_cher.disabled = true
			trop_cher.add_theme_color_override("font_disabled_color", DISCRET)
			trop_cher.add_theme_stylebox_override("disabled", trop_cher.get_theme_stylebox("normal"))
			carte.add_child(trop_cher)
	var aide := _texte(page, "Un chapeau ne change pas la conduite : c'est juste pour faire le beau. On choisit celui qu'on porte dans le menu, sous son pilote.", 15, Color.WHITE)
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


# Change le chapeau d'un joueur, et s'en souvient pour la prochaine fois.
func _choisir_un_chapeau(j: int, numero: int) -> void:
	choix["chapeaux"][j] = numero
	var tout := Defi._lire()
	tout["chapeaux"] = choix["chapeaux"]
	Defi._ecrire(tout)


# Le rayon des pilotes : ceux qui s'achètent (clé "prix" dans donnees/pilotes.gd). Ils sont très chers !
func _rayon_des_pilotes(page: Control, graines: int) -> void:
	var rayon := GridContainer.new()
	rayon.columns = 2
	rayon.add_theme_constant_override("h_separation", 14)
	rayon.add_theme_constant_override("v_separation", 12)
	rayon.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(rayon)
	for numero in Pilotes.PILOTES.size():
		var pilote: Dictionary = Pilotes.PILOTES[numero]
		if not pilote.has("prix"):
			continue
		var a_nous := Magasin.possede_pilote(pilote)
		var carte := _carte(rayon, "Pilote %s" % pilote.get("rang", "légendaire"))
		carte.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		carte.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 14)
		ligne.size_flags_vertical = Control.SIZE_EXPAND_FILL
		carte.add_child(ligne)
		var image := VBoxContainer.new()
		image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		image.size_flags_stretch_ratio = 0.9
		ligne.add_child(image)
		_apercu(image, pilote, Vehicules.VEHICULES[choix["vehicules"][0]], false)
		var fiche := VBoxContainer.new()
		fiche.add_theme_constant_override("separation", 6)
		fiche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fiche.alignment = BoxContainer.ALIGNMENT_CENTER
		ligne.add_child(fiche)
		_entourer(_texte(fiche, pilote["nom"], 30, Color(pilote["couleur"]).lightened(0.2), true), 8)
		var texte := _texte(fiche, pilote.get("texte", ""), 14, TEXTE)
		texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var points := GridContainer.new()
		points.columns = 2
		points.add_theme_constant_override("h_separation", 14)
		points.add_theme_constant_override("v_separation", 6)
		fiche.add_child(points)
		for qualite in [["Vitesse", "vitesse"], ["Accélération", "acceleration"], ["Maniabilité", "maniabilite"]]:
			_texte(points, qualite[0], 15, DISCRET)
			_pastilles(points, pilote[qualite[1]], 6, JAUNE)
		var prix := int(pilote["prix"])
		if a_nous:
			_texte(fiche, "À toi ! Choisis-le dans le menu.", 16, JAUNE, true)
			continue
		_texte(fiche, "%d graines" % prix, 22, JAUNE, true)
		if graines >= prix:
			var acheter := _bouton("Acheter", ACCENT, Color.WHITE, 18)
			acheter.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			acheter.pressed.connect(func():
				if Magasin.acheter_pilote(pilote):
					choix["pilotes"][0] = numero
					Sons.jouer(self, "achat")
				_montrer_menu())
			fiche.add_child(acheter)
		else:
			# Une barre pour voir où on en est : c'est long, mais on y arrive !
			var barre := ProgressBar.new()
			barre.max_value = prix
			barre.value = graines
			barre.show_percentage = false
			barre.custom_minimum_size = Vector2(0, 14)
			var vide := StyleBoxFlat.new()
			vide.bg_color = CARTE_CLAIRE
			vide.set_corner_radius_all(9)
			var plein := StyleBoxFlat.new()
			plein.bg_color = JAUNE
			plein.set_corner_radius_all(9)
			barre.add_theme_stylebox_override("background", vide)
			barre.add_theme_stylebox_override("fill", plein)
			fiche.add_child(barre)
			_texte(fiche, "Il te manque %d graines." % (prix - graines), 13, DISCRET)
	var aide := _texte(page, "On gagne des graines en finissant une course, en battant les boss de l'histoire, en gagnant des coupes et en réussissant les défis.", 15, Color.WHITE)
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


# La carte du circuit : son plan vu d'en haut, aux couleurs de son décor.
func _carte_du_circuit(parent: Control) -> void:
	var carte := _carte(parent, "Circuit")
	carte.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var circuit: Dictionary = Circuits.CIRCUITS[choix["circuit"]]
	var longueur := _plan(carte, circuit, Vector2(330, 84) if choix["joueurs"] == 1 else Vector2(300, 64))
	var nombre := Circuits.CIRCUITS.size()
	_selecteur(carte, circuit["nom"], TEXTE, 22,
		func(): choix["circuit"] = (choix["circuit"] + nombre - 1) % nombre,
		func(): choix["circuit"] = (choix["circuit"] + 1) % nombre)
	# La météo : au hasard, ou celle qu'on veut parmi celles du circuit. Elle prend la place
	# de la ligne d'informations (quand le circuit n'a qu'un seul temps possible, on garde les informations).
	var meteos: Array = [""] + _meteos_du_circuit()
	if not _circuit_ouvert(choix["circuit"]):
		var manque: int = int(circuit["boss"]) - Histoire.battus()
		var verrou := _texte(carte, "Fermé : bats encore %d boss dans l'histoire pour l'ouvrir." % manque, 14, ACCENT, true)
		verrou.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elif meteos.size() > 2:
		var rang: int = maxi(0, meteos.find(choix["meteo"]))
		var nom: String = "au hasard" if rang == 0 else str(Meteo.METEOS[meteos[rang]]["nom"]).to_lower()
		_selecteur(carte, "Météo : " + nom, JAUNE if rang > 0 else DISCRET, 15,
			func(): choix["meteo"] = meteos[(rang + meteos.size() - 1) % meteos.size()],
			func(): choix["meteo"] = meteos[(rang + 1) % meteos.size()], 34)
	else:
		var info := _texte(carte, "%d m par tour  ·  décor : %s  ·  %d / %d" % [longueur, circuit.get("decor", "campagne"), choix["circuit"] + 1, nombre], 14, DISCRET)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


# La carte de la coupe : ses circuits, le trophée déjà gagné dans ce mode, et le cadeau.
func _carte_de_la_coupe(parent: Control) -> void:
	var carte := _carte(parent, "Coupe")
	carte.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var nombre := Coupes.COUPES.size()
	var coupe: Dictionary = Coupes.COUPES[choix["coupe"]]
	var ouverte := Coupe.ouverte(coupe)
	_selecteur(carte, coupe["nom"] if ouverte else "? ? ?", Color(coupe["couleur"]).lightened(0.3) if ouverte else DISCRET, 22,
		func(): choix["coupe"] = (choix["coupe"] + nombre - 1) % nombre,
		func(): choix["coupe"] = (choix["coupe"] + 1) % nombre)
	if not ouverte:
		var qui := ""
		for autre in Coupes.COUPES:
			if autre.get("cadeau", {}).get("coupe", "") == coupe["nom"]:
				qui = autre["nom"]
		var cachee := _texte(carte, "Une coupe secrète !\nMonte sur le podium de la %s pour l'ouvrir." % qui, 16, TEXTE)
		cachee.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cachee.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cachee.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cachee.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		return

	# Les circuits, côte à côte, dans l'ordre des courses.
	var circuits := HBoxContainer.new()
	circuits.add_theme_constant_override("separation", 8)
	carte.add_child(circuits)
	var largeur := 110 if choix["joueurs"] == 1 else 96
	for k in coupe["circuits"].size():
		var circuit: Dictionary = Circuits.CIRCUITS[coupe["circuits"][k]]
		var colonne := VBoxContainer.new()
		colonne.add_theme_constant_override("separation", 4)
		colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		circuits.add_child(colonne)
		_plan(colonne, circuit, Vector2(largeur, 90 if choix["joueurs"] == 1 else 70))
		var nom := _texte(colonne, "%d. %s" % [k + 1, circuit["nom"]], 13, TEXTE)
		nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nom.custom_minimum_size.x = largeur
	var vide := Control.new()
	vide.size_flags_vertical = Control.SIZE_EXPAND_FILL
	carte.add_child(vide)

	# Le trophée de ce mode, et le cadeau.
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	carte.add_child(ligne)
	var place := Coupe.trophee(coupe["nom"], choix["avions"])
	_pastilles(ligne, 1 if place > 0 else 0, 1, Color(Coupes.COULEUR_TROPHEES[place - 1]) if place > 0 else CARTE_CLAIRE, 18)
	var mode := "en avion" if choix["avions"] else "en kart"
	_texte(ligne, ("Trophée %s %s" % [Coupes.TROPHEES[place - 1].to_lower(), mode]) if place > 0 else "Pas encore de trophée " + mode, 16, JAUNE if place > 0 else DISCRET, true)
	var cadeau := Coupe.cadeau_en_mots(coupe)
	if cadeau != "":
		var texte := ("Cadeau gagné : " + cadeau) if Coupe.gagnee(coupe["nom"]) else ("Sur le podium, tu gagnes " + cadeau + " !")
		_texte(carte, texte, 15, TEXTE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var points := _texte(carte, "%d tours par course. Points à chaque course : %s." % [Coupes.TOURS, ", ".join(Coupes.POINTS.map(func(p): return str(p)))], 13, DISCRET)
	points.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


# La carte de l'histoire : le chapitre, son circuit, et le boss qui le garde.
func _carte_de_l_histoire(parent: Control) -> void:
	var carte := _carte(parent, "Histoire")
	carte.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var nombre := H.CHAPITRES.size()
	var battus := Histoire.battus()
	if choix["chapitre"] < 0 or choix["chapitre"] >= nombre:
		choix["chapitre"] = mini(battus, nombre - 1)  # là où on en est
	var numero: int = choix["chapitre"]
	var boss: Dictionary = H.CHAPITRES[numero]["boss"]
	var circuit: Dictionary = Circuits.CIRCUITS[H.CHAPITRES[numero]["circuit"]]
	var ouvert := Histoire.ouvert(numero)
	_selecteur(carte, "Chapitre %d  ·  %s" % [numero + 1, circuit["nom"]], TEXTE, 19,
		func(): choix["chapitre"] = (numero + nombre - 1) % nombre,
		func(): choix["chapitre"] = (numero + 1) % nombre)
	# Une pastille par boss : jaune s'il est battu.
	var avancee := HBoxContainer.new()
	avancee.alignment = BoxContainer.ALIGNMENT_CENTER
	carte.add_child(avancee)
	_pastilles(avancee, battus, nombre, JAUNE, 12)
	if not ouvert:
		var ferme := _texte(carte, "Chapitre fermé.\nBats d'abord %s !" % H.CHAPITRES[battus]["boss"]["nom"], 17, TEXTE)
		ferme.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ferme.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ferme.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		return

	# Le boss, sur son plateau.
	var couleur := Color(boss["couleur"][0])
	var modele := Node3D.new()
	Boss.creer(modele, boss["allure"], couleur, Color(boss["couleur"][1]))
	_plateau(carte, modele, couleur, false, false, true)
	var nom := _texte(carte, boss["nom"], 26, couleur.lightened(0.3), true)
	_entourer(nom)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var paroles := _texte(carte, "« %s »" % boss["defi"], 14, TEXTE)
	paroles.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	paroles.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var etat := "D'abord la course : finis dans les %d premiers (%d tours). Ensuite, le duel !" % [H.PODIUM, H.TOURS]
	if numero < battus:
		etat = "Boss battu ! Tu peux le défier encore."
	elif Histoire.qualifie(numero):
		etat = "Course réussie : le boss t'attend pour le duel. Vide sa barre de vie avec tes pépins, ou arrive avant lui !"
	elif battus == 0:
		etat = H.DEBUT + "\n" + etat
	var consigne := _texte(carte, etat, 13, JAUNE if numero < battus else DISCRET)
	consigne.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	consigne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


# Dessine le plan d'un circuit et répond la longueur d'un tour, en mètres.
func _plan(parent: Control, circuit: Dictionary, taille: Vector2) -> int:
	var ambiance: Dictionary = Decor.ambiance(circuit.get("decor", "campagne"))
	var fond := Panel.new()
	fond.custom_minimum_size = taille
	fond.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fond.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(ambiance["ciel"][0] if ambiance["sol"].is_empty() else ambiance["sol"][0])
	style.set_corner_radius_all(14)
	fond.add_theme_stylebox_override("panel", style)
	fond.clip_contents = true
	parent.add_child(fond)

	var courbe: Curve3D = Defi.courbe(circuit)
	var trace := PackedVector2Array()
	var zone := Rect2()
	for i in 160:
		var p := courbe.sample_baked(courbe.get_baked_length() * i / 160.0)
		trace.append(Vector2(p.x, p.z))
		zone = Rect2(trace[0], Vector2.ZERO) if i == 0 else zone.expand(trace[i])
	var echelle := minf((taille.x - 40.0) / zone.size.x, (taille.y - 36.0) / zone.size.y)
	for i in trace.size():
		trace[i] = (trace[i] - zone.get_center()) * echelle + taille / 2.0
	for couche in [[9.0, Color(ambiance["barrieres"][0])], [5.5, Color(ambiance["route"][0])]]:
		var ligne := Line2D.new()
		ligne.points = trace
		ligne.closed = true
		ligne.width = couche[0]
		ligne.default_color = couche[1]
		ligne.joint_mode = Line2D.LINE_JOINT_ROUND
		ligne.antialiased = true
		fond.add_child(ligne)
	# Les raccourcis, en pointillé.
	var tour := courbe.get_baked_length()
	for bouts in circuit.get("raccourcis", []):
		var de := courbe.sample_baked(float(bouts[0]) * tour)
		var a := courbe.sample_baked(float(bouts[1]) * tour)
		for k in range(1, 10, 2):
			var pointille := Line2D.new()
			pointille.points = PackedVector2Array([
				(Vector2(de.x, de.z).lerp(Vector2(a.x, a.z), k / 10.0) - zone.get_center()) * echelle + taille / 2.0,
				(Vector2(de.x, de.z).lerp(Vector2(a.x, a.z), (k + 1) / 10.0) - zone.get_center()) * echelle + taille / 2.0])
			pointille.width = 3.0
			pointille.default_color = Color(ambiance["lignes"][1])
			fond.add_child(pointille)
	var depart := ColorRect.new()
	depart.color = Color.WHITE
	depart.size = Vector2(8, 8)
	depart.position = trace[0] - Vector2(4, 4)
	fond.add_child(depart)
	return int(courbe.get_baked_length())


# La carte des défis, avec deux onglets : le défi du jour, et les trois défis du circuit choisi.
func _carte_des_defis(parent: Control) -> void:
	var carte := _carte(parent, "Défis")
	var onglets := HBoxContainer.new()
	onglets.add_theme_constant_override("separation", 6)
	carte.add_child(onglets)
	for i in 2:
		var onglet := _bouton(["Du jour", "Du circuit"][i], JAUNE if i == choix["onglet"] else CARTE_CLAIRE, FOND if i == choix["onglet"] else TEXTE, 15)
		onglet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		onglet.pressed.connect(func():
			choix["onglet"] = i
			_montrer_menu())
		onglets.add_child(onglet)
	if choix["onglet"] == 0:
		_defi_du_jour(carte)
	else:
		_defis_du_circuit(carte)


func _defi_du_jour(carte: Control) -> void:
	var du_jour: Dictionary = Defi.du_jour()
	var regle: Dictionary = du_jour["regle"]
	_texte(carte, regle["nom"], 19, JAUNE, true)
	var description := _texte(carte, "%s  ·  %s  ·  %d tours\n%s" % [Circuits.CIRCUITS[du_jour["circuit"]]["nom"], "Avions" if du_jour["avions"] else "Karts", du_jour["tours"], regle["texte"]], 14, TEXTE)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 12)
	carte.add_child(ligne)
	_pastilles(ligne, Defi.etoiles_du_jour(), 3, JAUNE, 18)
	var serie := Defi.serie()
	var suite := _texte(ligne, "Série : %d jour%s" % [serie, "s" if serie > 1 else ""] if serie > 0 else "Pas encore joué", 14, DISCRET)
	suite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var jouer := _bouton("Jouer", CARTE_CLAIRE, JAUNE, 16)
	jouer.pressed.connect(func():
		defi = du_jour
		_lancer(false))
	ligne.add_child(jouer)


# Les trois défis du circuit choisi : une pastille jaune quand le défi est réussi.
func _defis_du_circuit(carte: Control) -> void:
	var nom: String = Circuits.CIRCUITS[choix["circuit"]]["nom"]
	var faits: Array = Defi.reussis(nom)
	for epreuve in Defi.du_circuit(choix["circuit"]):
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 10)
		carte.add_child(ligne)
		_pastilles(ligne, 1 if faits.has(epreuve["cle"]) else 0, 1, JAUNE, 16)
		var textes := VBoxContainer.new()
		textes.add_theme_constant_override("separation", 0)
		textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ligne.add_child(textes)
		_texte(textes, epreuve["nom"], 15, JAUNE if faits.has(epreuve["cle"]) else TEXTE, true)
		_texte(textes, epreuve["texte"], 12, DISCRET).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var jouer := _bouton("Jouer", CARTE_CLAIRE, JAUNE, 14)
		jouer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		jouer.pressed.connect(func():
			defi = {"circuit": choix["circuit"], "avions": epreuve["avions"], "tours": 3, "regle": {"effet": ""}, "epreuve": epreuve}
			_lancer(false))
		ligne.add_child(jouer)


# ── Les briques du menu ──────────────────────────────────────

# Une carte : un panneau arrondi avec un petit titre. Répond la colonne où ranger le contenu.
# Le fond des menus : un dégradé de bleu, avec de larges rayures claires qui glissent doucement.
func _fond() -> Control:
	var fond := Control.new()
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.clip_contents = true
	add_child(fond)
	var teintes := Gradient.new()
	teintes.set_color(0, FOND_HAUT)
	teintes.set_color(1, FOND)
	var degrade := GradientTexture2D.new()
	degrade.gradient = teintes
	degrade.fill_from = Vector2(0, 0)
	degrade.fill_to = Vector2(0.3, 1)
	var bleu := TextureRect.new()
	bleu.texture = degrade
	bleu.set_anchors_preset(Control.PRESET_FULL_RECT)
	bleu.stretch_mode = TextureRect.STRETCH_SCALE
	bleu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond.add_child(bleu)
	# Les rayures : un petit carreau dessiné une fois, répété partout.
	var cote := 96
	var image := Image.create(cote, cote, false, Image.FORMAT_RGBA8)
	for y in cote:
		for x in cote:
			image.set_pixel(x, y, Color(1, 1, 1, 0.07 if (x + y) % cote < cote / 2 else 0.0))
	rayures = TextureRect.new()
	rayures.texture = ImageTexture.create_from_image(image)
	rayures.stretch_mode = TextureRect.STRETCH_TILE
	rayures.size = Vector2(4200, 2600)
	rayures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond.add_child(rayures)
	return fond


# Une barre blanche arrondie, pour le haut et le bas des menus. vertical : true = on y empile des lignes.
func _bandeau(parent: Control, vertical := false) -> BoxContainer:
	var panneau := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = CARTE
	style.set_corner_radius_all(24)
	style.set_content_margin_all(10)
	style.content_margin_left = 20
	style.content_margin_right = 14
	style.shadow_color = Color(0.05, 0.15, 0.4, 0.22)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)
	panneau.add_theme_stylebox_override("panel", style)
	parent.add_child(panneau)
	var boite: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	boite.add_theme_constant_override("separation", 8 if vertical else 16)
	panneau.add_child(boite)
	return boite


func _carte(parent: Control, titre: String) -> VBoxContainer:
	var panneau := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = CARTE
	style.set_corner_radius_all(24)
	style.set_content_margin_all(16)
	style.shadow_color = Color(0.05, 0.15, 0.4, 0.22)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)
	panneau.add_theme_stylebox_override("panel", style)
	parent.add_child(panneau)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	panneau.add_child(colonne)
	_texte(colonne, titre.to_upper(), 13, DISCRET, true)
	return colonne


func _texte(parent: Control, contenu: String, taille: int, couleur: Color, gras := false) -> Label:
	var texte := Label.new()
	texte.text = contenu
	texte.add_theme_font_size_override("font_size", taille)
	# Le jaune ne se lit pas sur une carte blanche : pour un texte, on prend sa version foncée.
	texte.add_theme_color_override("font_color", OR if couleur == JAUNE else couleur)
	if gras:
		texte.add_theme_font_override("font", TITRE if taille >= 22 else GRAS)  # les grands titres ont leur police
	parent.add_child(texte)
	return texte


# Entoure un texte d'un trait foncé : pour un nom écrit dans la couleur claire d'un pilote ou d'un boss.
func _entourer(texte: Label, epaisseur := 6) -> void:
	texte.add_theme_color_override("font_outline_color", TEXTE)
	texte.add_theme_constant_override("outline_size", epaisseur)


# Un petit titre suivi de boutons collés : celui qui est choisi est en jaune.
func _reglette(parent: Control, titre: String, noms: Array, actif: int, au_clic: Callable) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	parent.add_child(ligne)
	_texte(ligne, titre, 15, DISCRET).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for i in noms.size():
		var bouton := _bouton(noms[i], JAUNE if i == actif else CARTE_CLAIRE, FOND if i == actif else TEXTE, 17)
		bouton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bouton.pressed.connect(func():
			au_clic.call(i)
			_montrer_menu())
		ligne.add_child(bouton)


# Une flèche, un nom, une flèche : pour passer au précédent ou au suivant.
# cote : la largeur des flèches (plus petites pour un réglage moins important).
func _selecteur(parent: Control, nom: String, couleur: Color, taille: int, precedent: Callable, suivant: Callable, cote := 44) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	parent.add_child(ligne)
	for sens in 2:
		if sens == 1:
			var texte := _texte(ligne, nom, taille, couleur, true)
			texte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if not couleur in [TEXTE, DISCRET, JAUNE]:
				_entourer(texte)  # une couleur de pilote, de coupe ou de boss
		var fleche := _bouton("<" if sens == 0 else ">", CARTE_CLAIRE, TEXTE, 20 if cote >= 44 else 14)
		fleche.custom_minimum_size.x = cote
		fleche.pressed.connect(func():
			(precedent if sens == 0 else suivant).call()
			_montrer_menu())
		ligne.add_child(fleche)


# Une rangée de pastilles : « pleines » sont allumées, les autres éteintes.
func _pastilles(parent: Control, pleines: int, total: int, couleur: Color, taille := 14) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 5)
	ligne.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(ligne)
	for i in total:
		var pastille := Panel.new()
		pastille.custom_minimum_size = Vector2(taille * 1.6, taille) if total > 3 else Vector2(taille, taille)
		var style := StyleBoxFlat.new()
		style.bg_color = couleur if i < pleines else CARTE_CLAIRE
		style.set_corner_radius_all(taille / 2)
		pastille.add_theme_stylebox_override("panel", style)
		ligne.add_child(pastille)


func _bouton(texte: String, fond: Color, encre: Color, taille: int) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.add_theme_font_size_override("font_size", taille)
	bouton.add_theme_font_override("font", TITRE if taille >= 20 else GRAS)
	# Un bouton en forme de pilule, avec une tranche plus foncée en bas : on dirait qu'il dépasse,
	# et il s'enfonce quand on appuie dessus.
	var tranche := 5 if taille >= 20 else 3
	var style := StyleBoxFlat.new()
	style.bg_color = fond
	style.set_corner_radius_all(40)
	style.set_content_margin_all(7)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_bottom = 7 + tranche
	style.border_width_bottom = tranche
	style.border_color = fond.darkened(0.22)
	var survol: StyleBoxFlat = style.duplicate()
	survol.bg_color = fond.lightened(0.14)
	var enfonce: StyleBoxFlat = style.duplicate()
	enfonce.border_width_bottom = 0
	enfonce.border_width_top = tranche
	enfonce.border_color = Color(0, 0, 0, 0)
	enfonce.bg_color = fond.darkened(0.08)
	var focus: StyleBoxFlat = style.duplicate()
	focus.draw_center = false
	focus.border_color = TEXTE
	focus.set_border_width_all(3)
	focus.set_expand_margin_all(3)
	bouton.add_theme_stylebox_override("normal", style)
	bouton.add_theme_stylebox_override("hover", survol)
	bouton.add_theme_stylebox_override("pressed", enfonce)
	bouton.add_theme_stylebox_override("focus", focus)
	# Sur un bouton clair, le texte est foncé (le jaune et l'ancien fond sombre ne s'y liraient pas).
	var couleur := encre
	if encre == FOND:
		couleur = TEXTE
	elif encre == JAUNE:
		couleur = OR
	for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		bouton.add_theme_color_override(etat, couleur)
	bouton.pressed.connect(func(): Sons.jouer(self, "clic", 0.5))
	return bouton


# Joue une musique en boucle (ou coupe le son si le fichier n'existe pas).
# allure : 1 = normale, un peu plus = plus vite et plus aigu (pour les duels contre les boss).
func _jouer(chemin: String, allure := 1.0) -> void:
	if R.VOLUME_MUSIQUE <= 0.0 or not ResourceLoader.exists(chemin):
		musique.stop()
		return
	musique.pitch_scale = allure
	var morceau: AudioStream = load(chemin)
	if musique.stream == morceau and musique.playing:
		return
	if "loop" in morceau:
		morceau.loop = true
	musique.stream = morceau
	musique.volume_db = linear_to_db(R.VOLUME_MUSIQUE)
	musique.play()


# ── La course et le classement ───────────────────────────────

func _nettoyer() -> void:
	for ancien in [menu, resultats, course, scene_titre, titre_ecran]:
		if ancien != null and is_instance_valid(ancien):
			ancien.queue_free()
	scene_titre = null
	titre_ecran = null
	defilants.clear()
	bolides.clear()
	sauteurs.clear()
	menu = null
	resultats = null
	course = null


# Lance la course choisie dans le menu, ou le défi du jour si on a cliqué dessus.
func _lancer(demo: bool) -> void:
	_nettoyer()
	en_demo = demo
	var joueurs: int = 1 if not defi.is_empty() else choix["joueurs"]
	var humains: Array = choix["pilotes"].slice(0, joueurs)
	if joueurs == 2 and humains[0] == humains[1]:
		humains[1] = _pilote_voisin(humains[0], 1)  # pas deux fois le même fruit
	if choix["skate"] and defi.is_empty():
		# Le mode Skate : pas de circuit ni de véhicule, juste le skatepark.
		course = Skate.new()
		course.demo = demo
		course.record = int(Defi.record("Skatepark").get("temps", 0))
		add_child(course)
		course.finie.connect(_montrer_resultats)
		course.demarrer(humains, choix["planches"], _tenues(joueurs))
		_jouer(S.MUSIQUE)
		return
	course = Course.new()
	course.demo = demo or essai_coupe != "" or essai_duel != ""
	course.meteo = _meteo_choisie()
	course.acceleration_auto = choix["auto"]
	course.tactile = _tactile() and joueurs == 1 and (not demo or essai_tactile)
	course.quittee.connect(_montrer_menu)
	course.niveau = choix["niveau"]
	course.chapeaux = range(joueurs).map(func(j): return _chapeau_du_joueur(j))
	course.tenues = _tenues(joueurs)
	add_child(course)
	course.finie.connect(_montrer_resultats)
	var circuit: Dictionary = Circuits.CIRCUITS[defi["circuit"] if not defi.is_empty() else choix["circuit"]]
	# Un défi peut se jouer dans l'autre mode : on ne garde le véhicule choisi que s'il est dans le garage.
	var en_avion: bool = defi["avions"] if not defi.is_empty() else choix["avions"]
	var vehicules: Array = choix["vehicules"].map(func(v): return v if Magasin.possede(v, en_avion) else 0)
	if defi.is_empty():
		var sorte: String = Modes.EPREUVES[choix["epreuve"]]["cle"]
		if sorte == "histoire" or not aventure.is_empty():
			# L'histoire : la course du chapitre, puis le duel contre son boss.
			if aventure.is_empty():
				aventure = {"chapitre": choix["chapitre"], "duel": Histoire.qualifie(choix["chapitre"])}
			var chapitre: Dictionary = H.CHAPITRES[aventure["chapitre"]]
			circuit = Circuits.CIRCUITS[chapitre["circuit"]]
			if aventure["duel"]:
				course.boss = chapitre["boss"]
				course.demarrer(circuit, humains, vehicules, H.TOURS_DU_DUEL, false, "", "duel")
			else:
				course.demarrer(circuit, humains, vehicules, H.TOURS, false, "", "course")
			_jouer(circuit.get("musique", ""), 1.12 if aventure["duel"] else 1.0)
			return
		if sorte == "coupe":
			# La coupe : les mêmes adversaires, avec les mêmes véhicules, à chaque course.
			if grand_prix.is_empty():
				var autres: Array = range(Pilotes.PILOTES.size()).filter(func(i): return not humains.has(i))
				autres.shuffle()
				grand_prix = {"coupe": choix["coupe"], "manche": 0, "points": {}, "dernier": [], "humains": humains,
					"ordis": autres.slice(0, maxi(0, R.NOMBRE_DE_KARTS - humains.size())).map(func(i): return [i, randi() % Vehicules.VEHICULES.size()])}
			var coupe: Dictionary = Coupes.COUPES[grand_prix["coupe"]]
			circuit = Circuits.CIRCUITS[coupe["circuits"][grand_prix["manche"]]]
			course.ordis = grand_prix["ordis"]
			course.demarrer(circuit, humains, vehicules, Coupes.TOURS, en_avion, "", "course")
			_jouer(circuit.get("musique", ""))
			return
		if sorte == "chrono":
			# Contre-la-montre : on retrouve le record de ce circuit et son fantôme.
			var ancien: Dictionary = Defi.record(_cle_du_record())
			course.record = float(ancien.get("temps", -1.0))
			course.fantome = ancien.get("trace", [])
		course.demarrer(circuit, humains, vehicules, choix["tours"], en_avion, "", sorte)
	else:
		course.demarrer(circuit, humains, vehicules, defi["tours"], en_avion, defi["regle"]["effet"])
	_jouer(circuit.get("musique", ""))


# La météo choisie dans le menu. Elle ne compte que pour les courses libres : dans un défi,
# une coupe ou l'histoire, le temps est toujours tiré au hasard ("").
func _meteo_choisie() -> String:
	if essai_meteo != "":
		return essai_meteo
	var libre: bool = defi.is_empty() and aventure.is_empty() and not Modes.EPREUVES[choix["epreuve"]]["cle"] in ["coupe", "histoire"]
	return choix["meteo"] if libre and _meteos_du_circuit().has(choix["meteo"]) else ""


# Les temps possibles sur le circuit choisi, sans les répétitions.
func _meteos_du_circuit() -> Array:
	var circuit: Dictionary = Circuits.CIRCUITS[choix["circuit"]]
	var possibles: Array = []
	for m in circuit.get("meteos", Decor.ambiance(circuit.get("decor", "campagne"))["meteos"]):
		if not possibles.has(m):
			possibles.append(m)
	return possibles


# Les skins des joueurs, si on les a gagnées.
func _tenues(joueurs: int) -> Array:
	return choix["skins"].slice(0, joueurs) if Coupe.cadeau_gagne("skins") else []


# Un record par circuit, par mode (kart ou avion) et par nombre de tours.
func _cle_du_record() -> String:
	return "%s / %s / %d tours" % [Circuits.CIRCUITS[choix["circuit"]]["nom"], "avion" if choix["avions"] else "kart", choix["tours"]]


func _montrer_resultats(classement: Array) -> void:
	_jouer(R.MUSIQUE_ARRIVEE)
	resultats = ColorRect.new()
	resultats.color = Color(TEXTE, 0.6)
	resultats.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(resultats)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	resultats.add_child(centre)
	var titre := "Résultat"
	if defi.has("epreuve"):
		titre = "Défi : " + defi["epreuve"]["nom"]
	elif not defi.is_empty():
		titre = "Défi du jour"
	elif not grand_prix.is_empty():
		var coupe: Dictionary = Coupes.COUPES[grand_prix["coupe"]]
		titre = "%s  ·  course %d / %d" % [coupe["nom"], grand_prix["manche"] + 1, coupe["circuits"].size()]
	elif not aventure.is_empty():
		titre = "Chapitre %d  ·  %s" % [aventure["chapitre"] + 1, "le duel" if aventure["duel"] else "la course"]
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 18)
	centre.add_child(rangee)
	# Le podium : pour une vraie course, avec au moins trois pilotes à l'arrivée.
	if classement.size() >= 3 and not classement.any(func(r): return r.get("boss", false)) and not (course != null and course.epreuve == "skate"):
		_podium(rangee, classement)
	var carte := _carte(rangee, titre)
	carte.custom_minimum_size.x = 440
	_texte(carte, "Classement", 34, TEXTE, true)

	var place := 0
	var joueur := {}
	for i in classement.size():
		var r: Dictionary = classement[i]
		if r["humain"] and place == 0:
			place = i + 1
			joueur = r
			joueur["place"] = place
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 14)
		carte.add_child(ligne)
		var couleur := JAUNE if r["humain"] else TEXTE
		_texte(ligne, "%d" % (i + 1), 22, DISCRET, true).custom_minimum_size.x = 26
		_texte(ligne, r["nom"], 22, couleur, r["humain"]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var detail: String = r.get("detail", "")
		if detail == "" or detail == "gagnant":
			detail = "%.1f s" % r["temps"] if r["temps"] >= 0.0 else "—"
		_texte(ligne, detail, 20, couleur)
		if not grand_prix.is_empty():
			# La coupe : les points de cette course s'ajoutent à ceux d'avant.
			var points: int = Coupes.POINTS[mini(i, Coupes.POINTS.size() - 1)]
			grand_prix["points"][r["nom"]] = int(grand_prix["points"].get(r["nom"], 0)) + points
			_texte(ligne, "+%d" % points, 20, JAUNE, true).custom_minimum_size.x = 44
	if not grand_prix.is_empty():
		grand_prix["dernier"] = classement.map(func(r): return r["nom"])

	# Les graines : selon la place, et plus pour une course plus longue.
	var graines := 0
	var sorte: String = course.epreuve if course != null else "course"
	var boss: Dictionary = H.CHAPITRES[aventure["chapitre"]]["boss"] if not aventure.is_empty() else {}
	var duel_gagne: bool = sorte == "duel" and place == 1
	if sorte == "duel":
		# Le duel : gagné ou perdu. Un boss battu donne des graines, et ouvre le chapitre suivant.
		var dernier: bool = aventure["chapitre"] == H.CHAPITRES.size() - 1
		var verdict := _texte(carte, ("Tu as battu %s !" % boss["nom"]) if duel_gagne else ("%s a gagné... Tu peux réessayer tout de suite !" % boss["nom"]), 22, JAUNE if duel_gagne else TEXTE, true)
		verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if duel_gagne and not en_demo:
			var premiere: bool = essai_duel == "" and Histoire.noter_le_boss(aventure["chapitre"])
			graines = H.GRAINES_BOSS if premiere else H.GRAINES_REVANCHE
			if premiere and dernier:
				graines += H.GRAINES_FIN
			if dernier:
				_texte(carte, H.FIN, 16, TEXTE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			elif premiere:
				_texte(carte, "Le chapitre %d est ouvert." % (aventure["chapitre"] + 2), 16, TEXTE)
	elif place > 0 and not en_demo and sorte == "skate":
		# Le skate : des graines selon le score, et un record à battre (le meilleur des joueurs).
		var points := int(joueur.get("score", 0))
		graines = mini(S.GRAINES_MAXIMUM, points / S.POINTS_PAR_GRAINE)
		_texte(carte, "Meilleur combo : %d points     Chutes : %d" % [joueur.get("combo", 0), joueur.get("chutes", 0)], 16, DISCRET)
		if points > course.record:
			graines += S.GRAINES_RECORD if course.record > 0 else 0
			Defi.noter_le_record("Skatepark", points, [])
			_texte(carte, "Nouveau record !", 18, JAUNE, true)
		elif course.record > 0:
			_texte(carte, "Ton record : %d points" % course.record, 18, DISCRET, true)
	elif place > 0 and not en_demo and sorte == "chrono":
		# Contre-la-montre : on compare au record, et on garde la course si elle est meilleure.
		if joueur["temps"] >= 0.0:
			graines = R.GRAINES_CHRONO[0]
			var bat_le_record: bool = course.record < 0.0 or joueur["temps"] < course.record
			if bat_le_record:
				graines += R.GRAINES_CHRONO[1] if course.record > 0.0 else 0
				Defi.noter_le_record(_cle_du_record(), joueur["temps"], course.trace)
			_texte(carte, "Nouveau record !" if bat_le_record else "Ton record : %.1f s" % course.record, 18, JAUNE if bat_le_record else DISCRET, true)
	elif place > 0 and not en_demo and sorte == "chasse":
		# Chasse aux graines : on garde ce qu'on a ramassé, plus la prime du classement.
		graines = int(joueur.get("score", 0)) + R.GRAINES_PAR_PLACE[mini(place, R.GRAINES_PAR_PLACE.size()) - 1]
	elif place > 0 and not en_demo and (joueur["temps"] >= 0.0 or sorte != "course"):
		var tours: int = defi["tours"] if not defi.is_empty() else (Coupes.TOURS if not grand_prix.is_empty() else choix["tours"])
		if not aventure.is_empty():
			tours = H.TOURS
		if sorte != "course":
			tours = 3
		graines = int(R.GRAINES_PAR_PLACE[mini(place, R.GRAINES_PAR_PLACE.size()) - 1] * tours / 3.0)

	# Le défi du jour : on gagne une, deux ou trois étoiles.
	if defi.has("epreuve") and place > 0:
		# Un défi du circuit : réussi ou raté.
		var gagne: bool = Defi.reussie(defi["epreuve"], joueur)
		if gagne:
			if not Defi.reussis(Circuits.CIRCUITS[defi["circuit"]]["nom"]).has(defi["epreuve"]["cle"]):
				graines += R.GRAINES_DEFI
			Defi.valider(Circuits.CIRCUITS[defi["circuit"]]["nom"], defi["epreuve"]["cle"])
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 12)
		carte.add_child(ligne)
		_pastilles(ligne, 1 if gagne else 0, 1, JAUNE, 22)
		var verdict := _texte(ligne, "Défi réussi !" if gagne else "Raté. " + defi["epreuve"]["texte"], 16, JAUNE if gagne else DISCRET, true)
		verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		verdict.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elif not defi.is_empty() and place > 0:
		var avant: int = Defi.etoiles_du_jour()
		var etoiles := Defi.noter(place)
		graines += R.GRAINES_ETOILE * maxi(0, etoiles - avant)
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 12)
		carte.add_child(ligne)
		_pastilles(ligne, etoiles, 3, JAUNE, 22)
		_texte(ligne, Defis.ETOILES[etoiles - 1] + " : %d étoile%s !" % [etoiles, "s" if etoiles > 1 else ""], 17, JAUNE, true)

	# L'histoire, après la course du chapitre : sur le podium, le boss vient nous défier.
	var qualifie: bool = not aventure.is_empty() and not aventure["duel"] and place > 0 and place <= H.PODIUM
	if not aventure.is_empty() and not aventure["duel"]:
		if qualifie and not en_demo:
			Histoire.noter_la_course(aventure["chapitre"])
		var suite := _texte(carte, ("Bravo ! %s arrive pour te défier en duel." % boss["nom"]) if qualifie else ("Finis dans les %d premiers pour défier %s." % [H.PODIUM, boss["nom"]]), 17, JAUNE if qualifie else DISCRET, true)
		suite.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	if graines > 0 and essai_duel == "":
		Magasin.gagner(graines)
		_texte(carte, "+ %d graines  (tu en as %d)" % [graines, Magasin.graines()], 18, JAUNE, true)

	var boutons := HBoxContainer.new()
	boutons.add_theme_constant_override("separation", 12)
	boutons.alignment = BoxContainer.ALIGNMENT_CENTER
	carte.add_child(boutons)
	var rejouer := _bouton("Rejouer", ACCENT, Color.WHITE, 22)
	rejouer.pressed.connect(func(): _lancer(false))
	if not grand_prix.is_empty():
		# En coupe : on enchaîne la course suivante, ou on découvre le classement final.
		var derniere: bool = grand_prix["manche"] + 1 >= Coupes.COUPES[grand_prix["coupe"]]["circuits"].size()
		rejouer = _bouton("Classement de la coupe" if derniere else "Course suivante", ACCENT, Color.WHITE, 22)
		rejouer.pressed.connect(func():
			if derniere:
				_fin_de_la_coupe()
			else:
				grand_prix["manche"] += 1
				_lancer(false))
	if not aventure.is_empty():
		var suivant: int = aventure["chapitre"] + 1
		if duel_gagne and suivant < H.CHAPITRES.size():
			rejouer = _bouton("Chapitre suivant", ACCENT, Color.WHITE, 22)
			rejouer.pressed.connect(func():
				aventure = {}
				choix["chapitre"] = suivant
				_lancer(false))
		elif duel_gagne:
			rejouer = _bouton("Rejouer le duel", ACCENT, Color.WHITE, 22)
			rejouer.pressed.connect(func(): _lancer(false))
		else:
			# Perdu contre le boss : on réessaie le duel. Après la course : le duel, ou la course encore.
			rejouer = _bouton("Réessayer" if aventure["duel"] else (("Défier " + boss["nom"]) if qualifie else "Rejouer la course"), ACCENT, Color.WHITE, 22)
			rejouer.pressed.connect(func():
				aventure["duel"] = aventure["duel"] or qualifie
				_lancer(false))
	boutons.add_child(rejouer)
	var retour := _bouton("Abandonner" if not grand_prix.is_empty() else "Menu", CARTE_CLAIRE, TEXTE, 22)
	retour.pressed.connect(_montrer_menu)
	boutons.add_child(retour)
	rejouer.grab_focus()
	if essai_coupe != "":
		print("%s : %s" % [titre, ", ".join(classement.map(func(r): return "%s %s" % [r["nom"], ("%.1f s" % r["temps"]) if r["temps"] >= 0.0 else "—"]))])
		await get_tree().create_timer(0.5).timeout
		rejouer.pressed.emit()
	if essai_duel != "":
		for r in classement:
			if r.get("boss", false):
				print("DUEL %s : %s en %.1f s, vie du boss %d / %d" % [r["nom"], "GAGNÉ" if duel_gagne else "PERDU", course.temps, r["vie"], boss["vie"]])
		await get_tree().create_timer(1.0).timeout
		if essai_duel != "-":
			get_viewport().get_texture().get_image().save_png(essai_duel.replace(".png", "-fin.png"))
		get_tree().quit()


# Le podium : les trois premiers debout sur leurs marches, sous une pluie de confettis.
# Le vainqueur saute de joie.
func _podium(parent: Control, classement: Array) -> void:
	var cadre := SubViewportContainer.new()
	cadre.stretch = true
	cadre.custom_minimum_size = Vector2(430, 430)
	parent.add_child(cadre)
	var scene := SubViewport.new()
	scene.own_world_3d = true
	scene.transparent_bg = true
	scene.msaa_3d = Viewport.MSAA_4X
	cadre.add_child(scene)
	var air := Environment.new()
	air.background_mode = Environment.BG_CLEAR_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("#dfe6ff")
	air.ambient_light_energy = 0.85
	var monde := WorldEnvironment.new()
	monde.environment = air
	scene.add_child(monde)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-45, 150, 0)
	scene.add_child(soleil)
	# Les marches : le premier au milieu, le deuxième à gauche, le troisième à droite.
	var marches := [[0.0, 1.7], [2.3, 1.15], [-2.3, 0.75]]
	for rang in 3:
		var marche := BoxMesh.new()
		marche.size = Vector3(2.2, marches[rang][1], 2.0)
		var bloc := MeshInstance3D.new()
		bloc.mesh = marche
		var teinte := StandardMaterial3D.new()
		teinte.albedo_color = Color(Coupes.COULEUR_TROPHEES[rang])
		teinte.metallic = 0.4
		teinte.roughness = 0.35
		bloc.material_override = teinte
		bloc.position = Vector3(marches[rang][0], marches[rang][1] / 2.0, 0)
		scene.add_child(bloc)
		var numero := Label3D.new()
		numero.text = str(rang + 1)
		numero.font = TITRE
		numero.font_size = 150
		numero.outline_size = 30
		numero.modulate = Color.WHITE
		numero.outline_modulate = TEXTE
		numero.position = Vector3(marches[rang][0], marches[rang][1] / 2.0, -1.02)
		numero.rotation.y = PI
		scene.add_child(numero)
		# Le fruit, debout sur sa marche.
		var trouves: Array = Pilotes.PILOTES.filter(func(p): return p["nom"] == classement[rang]["nom"])
		if trouves.is_empty():
			continue
		var pilote: Dictionary = trouves[0]
		if classement[rang]["humain"]:
			var j: int = maxi(0, choix["pilotes"].find(Pilotes.PILOTES.find(pilote)))
			if Coupe.cadeau_gagne("skins"):
				pilote = Coupe.habiller(pilote, choix["skins"][j])
			if not _chapeau_du_joueur(j).is_empty():
				pilote = pilote.merged({"chapeau": _chapeau_du_joueur(j)}, true)
		var fruit := Node3D.new()
		Fruit._pilote(fruit, pilote, true)
		fruit.position = Vector3(marches[rang][0], marches[rang][1] - 0.5, 0)
		scene.add_child(fruit)
		sauteurs.append([fruit, fruit.position.y, rang * 1.3, 0.55 if rang == 0 else 0.12])
	# Les confettis.
	var papier := BoxMesh.new()
	papier.size = Vector3(0.14, 0.14, 0.02)
	var couleurs := StandardMaterial3D.new()
	couleurs.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	couleurs.vertex_color_use_as_albedo = true
	papier.material = couleurs
	var confettis := CPUParticles3D.new()
	confettis.mesh = papier
	confettis.amount = 160
	confettis.lifetime = 4.5
	confettis.preprocess = 2.0
	confettis.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	confettis.emission_box_extents = Vector3(4.5, 0.2, 1.5)
	confettis.position = Vector3(0, 7.0, 0)
	confettis.direction = Vector3.DOWN
	confettis.spread = 25.0
	confettis.gravity = Vector3(0, -1.2, 0)
	confettis.initial_velocity_min = 0.6
	confettis.initial_velocity_max = 1.8
	confettis.angular_velocity_min = -300.0
	confettis.angular_velocity_max = 300.0
	var melange := Gradient.new()
	melange.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	melange.colors = PackedColorArray([Color("#ff5252"), Color("#ffd740"), Color("#69f0ae"), Color("#40c4ff"), Color("#e040fb")])
	confettis.color_initial_ramp = melange
	scene.add_child(confettis)
	var camera := Camera3D.new()
	camera.fov = 40.0
	scene.add_child(camera)
	camera.position = Vector3(0, 3.4, -10.5)
	camera.look_at(Vector3(0, 2.0, 0))


# Le classement final de la coupe : on additionne les points, et le podium gagne un trophée.
func _fin_de_la_coupe() -> void:
	_nettoyer()
	_jouer(R.MUSIQUE_ARRIVEE)
	var coupe: Dictionary = Coupes.COUPES[grand_prix["coupe"]]
	var points: Dictionary = grand_prix["points"]
	var dernier: Array = grand_prix["dernier"]
	var noms: Array = points.keys()
	# À égalité de points, c'est la dernière course qui départage.
	noms.sort_custom(func(a, b):
		if points[a] != points[b]:
			return points[a] > points[b]
		return dernier.find(a) < dernier.find(b))
	var nos_noms: Array = grand_prix["humains"].map(func(i): return Pilotes.PILOTES[i]["nom"])

	resultats = _fond()
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	resultats.add_child(centre)
	var carte := _carte(centre, coupe["nom"] + ("  ·  avions" if choix["avions"] else "  ·  karts"))
	carte.custom_minimum_size.x = 460
	_texte(carte, "Classement final", 28, TEXTE, true)
	var place := 0
	for i in noms.size():
		var nom: String = noms[i]
		var a_nous := nos_noms.has(nom)
		if a_nous and place == 0:
			place = i + 1
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 14)
		carte.add_child(ligne)
		if i < 3:
			_pastilles(ligne, 1, 1, Color(Coupes.COULEUR_TROPHEES[i]), 18)
		else:
			_texte(ligne, "%d" % (i + 1), 20, DISCRET, true).custom_minimum_size.x = 18
		_texte(ligne, nom, 22, JAUNE if a_nous else TEXTE, a_nous).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_texte(ligne, "%d points" % points[nom], 20, JAUNE if a_nous else TEXTE)

	# Le trophée, les graines et le cadeau.
	var deja_gagnee := Coupe.gagnee(coupe["nom"])
	var graines := 0
	if place >= 1 and place <= 3:
		_texte(carte, "Trophée %s !" % ["d'or", "d'argent", "de bronze"][place - 1], 30, Color(Coupes.COULEUR_TROPHEES[place - 1]), true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if Coupe.noter(coupe["nom"], choix["avions"], place):
			graines = Coupes.GRAINES[place - 1]  # seulement pour un trophée meilleur qu'avant
	else:
		_texte(carte, "%de. Monte sur le podium pour gagner un trophée !" % place, 18, DISCRET, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if graines > 0:
		Magasin.gagner(graines)
		_texte(carte, "+ %d graines  (tu en as %d)" % [graines, Magasin.graines()], 18, JAUNE, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cadeau: Dictionary = coupe.get("cadeau", {})
	if not deja_gagnee and Coupe.gagnee(coupe["nom"]) and not cadeau.is_empty():
		var annonce := _texte(carte, "Cadeau : tu as gagné " + Coupe.cadeau_en_mots(coupe) + " !", 22, JAUNE, true)
		annonce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		annonce.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var explications := {
			"skins": "Choisis ta skin dans le menu, sous ton pilote.",
			"sac": "Tu démarres chaque course avec %d pépins." % Coupes.SAC_DE_PEPINS,
			"pepins_dores": "Tes pépins sont dorés : plus rapides, ils traversent les boucliers !",
		}
		for sorte in explications:
			if cadeau.has(sorte):
				var ligne := _texte(carte, explications[sorte], 16, TEXTE)
				ligne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				ligne.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var pilote: Dictionary = Pilotes.PILOTES[grand_prix["humains"][0]]
		var vehicule: Dictionary = Vehicules.VEHICULES[0]
		for p in Pilotes.PILOTES:
			if p["nom"] == cadeau.get("pilote", ""):
				pilote = p
		for v in Vehicules.VEHICULES:
			if v["nom"] == cadeau.get("vehicule", ""):
				vehicule = v
		if cadeau.has("skins"):
			pilote = Coupe.habiller(pilote, 1)  # pour montrer une skin
		if cadeau.has("pilote") or cadeau.has("vehicule") or cadeau.has("skins"):
			_apercu(carte, pilote, vehicule, choix["avions"])
			carte.get_child(carte.get_child_count() - 1).custom_minimum_size = Vector2(420, 110)

	var boutons := HBoxContainer.new()
	boutons.add_theme_constant_override("separation", 12)
	boutons.alignment = BoxContainer.ALIGNMENT_CENTER
	carte.add_child(boutons)
	var numero: int = grand_prix["coupe"]
	var encore := _bouton("Rejouer la coupe", ACCENT, Color.WHITE, 22)
	encore.pressed.connect(func():
		grand_prix = {}
		choix["coupe"] = numero
		_lancer(false))
	boutons.add_child(encore)
	var retour := _bouton("Menu", CARTE_CLAIRE, TEXTE, 22)
	retour.pressed.connect(_montrer_menu)
	boutons.add_child(retour)
	retour.grab_focus()
	if essai_coupe != "":
		print("Classement final : %s" % ", ".join(noms.map(func(n): return "%s %d" % [n, points[n]])))
		print("Place du joueur : %d, trophée noté : %d, coupe gagnée : %s" % [place, Coupe.trophee(coupe["nom"], choix["avions"]), Coupe.gagnee(coupe["nom"])])
		await get_tree().create_timer(1.5).timeout
		if essai_coupe != "-":
			get_viewport().get_texture().get_image().save_png(essai_coupe)
		get_tree().quit()


# ── Les essais automatiques ──────────────────────────────────

func _process(dt: float) -> void:
	angle += dt * 0.7
	if scene_titre != null and is_instance_valid(scene_titre):
		_animer_le_titre(dt)
	if rayures != null and is_instance_valid(rayures):
		rayures.position = Vector2(-96.0, -96.0) + Vector2.ONE * fposmod(angle * 22.0, 96.0)
	for plateau in tournants:
		if is_instance_valid(plateau):
			plateau.rotation.y = angle
	for s in sauteurs:
		if is_instance_valid(s[0]):
			s[0].position.y = s[1] + absf(sin(angle * 6.0 + s[2])) * s[3]
	if capture != "" and essai_derapage == "" and essai_bonus == "" and essai_raccourci == "" and essai_skate == "" and essai_duel == "" and course != null and course.temps > 4.0:
		get_viewport().get_texture().get_image().save_png(capture)
		get_tree().quit()
	if essai_duel != "" and course != null and course.duel != null:
		var kart = course.vues[0]["kart"]
		if course.temps >= essai_trace:
			essai_trace += 3.0
			print("t=%.0f vie=%d avance du boss=%.0f m pépins=%d jauge=%.2f touches=%d retours=%d/%d" % [course.temps, course.boss_kart.vie, course.boss_kart.distance - kart.distance, kart.pepins, kart.reserve, kart.touches, kart.retours, course.boss_kart.retours])
		if course.temps > 9.0 and capture == "" and essai_duel != "-":
			capture = "fait"
			get_viewport().get_texture().get_image().save_png(essai_duel)
	if essai_raccourci != "" and course != null and not course.piste.raccourcis.is_empty():
		var kart = course.vues[0]["kart"]
		var raccourci: Dictionary = course.piste.raccourcis[-1 if essai_secret else 0]
		if course.temps >= 0.5 and capture == "":
			capture = "pose"
			var entree: Transform3D = course.piste._repere_de(raccourci["courbe"], raccourci["longueur"] * 0.25)
			kart.placer(0.0, 0.0)
			kart.boule.position = entree.origin + Vector3.UP
			PhysicsServer3D.body_set_state(kart.boule.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, entree.origin + Vector3.UP))
			kart.cap = atan2(entree.basis.z.x, entree.basis.z.z)
			kart.position_piste = raccourci["de"] + 0.25 * raccourci["remplace"]
			kart.distance = kart.position_piste
			print("raccourci de %.0f m qui remplace %.0f m de route, de %.0f à %.0f" % [raccourci["longueur"], raccourci["remplace"], raccourci["de"], raccourci["de"] + raccourci["remplace"]])
		if course.temps >= essai_trace:
			essai_trace += 0.5
			print("t=%.1f position sur le tour=%.0f distance=%.0f vitesse=%.0f retours=%d touches=%d au_sol=%s raccourci=%s hauteur=%.1f" % [course.temps, kart.position_piste, kart.distance, kart.vitesse, kart.retours, kart.touches, kart.au_sol, kart.sur_raccourci, kart.boule.global_position.y])
		if course.temps > 2.0 and capture == "pose":
			capture = "fait"
			get_viewport().get_texture().get_image().save_png(essai_raccourci)
		if course.temps > 9.0:
			get_tree().quit()
	if essai_skate != "" and course != null:
		if course.temps > 6.0 and capture == "":
			capture = "fait"
			get_viewport().get_texture().get_image().save_png(essai_skate)
		if course.temps > course.duree + 5.0:
			var skateur = course.skateurs[0]
			print("score %d, meilleur combo %d, figures %d, chutes %d" % [skateur.score, skateur.meilleur_combo, skateur.figures, skateur.chutes])
			get_viewport().get_texture().get_image().save_png(essai_skate.replace(".png", "-fin.png"))
			get_tree().quit()
	if essai_tactile and capture == "" and course != null and course.tactile:
		# Pour les essais : deux doigts se posent sur « droite » et sur « Saut », et on regarde ce que reçoit le kart.
		if course.temps > 1.0 and essai_trace < 1.0:
			essai_trace = 1.0
			for doigt in [[0, "droite"], [1, "sauter"]]:
				var rond: Panel = course.pastilles[doigt[1]]["rond"]
				var appui := InputEventScreenTouch.new()
				appui.index = doigt[0]
				appui.pressed = true
				appui.position = rond.global_position + rond.size / 2.0
				Input.parse_input_event(appui)
		if course.temps > 1.5:
			var kart = course.vues[0]["kart"]
			print("TACTILE volant=%.1f gaz=%.1f saut=%s dérapage=%s" % [kart.commande.x, kart.commande.y, kart.bouton_saut, kart.bouton_derapage])
			get_tree().quit()
	if essai_bonus != "" and course != null:
		var kart = course.vues[0]["kart"]
		if essai_objet != "" and kart.objet == "" and course.temps > 2.0:
			kart.objet = essai_objet  # pour essayer un objet précis : on le redonne dès qu'il est utilisé
		if course.temps >= essai_trace:
			essai_trace += 0.25
			print("t=%.2f hauteur=%.2f pépins=%d objet=%s en vol=%d flaques=%d bouclier=%.1f turbo=%.1f vitesse=%.1f piment=%.1f citronnés=%d" % [course.temps, kart.ou_suis_je().y, kart.pepins, kart.objet, course.pepins.size(), course.flaques.size(), kart.bouclier, kart.turbo, kart.vitesse, kart.piment, course.karts.filter(func(k): return k.pique > 0.0).size()])
		if course.temps > 1.3 and capture == "":
			capture = "fait"
			get_viewport().get_texture().get_image().save_png(essai_bonus)
		if course.temps > 14.0:
			get_tree().quit()
	if essai_derapage != "" and course != null:
		var kart = course.vues[0]["kart"]
		if course.temps >= essai_trace:
			essai_trace += 0.25
			print("t=%.2f dérapage=%.0f charge=%.2f turbo=%.2f vitesse=%.1f jauge=%.2f boost=%s" % [course.temps, kart.derapage, kart.charge, kart.turbo, kart.vitesse, kart.reserve, kart.booste])
		if course.temps > 2.8 and capture == "":
			capture = "fait"
			get_viewport().get_texture().get_image().save_png(essai_derapage)
		if course.temps > 4.8 and capture == "fait":
			capture = "boost"
			get_viewport().get_texture().get_image().save_png(essai_derapage.replace(".png", "-boost.png"))
		if course.temps > 6.0:
			get_tree().quit()


# Photographie tous les pilotes côte à côte, vus de face, avec une cagette et une flaque.
# des_boss : true = on photographie les boss de l'histoire à la place des pilotes.
func _galerie(fichier: String, des_boss := false) -> void:
	var piste: Node3D = preload("res://jeu/piste.gd").new()
	add_child(piste)
	piste.construire(Circuits.CIRCUITS[0])
	var depart: Transform3D = piste.repere(20.0)
	for i in H.CHAPITRES.size() if des_boss else 0:
		var boss: Dictionary = H.CHAPITRES[i]["boss"]
		var modele := Node3D.new()
		Boss.creer(modele, boss["allure"], Color(boss["couleur"][0]), Color(boss["couleur"][1]))
		modele.transform = depart.translated_local(Vector3((i % 5 - 2 + (i / 5) * 0.5) * 4.6, 0, -(i / 5) * 7.0)).rotated_local(Vector3.UP, PI + (i % 5 - 2) * 0.22)
		add_child(modele)
	for i in 0 if des_boss else Pilotes.PILOTES.size():
		var fruit: Node3D = preload("res://jeu/fruit.gd").creer(Pilotes.PILOTES[i], Vehicules.VEHICULES[i % Vehicules.VEHICULES.size()], choix["avions"])
		fruit.transform = depart.translated_local(Vector3((i % 4 - 1.5) * 3.3, 0, -(i / 4) * 5.0)).rotated_local(Vector3.UP, PI + (i % 4 - 1.5) * 0.3)
		add_child(fruit)
	var camera := Camera3D.new()
	camera.fov = 50.0
	add_child(camera)
	camera.global_position = depart * (Vector3(0, 7.5, 13.5) if des_boss else Vector3(0, 5.0, 9.5))
	camera.look_at(depart * Vector3(0, 1.2 if des_boss else 0.8, -2.0))
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(fichier)
	get_tree().quit()


# Fait courir les ordinateurs seuls sur chaque circuit et écrit le résultat.
func _simuler() -> void:
	_nettoyer()
	if essai_circuit >= Circuits.CIRCUITS.size():
		get_tree().quit()
		return
	course = Course.new()
	course.meteo = essai_meteo
	add_child(course)
	var sorte: String = Modes.EPREUVES[choix["epreuve"]]["cle"]
	course.demarrer(Circuits.CIRCUITS[essai_circuit], [], [], 0, choix["avions"], "", "course" if sorte in ["coupe", "histoire"] else sorte)
	print("%s : %.0f m par tour, %d tours" % [Circuits.CIRCUITS[essai_circuit]["nom"], course.piste.longueur, course.piste.tours])
	course.finie.connect(func(classement: Array):
		for r in classement:
			print("  %-8s %s" % [r["nom"], ("%.1f s" % r["temps"]) if r["temps"] >= 0.0 else "PAS ARRIVÉ"])
		for kart in course.karts:
			print("  · %-8s retours en piste %d, vitesse max %.0f, hauteur max %.1f" % [kart.pilote["nom"], kart.retours, kart.vitesse_max, kart.hauteur_max])
		essai_circuit += 1
		_simuler.call_deferred())
