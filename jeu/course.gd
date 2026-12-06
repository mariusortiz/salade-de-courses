# Une course : la piste, les karts, les bonus, les écrans des joueurs et le classement.
extends Node

signal finie(resultats: Array)
signal quittee  # le joueur a touché le bouton « Menu » (sur tablette)

const Pilotes = preload("res://donnees/pilotes.gd")
const Piste = preload("res://jeu/piste.gd")
const Vehicules = preload("res://donnees/vehicules.gd")
const Kart = preload("res://jeu/kart.gd")
const Avion = preload("res://jeu/avion.gd")
const R = preload("res://donnees/reglages.gd")
const Coupes = preload("res://donnees/coupes.gd")
const Coupe = preload("res://jeu/coupe.gd")
const Boss = preload("res://jeu/boss.gd")
const Duel = preload("res://jeu/duel.gd")
const H = preload("res://donnees/histoire.gd")
const Meteo = preload("res://donnees/meteo.gd")
const Polices = preload("res://jeu/polices.gd")
const Sons = preload("res://jeu/sons.gd")
const Fleche = preload("res://jeu/fleche.gd")

# Sur une tablette, il n'y a ni clavier ni manette : on pose des boutons sur l'écran.
var tactile := false    # true = les boutons tactiles sont affichés (un seul joueur)
var doigts := {}        # où est posé chaque doigt : son numéro → sa position sur l'écran
var pastilles := {}     # les boutons tactiles : leur nom → {"rond": le dessin, "texte": son étiquette, "rayon": sa taille}
var niveau := 1         # la difficulté : le numéro dans R.NIVEAUX (0 = facile, 1 = normal, 2 = difficile)
var chapeaux: Array = []  # le chapeau de chaque joueur ({} = aucun, voir donnees/chapeaux.gd)
var dernier_bip := 99   # le dernier chiffre du compte à rebours qu'on a fait sonner
var acceleration_auto := false  # true = les karts des joueurs avancent tout seuls (réglage du menu)
var utilise := {}  # pour chaque joueur, ce que fait la touche « utiliser » tant qu'elle est tenue

const FLECHES := [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
const LETTRES := [KEY_W, KEY_S, KEY_A, KEY_D]  # Z Q S D sur un clavier français

# Au clavier, trois touches seulement, dans l'ordre :
#   sauter (et déraper si on la tient en tournant), utiliser (l'objet, sinon un pépin), lâcher le boost.
# Elles sont repérées par leur place sur le clavier : KEY_SEMICOLON est la touche M d'un clavier français.
# Tout seul, on a les touches des deux joueurs : Espace C V sous la main gauche, K L M sous la droite.
const TOUCHES_JOUEUR_1 := [[KEY_K], [KEY_L], [KEY_SEMICOLON]]
const TOUCHES_JOUEUR_2 := [[KEY_SPACE], [KEY_C], [KEY_V]]
const TOUCHES_SEUL := [[KEY_SPACE, KEY_K], [KEY_C, KEY_L, KEY_ENTER], [KEY_V, KEY_SEMICOLON]]
# Sur la manette, le boost est sur la gâchette gauche (voir _boutons).
const MANETTE := [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_X, JOY_BUTTON_Y]
const NOMS_OBJETS := {"": "rien", "turbo": "turbo", "bouclier": "bouclier", "jus": "jus", "chataigne": "châtaigne", "citron": "citron", "piment": "piment"}

var piste: Node3D
var karts: Array = []
var vues: Array = []
var temps := -3.5   # négatif pendant le compte à rebours
var fin := -1.0
var annoncee := false
var demo := false   # true = l'ordinateur conduit aussi les karts des joueurs
var scenario := Callable()  # pour les essais : remplace le clavier du joueur 1
var pepins: Array = []   # les pépins en vol
var flaques: Array = []  # les flaques de jus sur la route
var aerien := false      # true = le mode Avions
var epreuve := "course"  # la façon de jouer (voir donnees/modes.gd)
var sortis: Array = []   # les karts éliminés, dans l'ordre
var manche := 1          # Élimination : le numéro du tour en cours
var patate := {}         # Patate chaude : qui la porte, quand elle éclate
var patate_visible: MeshInstance3D
var prochaine_patate := 3.0
var trace: Array = []    # Contre-la-montre : la course du joueur, notée dix fois par seconde
var fantome: Array = []  # Contre-la-montre : la trace de sa meilleure course
var fantome_visible: Node3D
var record := -1.0
var tenues: Array = []  # la skin de chaque joueur (numéro dans Coupes.SKINS)
var ordis: Array = []   # Coupe : les adversaires imposés, [numéro du pilote, numéro du véhicule]
var boss := {}          # Histoire : le boss à affronter en duel (voir donnees/histoire.gd)
var boss_kart: Node3D
var duel: Node3D        # les attaques du boss et sa barre de vie (voir duel.gd)
var meteo := ""         # le temps qu'il fait ("" = tiré au hasard, voir donnees/meteo.gd)
var gras: Font = Polices.gras()   # la police des textes à l'écran
var grand: Font = Polices.titre()  # celle des gros textes : la place, « Partez ! »


# humains : les numéros des pilotes des joueurs. vehicules : le numéro du véhicule de chacun.
# tours : 0 = le nombre de tours écrit dans le circuit.
# en_avion : true = le mode Avions. regle : l'effet du défi du jour ("" = aucun).
# sorte : l'épreuve ("course", "elimination", "chrono", "chasse", "patate", ou "duel" contre un boss).
func demarrer(circuit: Dictionary, humains: Array, vehicules: Array = [], tours := 0, en_avion := false, regle := "", sorte := "course") -> void:
	aerien = en_avion
	epreuve = sorte
	piste = Piste.new()
	piste.regle = regle
	piste.meteo = meteo
	piste.niveau = R.NIVEAUX[clampi(niveau, 0, R.NIVEAUX.size() - 1)]
	add_child(piste)
	piste.construire(circuit, aerien)
	if tours > 0:
		piste.tours = tours

	# La grille de départ : deux par deux derrière la ligne, les joueurs au fond.
	# Les ordinateurs sont tirés au hasard parmi les autres pilotes, avec un véhicule au hasard.
	# (Un pilote qui s'achète au magasin reste rare : les ordinateurs ne le prennent pas.)
	var autres: Array = range(Pilotes.PILOTES.size()).filter(func(i): return not humains.has(i) and not Pilotes.PILOTES[i].has("prix"))
	autres.shuffle()
	var grille: Array = []
	if epreuve == "chrono" and not humains.is_empty():
		autres = []  # contre la montre, on est seul sur la piste
	for i in autres.slice(0, maxi(0, R.NOMBRE_DE_KARTS - humains.size())):
		grille.append([i, false, Vehicules.VEHICULES.pick_random()])
	if not ordis.is_empty():
		grille = ordis.map(func(o): return [o[0], false, Vehicules.VEHICULES[o[1]]])
	if epreuve == "duel":
		grille = [[-1, false, {}]]  # un duel : le boss, et le joueur
	for j in humains.size():
		grille.append([humains[j], true, Vehicules.VEHICULES[vehicules[j] if j < vehicules.size() else 0]])
	var joueur := 0
	for n in grille.size():
		var kart: Node3D = Avion.new() if aerien else Kart.new()
		var pilote: Dictionary = Pilotes.PILOTES[maxi(0, grille[n][0])]
		if grille[n][0] < 0:
			# Le boss : sa fiche sert de pilote, avec sa couleur et celle de son char.
			kart = Boss.new()
			boss_kart = kart
			pilote = boss.merged({"couleurs": boss["couleur"], "couleur": boss["couleur"][0], "kart": boss["couleur"][1],
				"vitesse": 3, "acceleration": 3, "maniabilite": 3}, true)
		if grille[n][1]:
			# Les cadeaux des coupes : la skin, le sac de pépins, les pépins dorés.
			pilote = Coupe.habiller(pilote, tenues[joueur] if joueur < tenues.size() else 0)
			if joueur < chapeaux.size() and not chapeaux[joueur].is_empty():
				pilote = pilote.merged({"chapeau": chapeaux[joueur]}, true)
			joueur += 1
		kart.preparer(pilote, piste, grille[n][1], grille[n][2])
		if grille[n][1]:
			kart.dores = Coupe.cadeau_gagne("pepins_dores")
			if Coupe.cadeau_gagne("sac"):
				kart.pepins = Coupes.SAC_DE_PEPINS
		add_child(kart)
		if aerien:
			kart.placer(-5.0 - (n >> 1) * 8.0, -4.0 if n % 2 == 0 else 4.0)
		else:
			kart.placer(-4.0 - (n >> 1) * 4.0, -2.5 if n % 2 == 0 else 2.5)
		kart.distance = kart.position_piste - piste.longueur
		if demo:
			kart.auto = true
		kart.adversaires = karts
		if regle == "pepins":
			kart.pepins = R.PEPINS_MAXIMUM
		kart.tire.connect(_lancer_un_pepin)
		kart.verse.connect(_verser_du_jus)
		kart.pose.connect(_poser_une_chataigne)
		kart.presse.connect(_piquer)
		karts.append(kart)

	_preparer_l_epreuve()

	# Un écran par joueur, l'un au-dessus de l'autre.
	var ecran := VBoxContainer.new()
	ecran.set_anchors_preset(Control.PRESET_FULL_RECT)
	ecran.add_theme_constant_override("separation", 4)
	add_child(ecran)
	var joueurs := karts.filter(func(k): return k.humain)
	for kart in joueurs:
		var cellule := Control.new()
		cellule.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ecran.add_child(cellule)
		var cadre := SubViewportContainer.new()
		cadre.stretch = true
		cadre.set_anchors_preset(Control.PRESET_FULL_RECT)
		cellule.add_child(cadre)
		var fenetre := SubViewport.new()
		fenetre.msaa_3d = Viewport.MSAA_2X
		cadre.add_child(fenetre)
		var camera := Camera3D.new()
		camera.fov = 65.0
		camera.far = 800.0
		fenetre.add_child(camera)
		camera.current = true
		vues.append({
			"kart": kart,
			"cellule": cellule,
			"camera": camera,
			"cap": kart.cap,
			"tour": _panneau(cellule, false, false, 24),
			"place": _panneau(cellule, true, false, 44),
			"message": _texte(cellule, 120, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER),
			"bonus": _panneau(cellule, false, not tactile, 22),
			"annonce": _texte(cellule, 54, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_TOP),
		})
		vues[-1]["annonce"].offset_top = 80
		vues[-1]["jauge"] = _jauge(cellule)
		vues[-1]["carte"] = _mini_carte(cellule, joueurs.size() > 1)
		vues[-1]["eclat"] = _voile(cellule)
		vues[-1]["moteur"] = Sons.boucle(self, "moteur")
		vues[-1]["glisse"] = Sons.boucle(self, "derapage")
		vues[-1]["avant"] = {}
		vues[-1]["sens"] = 0.0
		if tactile:
			# Sur tablette, le bas de l'écran est pris par les boutons : la jauge monte sous la place.
			vues[-1]["bonus"].get_parent().visible = false  # le bouton « Objet » dit déjà ce qu'on a
			vues[-1]["jauge"]["fond"].set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			vues[-1]["jauge"]["fond"].offset_left = -302.0
			vues[-1]["jauge"]["fond"].offset_right = -14.0
			vues[-1]["jauge"]["fond"].offset_top = 88.0
			vues[-1]["jauge"]["fond"].offset_bottom = 124.0
			_poser_les_boutons_tactiles(cellule)
		# La météo : ce qui tombe du ciel suit la caméra, et on prévient le joueur si ça glisse.
		_faire_tomber(camera, piste.temps_du_jour.get("tombe", ""))
		if piste.temps_du_jour.get("texte", "") != "":
			kart.annonce = piste.temps_du_jour["texte"]
			kart.annonce_temps = 3.4
		if aerien:
			# Le repère du prochain anneau : chaque joueur a le sien, que l'autre caméra ne montre pas.
			var numero := vues.size() - 1
			var tour_jaune := TorusMesh.new()
			tour_jaune.inner_radius = piste.RAYON_ANNEAU + 0.5
			tour_jaune.outer_radius = piste.RAYON_ANNEAU + 1.4
			tour_jaune.rings = 32
			var jaune := StandardMaterial3D.new()
			jaune.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			jaune.albedo_color = Color(R.COULEUR_ANNEAUX[2])
			var cible := MeshInstance3D.new()
			cible.mesh = tour_jaune
			cible.material_override = jaune
			cible.layers = 1 << (10 + numero)
			cible.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(cible)
			vues[-1]["cible"] = cible
			camera.cull_mask &= ~(1 << (11 - numero))
	if epreuve == "duel" and not joueurs.is_empty():
		duel = Duel.new()
		add_child(duel)
		duel.preparer(self, boss_kart, joueurs[0], vues[0]["cellule"], vues[0]["camera"])
	_cameras(1.0)


# Un texte dans un petit panneau sombre, rangé dans un coin de l'écran du joueur.
func _panneau(parent: Control, a_droite: bool, en_bas: bool, taille: int) -> Label:
	var marge := MarginContainer.new()
	marge.set_anchors_preset(Control.PRESET_FULL_RECT)
	marge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for cote in ["left", "right", "top", "bottom"]:
		marge.add_theme_constant_override("margin_" + cote, 14)
	parent.add_child(marge)
	var cadre := PanelContainer.new()
	cadre.size_flags_horizontal = Control.SIZE_SHRINK_END if a_droite else Control.SIZE_SHRINK_BEGIN
	cadre.size_flags_vertical = Control.SIZE_SHRINK_END if en_bas else Control.SIZE_SHRINK_BEGIN
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color("#1d2433", 0.72)
	fond.set_corner_radius_all(16)
	fond.set_content_margin_all(6)
	fond.content_margin_left = 16
	fond.content_margin_right = 16
	cadre.add_theme_stylebox_override("panel", fond)
	marge.add_child(cadre)
	var texte := Label.new()
	texte.add_theme_font_size_override("font_size", taille)
	texte.add_theme_font_override("font", grand if taille >= 40 else gras)
	cadre.add_child(texte)
	return texte


func _texte(parent: Control, taille: int, horizontal: int, vertical: int) -> Label:
	var texte := Label.new()
	texte.set_anchors_preset(Control.PRESET_FULL_RECT)
	texte.offset_left = 20
	texte.offset_right = -20
	texte.offset_top = 10
	texte.offset_bottom = -10
	texte.horizontal_alignment = horizontal
	texte.vertical_alignment = vertical
	texte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texte.add_theme_font_size_override("font_size", taille)
	texte.add_theme_font_override("font", grand if taille >= 40 else gras)
	texte.add_theme_color_override("font_outline_color", Color("#1d2433"))
	texte.add_theme_constant_override("outline_size", int(taille / 4.0))
	parent.add_child(texte)
	return texte


# La pluie ou la neige : des gouttes ou des flocons qui naissent au-dessus de la caméra.
func _faire_tomber(camera: Camera3D, quoi: String) -> void:
	if quoi == "":
		return
	var matiere := StandardMaterial3D.new()
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var chute := CPUParticles3D.new()
	chute.local_coords = false  # une goutte tombe tout droit, même si la caméra tourne
	chute.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	chute.emission_box_extents = Vector3(24, 1, 24)
	chute.position = Vector3(0, 13, -16)  # au-dessus de la caméra, et un peu devant
	chute.gravity = Vector3.ZERO
	chute.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if quoi == "pluie":
		var goutte := BoxMesh.new()
		goutte.size = Vector3(0.03, 0.9, 0.03)
		matiere.albedo_color = Color(0.82, 0.9, 1.0, 0.4)
		matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		goutte.material = matiere
		chute.mesh = goutte
		chute.amount = Meteo.PLUIE_GOUTTES
		chute.lifetime = 0.75
		chute.direction = Vector3(0.12, -1, 0)
		chute.spread = 2.0
		chute.initial_velocity_min = 30.0
		chute.initial_velocity_max = 36.0
	else:
		var flocon := SphereMesh.new()
		flocon.radius = 0.06
		flocon.height = 0.12
		flocon.radial_segments = 6
		flocon.rings = 3
		matiere.albedo_color = Color.WHITE
		flocon.material = matiere
		chute.mesh = flocon
		chute.amount = Meteo.NEIGE_FLOCONS
		chute.lifetime = 5.0
		chute.direction = Vector3(0.2, -1, 0.1)
		chute.spread = 22.0
		chute.initial_velocity_min = 3.5
		chute.initial_velocity_max = 6.0
		chute.emission_box_extents = Vector3(30, 8, 30)
	chute.preprocess = chute.lifetime
	camera.add_child(chute)


# La jauge de boost, en bas à droite de l'écran du joueur.
func _jauge(parent: Control) -> Dictionary:
	var largeur := 280.0
	var fond := Panel.new()
	fond.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fond.offset_left = -largeur - 22.0
	fond.offset_right = -14.0
	fond.offset_top = -50.0
	fond.offset_bottom = -14.0
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cadre := StyleBoxFlat.new()
	cadre.bg_color = Color("#1d2433", 0.8)
	cadre.set_corner_radius_all(18)
	cadre.set_border_width_all(3)
	cadre.border_color = Color("#f4f6ff")
	fond.add_theme_stylebox_override("panel", cadre)
	parent.add_child(fond)
	var plein := Panel.new()
	plein.position = Vector2(4, 4)
	plein.size = Vector2(0, 28)
	plein.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var couleur := StyleBoxFlat.new()
	couleur.set_corner_radius_all(14)
	plein.add_theme_stylebox_override("panel", couleur)
	fond.add_child(plein)
	var nom := Label.new()
	nom.set_anchors_preset(Control.PRESET_FULL_RECT)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nom.add_theme_font_size_override("font_size", 17)
	nom.add_theme_font_override("font", gras)
	nom.add_theme_color_override("font_outline_color", Color("#1d2433"))
	nom.add_theme_constant_override("outline_size", 6)
	fond.add_child(nom)
	return {"plein": plein, "couleur": couleur, "nom": nom, "largeur": largeur, "fond": fond}


func _montrer_la_jauge(jauge: Dictionary, kart: Node3D, touche: String) -> void:
	var pleine: bool = kart.reserve >= 1.0
	jauge["plein"].size.x = jauge["largeur"] * kart.reserve
	jauge["plein"].visible = kart.reserve > 0.03
	# Jaune quand elle se remplit, orange quand on s'en sert, et elle clignote quand elle est pleine.
	var teinte := Color(R.COULEUR_BOOST[1 if kart.booste else 0])
	if pleine and not kart.booste and int(temps * 4.0) % 2 == 0:
		teinte = Color.WHITE
	jauge["couleur"].bg_color = teinte
	jauge["nom"].text = ("BOOST : touche %s" % touche) if kart.reserve >= R.BOOST_MINIMUM and not tactile else "BOOST"


# ── Les commandes des joueurs ────────────────────────────────

func _lire(joueur: int) -> Vector2:
	var claviers: Array = [FLECHES, LETTRES]
	if vues.size() > 1:
		claviers = [FLECHES] if joueur == 0 else [LETTRES]
	var gaz := 0.0
	var volant := 0.0
	for c in claviers:
		gaz += float(Input.is_physical_key_pressed(c[0])) - float(Input.is_physical_key_pressed(c[1]))
		volant += float(Input.is_physical_key_pressed(c[3])) - float(Input.is_physical_key_pressed(c[2]))

	# Une manette, si elle est branchée : le stick pour tourner, A pour accélérer, B pour freiner.
	if Input.get_connected_joypads().has(joueur):
		var stick := Input.get_joy_axis(joueur, JOY_AXIS_LEFT_X)
		if absf(stick) > 0.2:
			volant += stick
		volant += float(Input.is_joy_button_pressed(joueur, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(joueur, JOY_BUTTON_DPAD_LEFT))
		if Input.is_joy_button_pressed(joueur, JOY_BUTTON_A) or Input.get_joy_axis(joueur, JOY_AXIS_TRIGGER_RIGHT) > 0.3:
			gaz += 1.0
		if Input.is_joy_button_pressed(joueur, JOY_BUTTON_B):
			gaz -= 1.0
		# En avion, le stick sert aussi à monter et à descendre.
		if aerien and absf(Input.get_joy_axis(joueur, JOY_AXIS_LEFT_Y)) > 0.2:
			gaz -= Input.get_joy_axis(joueur, JOY_AXIS_LEFT_Y)
	# Les boutons tactiles : les flèches, et le frein (en avion : haut et bas).
	if tactile:
		volant += float(_touche_tactile("droite")) - float(_touche_tactile("gauche"))
		# En avion, la flèche du haut fait monter (au clavier, c'est le contraire : comme un vrai manche).
		var sens := -1.0 if aerien and not R.AVION_HAUT_MONTE else 1.0
		gaz += sens * (float(_touche_tactile("haut")) - float(_touche_tactile("bas")))
	# L'accélération automatique : le kart avance tout seul, et « bas » freine.
	# Sur tablette, c'est toujours comme ça : il n'y a pas de bouton pour accélérer.
	if (acceleration_auto or tactile) and not aerien and gaz >= 0.0:
		gaz = 1.0
	return Vector2(clampf(volant, -1.0, 1.0), clampf(gaz, -1.0, 1.0))


# Les cinq boutons d'un joueur : déraper, sauter, tirer, utiliser l'objet, lâcher le boost.
# La manette a un bouton pour chacun. Le clavier n'a que trois touches (voir TOUCHES_SEUL).
func _boutons(joueur: int) -> Array:
	var touches: Array = TOUCHES_SEUL
	if vues.size() > 1:
		touches = TOUCHES_JOUEUR_1 if joueur == 0 else TOUCHES_JOUEUR_2
	var appuyes: Array = []
	for b in 5:
		appuyes.append(Input.get_joy_axis(joueur, JOY_AXIS_TRIGGER_LEFT) > 0.3 if b == 4 else Input.is_joy_button_pressed(joueur, MANETTE[b]))
	var clavier: Array = touches.map(func(liste): return liste.any(func(t): return Input.is_physical_key_pressed(t)))
	if tactile:
		clavier = [clavier[0] or _touche_tactile("sauter") or _touche_tactile("sauter2"), clavier[1] or _touche_tactile("utiliser"), clavier[2] or _touche_tactile("boost")]
	# La première touche fait sauter, et déraper si on la tient en tournant.
	appuyes[0] = appuyes[0] or clavier[0]
	appuyes[1] = appuyes[1] or clavier[0]
	# La deuxième utilise l'objet si on en a un, sinon elle tire un pépin. On choisit au moment
	# où on appuie, pour ne pas faire les deux d'un coup.
	if not clavier[1]:
		utilise[joueur] = -1
	elif utilise.get(joueur, -1) < 0:
		utilise[joueur] = 3 if vues[joueur]["kart"].objet != "" else 2
	if clavier[1]:
		appuyes[utilise[joueur]] = true
	appuyes[4] = appuyes[4] or clavier[2]
	return appuyes


# ── Les boutons tactiles ─────────────────────────────────────

# Les boutons sont des ronds dessinés sur l'écran. On ne se sert pas de vrais boutons, parce qu'il
# faut pouvoir en tenir plusieurs à la fois (tourner et sauter), avec plusieurs doigts.
# Leur place est comptée depuis le coin en bas à gauche (les flèches) ou en bas à droite (les actions).
# Les boutons tactiles. coin : -1 = accroché en bas à gauche, 1 = en bas à droite.
# ou : la distance du milieu du bouton jusqu'à ce coin.
# Une flèche dans chaque coin, sous les pouces. « Saut » existe des deux côtés : pour déraper,
# on tourne avec un pouce et on tient « Saut » avec l'autre.
const BOUTONS_TACTILES := {
	"gauche": {"coin": -1, "ou": Vector2(95, 130), "rayon": 78.0, "texte": "", "fleche": Vector2.LEFT, "couleur": "#42a5f5"},
	"droite": {"coin": 1, "ou": Vector2(95, 130), "rayon": 78.0, "texte": "", "fleche": Vector2.RIGHT, "couleur": "#42a5f5"},
	"sauter": {"coin": -1, "ou": Vector2(95, 305), "rayon": 64.0, "texte": "Saut", "couleur": "#66bb6a"},
	"sauter2": {"coin": 1, "ou": Vector2(95, 305), "rayon": 64.0, "texte": "Saut", "couleur": "#66bb6a"},
	"utiliser": {"coin": -1, "ou": Vector2(255, 95), "rayon": 62.0, "texte": "Objet", "couleur": "#ffa726"},
	"boost": {"coin": 1, "ou": Vector2(255, 95), "rayon": 62.0, "texte": "Boost", "couleur": "#ef5350"},
	"bas": {"coin": -1, "ou": Vector2(245, 240), "rayon": 46.0, "texte": "Frein", "couleur": "#78909c"},
}
# En avion : monter et descendre prennent la place des deux « Saut », et le petit bouton freine.
const BOUTONS_TACTILES_AVION := {
	"gauche": {"coin": -1, "ou": Vector2(95, 130), "rayon": 78.0, "texte": "", "fleche": Vector2.LEFT, "couleur": "#42a5f5"},
	"droite": {"coin": 1, "ou": Vector2(95, 130), "rayon": 78.0, "texte": "", "fleche": Vector2.RIGHT, "couleur": "#42a5f5"},
	"haut": {"coin": -1, "ou": Vector2(95, 305), "rayon": 64.0, "texte": "", "fleche": Vector2.UP, "couleur": "#42a5f5"},
	"bas": {"coin": 1, "ou": Vector2(95, 305), "rayon": 64.0, "texte": "", "fleche": Vector2.DOWN, "couleur": "#42a5f5"},
	"utiliser": {"coin": -1, "ou": Vector2(255, 95), "rayon": 62.0, "texte": "Objet", "couleur": "#ffa726"},
	"boost": {"coin": 1, "ou": Vector2(255, 95), "rayon": 62.0, "texte": "Boost", "couleur": "#ef5350"},
	"sauter": {"coin": -1, "ou": Vector2(245, 240), "rayon": 46.0, "texte": "Frein", "couleur": "#78909c"},
}

func _poser_les_boutons_tactiles(parent: Control) -> void:
	var boutons: Dictionary = BOUTONS_TACTILES_AVION if aerien else BOUTONS_TACTILES
	for nom in boutons:
		var fiche: Dictionary = boutons[nom]
		var rayon: float = fiche["rayon"]
		var rond := Panel.new()
		rond.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rond.size = Vector2(rayon, rayon) * 2.0
		# Accroché au coin du bas : le bouton reste à sa place quelle que soit la forme de l'écran.
		rond.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if fiche["coin"] < 0 else Control.PRESET_BOTTOM_RIGHT)
		rond.offset_left = (fiche["ou"].x - rayon) if fiche["coin"] < 0 else (-fiche["ou"].x - rayon)
		rond.offset_right = rond.offset_left + rayon * 2.0
		rond.offset_top = -fiche["ou"].y - rayon
		rond.offset_bottom = -fiche["ou"].y + rayon
		var style := StyleBoxFlat.new()
		style.bg_color = Color(Color(fiche["couleur"]), 0.5)
		style.set_corner_radius_all(int(rayon))
		style.set_border_width_all(4)
		style.border_color = Color(1, 1, 1, 0.75)
		rond.add_theme_stylebox_override("panel", style)
		parent.add_child(rond)
		var texte := Label.new()
		texte.set_anchors_preset(Control.PRESET_FULL_RECT)
		texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		texte.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		texte.text = fiche["texte"]
		texte.add_theme_font_override("font", grand)
		texte.add_theme_font_size_override("font_size", 30 if rayon > 70.0 else 22)
		texte.add_theme_color_override("font_outline_color", Color("#1d2433"))
		texte.add_theme_constant_override("outline_size", 8)
		rond.add_child(texte)
		if fiche.has("fleche"):
			# Les flèches sont dessinées : les polices du jeu n'en ont pas.
			var fleche := Fleche.creer(fiche["fleche"], rayon * 0.42, Color.WHITE, Color("#1d2433"))
			fleche.set_anchors_preset(Control.PRESET_FULL_RECT)
			rond.add_child(fleche)
		pastilles[nom] = {"rond": rond, "style": style, "texte": texte, "rayon": rayon, "couleur": Color(fiche["couleur"])}
	# Un vrai bouton, en haut au milieu, pour arrêter la course et revenir au menu.
	var sortie := Button.new()
	sortie.text = "Menu"
	sortie.add_theme_font_override("font", gras)
	sortie.add_theme_font_size_override("font_size", 20)
	sortie.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	sortie.offset_top = 14.0
	sortie.offset_left = -50.0
	sortie.offset_right = 50.0
	sortie.offset_bottom = 58.0
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color("#1d2433", 0.72)
	fond.set_corner_radius_all(16)
	for etat in ["normal", "hover", "pressed", "focus"]:
		sortie.add_theme_stylebox_override(etat, fond)
	sortie.focus_mode = Control.FOCUS_NONE
	sortie.pressed.connect(func(): quittee.emit())
	parent.add_child(sortie)


# Un doigt est-il posé sur ce bouton ? (On compte un peu plus large que le rond : c'est plus facile à viser.)
func _touche_tactile(nom: String) -> bool:
	if not pastilles.has(nom):
		return false
	var rond: Panel = pastilles[nom]["rond"]
	var centre: Vector2 = rond.global_position + rond.size / 2.0
	for doigt in doigts.values():
		if doigt.distance_to(centre) < pastilles[nom]["rayon"] * 1.2:
			return true
	return false


# On suit chaque doigt : quand il se pose, quand il glisse, quand il se lève.
func _input(evenement: InputEvent) -> void:
	if not tactile:
		return
	if evenement is InputEventScreenTouch:
		if evenement.pressed:
			doigts[evenement.index] = evenement.position
		else:
			doigts.erase(evenement.index)
	elif evenement is InputEventScreenDrag:
		doigts[evenement.index] = evenement.position


# Les boutons s'allument sous le doigt, et celui de l'objet dit ce qu'on a en réserve.
func _montrer_les_boutons_tactiles(kart: Node3D) -> void:
	for nom in pastilles:
		var p: Dictionary = pastilles[nom]
		var allume: bool = _touche_tactile(nom)
		p["style"].bg_color = Color(p["couleur"].lightened(0.25) if allume else p["couleur"], 0.85 if allume else 0.5)
	if kart.objet != "":
		pastilles["utiliser"]["texte"].text = str(NOMS_OBJETS.get(kart.objet, kart.objet)).capitalize()
	else:
		pastilles["utiliser"]["texte"].text = ("Pépin\n×%d" % kart.pepins) if kart.pepins > 0 else "—"
	# Le boost ne s'allume vraiment que quand la jauge est assez remplie.
	pastilles["boost"]["rond"].modulate.a = 1.0 if kart.reserve >= R.BOOST_MINIMUM or kart.booste else 0.4


# ── Le déroulement ───────────────────────────────────────────

func _physics_process(dt: float) -> void:
	temps += dt
	if temps < 0.0:
		return
	for i in vues.size():
		_commander(vues[i]["kart"], _lire(i), _boutons(i))
	if scenario.is_valid():
		var ordres: Array = scenario.call(temps)
		_commander(vues[0]["kart"], ordres[0], ordres[1])
	_ramasser_les_cagettes()
	_avancer_les_pepins(dt)
	_surveiller_les_flaques()
	for o in piste.obstacles:
		for kart in karts:
			if kart.ou_suis_je().distance_to(o["noeud"].position) < (3.0 if aerien else 2.1):
				kart.heurter()
	var but: float = piste.longueur * piste.tours
	for kart in karts:
		kart.actif = true
		if kart.arrivee < 0.0 and kart.distance >= but:
			kart.arrivee = temps
			kart.auto = true  # après l'arrivée, l'ordinateur fait le tour d'honneur

	# Chaque épreuve a sa règle, et sa façon de finir.
	var vivants := karts.filter(func(k): return not k.elimine)
	var attendus := karts.filter(func(k): return k.humain) if not vues.is_empty() else karts
	var terminee := false
	match epreuve:
		"elimination", "patate":
			if epreuve == "elimination":
				_eliminer_le_dernier(vivants)
			else:
				_faire_tourner_la_patate(vivants)
			vivants = karts.filter(func(k): return not k.elimine)
			if vivants.size() == 1 and vivants[0].arrivee < 0.0:
				vivants[0].arrivee = temps  # le dernier en piste a gagné
			# C'est fini quand il ne reste qu'un kart, ou quand tous les joueurs sont éliminés.
			terminee = vivants.size() <= 1 or not attendus.any(func(k): return not k.elimine)
		"chasse":
			_ramasser_les_graines()
			terminee = temps >= R.CHASSE_DUREE
		"duel":
			# Le duel finit quand le boss est K.-O., ou dès que l'un des deux passe la ligne.
			duel.avancer(dt)
			if boss_kart.ko and duel.joueur.arrivee < 0.0:
				duel.joueur.arrivee = temps
			terminee = karts.any(func(k): return k.arrivee >= 0.0)
		_:
			if epreuve == "chrono":
				_suivre_le_fantome()
			terminee = attendus.all(func(k): return k.arrivee >= 0.0)
	if fin < 0.0 and (terminee or temps > 600.0):
		fin = temps
	if fin >= 0.0 and temps > fin + 2.5 and not annoncee:
		annoncee = true
		finie.emit(classement().map(func(k): return {"nom": k.pilote["nom"], "temps": k.arrivee, "humain": k.humain,
			"touches": k.touches, "retours": k.retours, "tirs": k.tirs, "cagettes": k.cagettes, "glisses": k.glisses,
			"score": k.score, "detail": _detail(k), "boss": k == boss_kart, "vie": k.vie if k == boss_kart else 0}))


# ── Les épreuves ─────────────────────────────────────────────

func _preparer_l_epreuve() -> void:
	match epreuve:
		"elimination":
			piste.tours = maxi(1, karts.size() - 1)  # un éliminé par tour
		"chasse":
			piste.tours = 999
			for i in R.CHASSE_GRAINES:
				piste.semer()
		"duel":
			# Le boss roule à peu près aussi vite que le joueur, quel que soit son pilote.
			for kart in karts:
				if kart != boss_kart:
					boss_kart.vmax = kart.vmax * float(boss["niveau"]) * float(piste.niveau.get("boss", 1.0))
					boss_kart.acceleration = kart.acceleration * 1.2
					boss_kart.braquage = 2.6
					boss_kart.cote = 0.0
					kart.pepins = maxi(kart.pepins, H.PEPINS_DU_DUEL)
		"patate":
			piste.tours = 999
			for kart in karts:
				kart.pepins = R.PATATE_PEPINS
			var forme := SphereMesh.new()
			forme.radius = 0.7
			forme.height = 1.4
			patate_visible = MeshInstance3D.new()
			patate_visible.mesh = forme
			patate_visible.material_override = StandardMaterial3D.new()
			patate_visible.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			patate_visible.visible = false
			add_child(patate_visible)
		"chrono":
			if not fantome.is_empty():
				# Le fantôme : une silhouette blanche qui refait la meilleure course.
				var brume := StandardMaterial3D.new()
				brume.albedo_color = Color(1, 1, 1, 0.45)
				brume.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				brume.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				fantome_visible = Node3D.new()
				add_child(fantome_visible)
				for partie in [[1.0, Vector3(0, 0.6, 0), Vector3(1.0, 0.5, 1.8)], [0.75, Vector3(0, 1.5, 0.2), Vector3.ONE]]:
					var forme := SphereMesh.new()
					forme.radius = partie[0]
					forme.height = partie[0] * 2.0
					var m := MeshInstance3D.new()
					m.mesh = forme
					m.material_override = brume
					m.position = partie[1]
					m.scale = partie[2]
					fantome_visible.add_child(m)


# Ce qu'on écrit à côté du nom dans le classement, quand ce n'est pas un temps.
func _detail(kart: Node3D) -> String:
	match epreuve:
		"chasse":
			return "%d graine%s" % [kart.score, "s" if kart.score > 1 else ""]
		"elimination", "patate":
			return "éliminé" if kart.elimine else "gagnant"
		"duel":
			if kart == boss_kart:
				return "K.-O." if kart.ko else ("encore %d point%s de vie" % [kart.vie, "s" if kart.vie > 1 else ""])
	return ""


func _sortir(kart: Node3D) -> void:
	sortis.append(kart)
	kart.eliminer()


# Élimination : dès que tous les karts sauf un ont fini le tour, celui qui reste est éliminé.
func _eliminer_le_dernier(vivants: Array) -> void:
	if vivants.size() <= 1:
		return
	var passes := vivants.filter(func(k): return k.distance >= manche * piste.longueur)
	if passes.size() >= vivants.size() - 1:
		var dernier: Node3D = vivants[0]
		for k in vivants:
			if k.distance < dernier.distance:
				dernier = k
		_sortir(dernier)
		manche += 1


# Chasse aux graines : une graine ramassée repousse ailleurs.
func _ramasser_les_graines() -> void:
	for graine in piste.graines:
		for kart in karts:
			if kart.ou_suis_je().distance_to(graine["noeud"].position) < 2.0:
				kart.score += 1
				piste.semer(graine)
				break


# Patate chaude : le porteur la refile en touchant un autre kart. Quand elle éclate, il est éliminé.
func _faire_tourner_la_patate(vivants: Array) -> void:
	if vivants.size() <= 1:
		patate_visible.visible = false
		return
	if patate.is_empty():
		if temps >= prochaine_patate:
			_donner_la_patate(vivants.pick_random(), null)
			patate["eclate"] = temps + randf_range(R.PATATE_DUREE[0], R.PATATE_DUREE[1])
		return
	var porteur: Node3D = patate["porteur"]
	# Il faut garder la patate au moins une seconde, et on ne la rend pas tout de suite à celui qui l'a donnée.
	if temps > patate["recue"] + 1.0:
		for k in vivants:
			var rendue: bool = k == patate["donneur"] and temps < patate["recue"] + 3.0
			if k != porteur and not rendue and k.ou_suis_je().distance_to(porteur.ou_suis_je()) < 2.8:
				_donner_la_patate(k, porteur)
				break
	porteur = patate["porteur"]
	# L'ordinateur qui a la patate poursuit le kart le plus proche.
	var plus_pres := INF
	for k in vivants:
		k.bonus_vitesse = R.PATATE_VITESSE if k == porteur else 1.0
		k.proie = null
		if k != porteur and k.ou_suis_je().distance_to(porteur.ou_suis_je()) < plus_pres:
			plus_pres = k.ou_suis_je().distance_to(porteur.ou_suis_je())
			porteur.proie = k
	# La patate flotte au-dessus du porteur. Plus elle est près d'éclater, plus elle est rouge et plus elle bat vite.
	var reste: float = patate["eclate"] - temps
	var chaleur := clampf(1.0 - reste / R.PATATE_DUREE[1], 0.0, 1.0)
	patate_visible.visible = true
	patate_visible.position = porteur.ou_suis_je() + Vector3.UP * 3.2
	patate_visible.scale = Vector3(1.3, 1.0, 1.0) * (1.0 + 0.2 * sin(temps * (6.0 + 20.0 * chaleur)))
	patate_visible.material_override.albedo_color = Color("#b58a4c").lerp(Color("#ff1744"), chaleur)
	if reste <= 0.0:
		_sortir(porteur)
		patate = {}
		patate_visible.visible = false
		prochaine_patate = temps + 2.0


func _donner_la_patate(a_qui: Node3D, de_qui: Node3D) -> void:
	patate["porteur"] = a_qui
	patate["donneur"] = de_qui
	patate["recue"] = temps
	a_qui.annonce = "Tu as la patate !"
	a_qui.annonce_temps = 2.0


# Contre-la-montre : on note la course du joueur, et le fantôme refait la meilleure.
func _suivre_le_fantome() -> void:
	if vues.is_empty():
		return
	var kart: Node3D = vues[0]["kart"]
	if kart.arrivee < 0.0 and trace.size() <= int(temps * 10.0):
		var ici: Vector3 = kart.ou_suis_je()
		trace.append([snappedf(ici.x, 0.01), snappedf(ici.y, 0.01), snappedf(ici.z, 0.01), snappedf(kart.cap, 0.001)])
	if fantome_visible != null:
		var rang := temps * 10.0
		var a: Array = fantome[mini(int(rang), fantome.size() - 1)]
		var b: Array = fantome[mini(int(rang) + 1, fantome.size() - 1)]
		var entre := rang - floorf(rang)
		fantome_visible.position = Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), entre) + Vector3.DOWN * 0.9
		fantome_visible.rotation.y = lerp_angle(a[3], b[3], entre)


func _commander(kart: Node3D, commande: Vector2, boutons: Array) -> void:
	kart.commande = commande
	kart.bouton_derapage = boutons[0]
	kart.bouton_saut = boutons[1]
	kart.bouton_tir = boutons[2]
	kart.bouton_objet = boutons[3]
	kart.bouton_boost = boutons.size() > 4 and boutons[4]


# ── Les bonus ────────────────────────────────────────────────

# Une cagette touchée disparaît, donne un bonus, puis revient un peu plus tard.
func _ramasser_les_cagettes() -> void:
	for cagette in piste.cagettes:
		if not cagette.visible:
			cagette.visible = temps >= cagette.get_meta("retour", 0.0)
			continue
		for kart in karts:
			if kart.ou_suis_je().distance_to(cagette.position) < (2.8 if aerien else 1.9):
				cagette.visible = false
				cagette.set_meta("retour", temps + R.CAGETTE_RETOUR)
				kart.ramasser()
				break


# direction : où va le pépin (si on n'écrit rien : droit devant le kart).
# teinte : la couleur d'un projectile de boss, plus gros qu'un pépin.
func _lancer_un_pepin(kart: Node3D, direction := Vector3.ZERO, teinte = null) -> void:
	var avant: Vector3 = kart.devant() if direction == Vector3.ZERO else direction
	var forme := SphereMesh.new()
	forme.radius = 0.3
	forme.height = 0.6
	var brun := StandardMaterial3D.new()
	brun.albedo_color = Color("#4e342e")
	if kart.dores:
		# Un pépin doré : il brille, et il va plus vite.
		brun.albedo_color = Color("#ffc107")
		brun.metallic = 0.8
		brun.roughness = 0.2
		brun.emission_enabled = true
		brun.emission = Color("#ff8f00")
	if teinte != null:
		forme.radius = 0.55
		forme.height = 1.1
		brun.albedo_color = teinte
		brun.emission_enabled = true
		brun.emission = teinte
	var pepin := MeshInstance3D.new()
	pepin.mesh = forme
	pepin.material_override = brun
	pepin.basis = Basis.looking_at(avant) * Basis.from_scale(Vector3(0.7, 0.7, 1.7))
	pepin.position = kart.ou_suis_je() + avant * (4.5 if teinte != null else 2.2)
	add_child(pepin)
	var vitesse: float = maxf(kart.vitesse, 0.0) + R.PEPIN_VITESSE + (Coupes.PEPIN_DORE_VITESSE if kart.dores else 0.0)
	if direction != Vector3.ZERO:
		# Un tir de boss est plus lent qu'un pépin : on peut l'éviter.
		vitesse = maxf(R.PEPIN_VITESSE * 0.6, kart.vitesse * kart.devant().dot(avant) + R.PEPIN_VITESSE * 0.6)
	pepins.append({"noeud": pepin, "direction": avant, "vitesse": vitesse, "vie": 2.5, "tireur": kart, "dore": kart.dores})


# Les pépins filent tout droit en suivant le sol, jusqu'à toucher un kart ou une barrière.
func _avancer_les_pepins(dt: float) -> void:
	var espace := piste.get_world_3d().direct_space_state
	for p in pepins.duplicate():
		var pepin: MeshInstance3D = p["noeud"]
		var ici: Vector3 = pepin.position
		var la: Vector3 = ici + p["direction"] * p["vitesse"] * dt
		p["vie"] -= dt
		var fini: bool = p["vie"] <= 0.0
		var choc := espace.intersect_ray(PhysicsRayQueryParameters3D.create(ici, la, 1))
		var sol := espace.intersect_ray(PhysicsRayQueryParameters3D.create(la + Vector3.UP * 2.0, la + Vector3.DOWN * 6.0, 1))
		if aerien:
			choc = {}  # en l'air, le pépin file tout droit
			sol = {}
		for touche in [choc, sol]:
			if not touche.is_empty() and touche["collider"].get_meta("sol", "") == "mur":
				fini = true
		if not sol.is_empty():
			la.y = sol["position"].y + 0.7
		pepin.position = la
		for kart in karts:
			var ecart: Vector3 = kart.ou_suis_je() - la
			# Un kart qui saute assez haut laisse passer le pépin sous lui.
			if kart != p["tireur"] and Vector2(ecart.x, ecart.z).length() < (2.4 if aerien else kart.rayon_touche) and absf(ecart.y) < (2.0 if aerien else 0.9):
				kart.recevoir_pepin(p["dore"])
				p["tireur"].tirs += 1
				p["tireur"].remplir(R.BOOST_TIR)
				if epreuve == "chasse":
					kart.score = maxi(0, kart.score - R.CHASSE_PEPIN)
				if epreuve == "patate" and patate.get("porteur") == p["tireur"]:
					_donner_la_patate(kart, p["tireur"])  # un pépin refile aussi la patate
				fini = true
				break
		if fini:
			pepin.queue_free()
			pepins.erase(p)


# La flaque de jus est posée sur la route, juste derrière le kart, à la couleur du fruit.
func _verser_du_jus(kart: Node3D) -> void:
	var ou: Vector3 = kart.ou_suis_je() - kart.devant() * 2.8
	if aerien:
		_lacher_un_nuage_de_jus(kart)
		return
	var espace := piste.get_world_3d().direct_space_state
	var sol := espace.intersect_ray(PhysicsRayQueryParameters3D.create(ou + Vector3.UP, ou + Vector3.DOWN * 4.0, 1))
	if sol.is_empty():
		return
	var forme := CylinderMesh.new()
	forme.top_radius = 2.6
	forme.bottom_radius = 2.6
	forme.height = 0.06
	var jus := StandardMaterial3D.new()
	jus.albedo_color = Color(Color(kart.pilote["couleur"]), 0.85)
	jus.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jus.roughness = 0.1
	var flaque := MeshInstance3D.new()
	flaque.mesh = forme
	flaque.material_override = jus
	flaque.basis = Basis(Quaternion(Vector3.UP, sol["normal"]))
	flaque.position = sol["position"] + sol["normal"] * 0.06
	add_child(flaque)
	flaques.append({"noeud": flaque, "fin": temps + R.JUS_DUREE, "auteur": kart})


# Dans le mode Avions, le jus reste en l'air : c'est un nuage qui ralentit ceux qui le traversent.
func _lacher_un_nuage_de_jus(kart: Node3D) -> void:
	var forme := SphereMesh.new()
	forme.radius = 3.0
	forme.height = 6.0
	var jus := StandardMaterial3D.new()
	jus.albedo_color = Color(Color(kart.pilote["couleur"]), 0.6)
	jus.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var nuage := MeshInstance3D.new()
	nuage.mesh = forme
	nuage.material_override = jus
	nuage.position = kart.ou_suis_je() - kart.devant() * 6.0
	add_child(nuage)
	flaques.append({"noeud": nuage, "fin": temps + R.JUS_DUREE, "auteur": kart})


func _surveiller_les_flaques() -> void:
	for f in flaques.duplicate():
		if temps > f["fin"]:
			f["noeud"].queue_free()
			flaques.erase(f)
			continue
		for kart in karts:
			if kart == f["auteur"] or not kart.au_sol:
				continue
			var loin: float = kart.ou_suis_je().distance_to(f["noeud"].position)
			if f.get("chataigne", false):
				# Une bogue de châtaigne : le premier qui roule dessus part en tête-à-queue, et elle disparaît.
				if loin < (2.8 if aerien else 2.1):
					kart.recevoir_pepin()
					f["fin"] = 0.0
					break
			elif loin < 3.0:
				kart.rouler_dans_le_jus()


# La bogue de châtaigne est posée sur la route, juste derrière le kart.
func _poser_une_chataigne(kart: Node3D) -> void:
	var ou: Vector3 = kart.ou_suis_je() - kart.devant() * (6.0 if aerien else 2.8)
	if not aerien:
		var sol := piste.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ou + Vector3.UP, ou + Vector3.DOWN * 4.0, 1))
		if sol.is_empty():
			return
		ou = sol["position"]
	var vert := StandardMaterial3D.new()
	vert.albedo_color = Color("#9bbf3b")
	var bogue := Node3D.new()
	var coeur := SphereMesh.new()
	coeur.radius = 0.5
	coeur.height = 1.0
	var boule := MeshInstance3D.new()
	boule.mesh = coeur
	boule.material_override = vert
	bogue.add_child(boule)
	var piquant := CylinderMesh.new()
	piquant.top_radius = 0.0
	piquant.bottom_radius = 0.09
	piquant.height = 0.5
	piquant.radial_segments = 5
	var clair := StandardMaterial3D.new()
	clair.albedo_color = Color("#d8e68a")
	for i in 22:
		# Des piquants dans tous les sens.
		var direction := Vector3(cos(i * 2.4) * sqrt(1.0 - pow(1.0 - (i + 0.5) / 11.0, 2.0)), 1.0 - (i + 0.5) / 11.0, sin(i * 2.4) * sqrt(1.0 - pow(1.0 - (i + 0.5) / 11.0, 2.0)))
		var pointe := MeshInstance3D.new()
		pointe.mesh = piquant
		pointe.material_override = clair
		pointe.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
		pointe.position = direction * 0.66
		bogue.add_child(pointe)
	bogue.scale = Vector3.ONE * (2.4 if aerien else 1.3)
	bogue.position = ou + Vector3.UP * (0.0 if aerien else 0.7)
	add_child(bogue)
	flaques.append({"noeud": bogue, "fin": temps + R.CHATAIGNE_DUREE, "auteur": kart, "chataigne": true})


# Le citron pressé : une giclée dans les yeux de tous les autres. Ils ralentissent, et les joueurs
# touchés voient leur écran tout jaune pendant quelques secondes.
func _piquer(lanceur: Node3D) -> void:
	for kart in karts:
		if kart != lanceur and not kart.elimine:
			kart.piquer()
			if kart.humain and kart.pique > 0.0:
				kart.annonce = "Ça pique !"
				kart.annonce_temps = 1.5
	if not vues.is_empty():
		Sons.jouer(self, "citron")


# Un voile jaune par-dessus l'écran du joueur, quand il a du citron dans les yeux.
func _voile(parent: Control) -> ColorRect:
	var blanc := ColorRect.new()
	blanc.set_anchors_preset(Control.PRESET_FULL_RECT)
	blanc.color = Color(1.0, 0.92, 0.2, 0.0)
	blanc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(blanc)
	return blanc


# ── La mini-carte ────────────────────────────────────────────

# Le plan du circuit vu de dessus, sous le compteur de tours, avec un point par kart.
func _mini_carte(parent: Control, petit: bool) -> Dictionary:
	var taille := Vector2(124, 88) if petit else Vector2(176, 124)
	var fond := Panel.new()
	fond.position = Vector2(14, 58 if petit else 64)
	fond.size = taille
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1d2433", 0.55)
	style.set_corner_radius_all(14)
	fond.add_theme_stylebox_override("panel", style)
	parent.add_child(fond)
	var trace := PackedVector2Array()
	var zone := Rect2()
	for i in 140:
		var p: Vector3 = piste.courbe.sample_baked(piste.longueur * i / 140.0)
		trace.append(Vector2(p.x, p.z))
		zone = Rect2(trace[0], Vector2.ZERO) if i == 0 else zone.expand(trace[i])
	var echelle := minf((taille.x - 26.0) / maxf(zone.size.x, 1.0), (taille.y - 26.0) / maxf(zone.size.y, 1.0))
	for i in trace.size():
		trace[i] = (trace[i] - zone.get_center()) * echelle + taille / 2.0
	for couche in [[6.0, Color("#1d2433")], [3.0, Color.WHITE]]:
		var ligne := Line2D.new()
		ligne.points = trace
		ligne.closed = true
		ligne.width = couche[0]
		ligne.default_color = couche[1]
		ligne.joint_mode = Line2D.LINE_JOINT_ROUND
		fond.add_child(ligne)
	var depart := ColorRect.new()
	depart.color = Color(R.COULEUR_BOOST[0])
	depart.size = Vector2(5, 5)
	depart.position = trace[0] - Vector2(2.5, 2.5)
	fond.add_child(depart)
	# Un point par kart, à la couleur du fruit. Les joueurs sont plus gros, avec un tour blanc.
	var points: Array = []
	for kart in karts:
		var cote := 13.0 if kart.humain else (12.0 if kart == boss_kart else 8.0)
		var point := Panel.new()
		point.size = Vector2(cote, cote)
		point.mouse_filter = Control.MOUSE_FILTER_IGNORE
		point.z_index = 2 if kart.humain else 1
		var rond := StyleBoxFlat.new()
		rond.bg_color = Color(kart.pilote["couleur"])
		rond.set_corner_radius_all(int(cote))
		rond.set_border_width_all(2 if kart.humain else 1)
		rond.border_color = Color.WHITE if kart.humain else Color("#1d2433")
		point.add_theme_stylebox_override("panel", rond)
		fond.add_child(point)
		points.append(point)
	return {"points": points, "centre": zone.get_center(), "echelle": echelle, "taille": taille}


func _montrer_la_mini_carte(carte: Dictionary) -> void:
	for i in karts.size():
		var ou: Vector3 = karts[i].ou_suis_je()
		var point: Panel = carte["points"][i]
		point.visible = not karts[i].elimine
		point.position = (Vector2(ou.x, ou.z) - carte["centre"]) * carte["echelle"] + carte["taille"] / 2.0 - point.size / 2.0


# ── Les bruitages ────────────────────────────────────────────

# Le moteur et le dérapage tournent en boucle. Les autres bruits partent quand quelque chose change.
func _faire_du_bruit(vue: Dictionary) -> void:
	var kart: Node3D = vue["kart"]
	var fort := 0.5 if vues.size() > 1 else 0.7
	var roule: bool = temps >= 0.0 and fin < 0.0 and not kart.elimine
	Sons.regler(vue["moteur"], (0.16 + 0.2 * clampf(absf(kart.vitesse) / kart.vmax, 0.0, 1.3)) * fort if roule else 0.0,
		0.6 + 1.1 * clampf(absf(kart.vitesse) / kart.vmax, 0.0, 1.8))
	Sons.regler(vue["glisse"], 0.3 * fort if roule and kart.au_sol and not aerien and (kart.derapage != 0.0 or kart.toupie > 0.0) else 0.0)
	var etat := {"turbo": kart.turbo > 0.0, "pepins": kart.pepins, "cagettes": kart.cagettes, "toupie": kart.toupie > 0.0,
		"bouclier": kart.bouclier > 0.0, "saut": kart.repos_saut, "tour": kart.tour(), "arrivee": kart.arrivee >= 0.0,
		"objet": kart.objet, "piment": kart.piment > 0.0}
	var avant: Dictionary = vue["avant"]
	vue["avant"] = etat
	if avant.is_empty() or temps < 0.0:
		return
	if etat["piment"] and not avant["piment"]:
		Sons.jouer(self, "piment")
	elif etat["turbo"] and not avant["turbo"]:
		Sons.jouer(self, "turbo", 0.8)
	if etat["pepins"] < avant["pepins"]:
		Sons.jouer(self, "tir")
	if etat["cagettes"] > avant["cagettes"]:
		Sons.jouer(self, "cagette")
	if etat["toupie"] and not avant["toupie"]:
		Sons.jouer(self, "touche")
	if etat["bouclier"] and not avant["bouclier"]:
		Sons.jouer(self, "bouclier")
	if etat["saut"] > avant["saut"]:
		Sons.jouer(self, "saut", 0.7)
	if etat["objet"] == "" and avant["objet"] in ["jus", "chataigne"]:
		Sons.jouer(self, avant["objet"])
	if etat["arrivee"] and not avant["arrivee"]:
		Sons.jouer(self, "arrivee")
	elif etat["tour"] > avant["tour"] and etat["tour"] <= piste.tours and epreuve not in ["chasse", "patate"]:
		Sons.jouer(self, "tour")


func classement() -> Array:
	if epreuve == "chasse":
		var chasseurs := karts.duplicate()
		chasseurs.sort_custom(func(a, b): return a.score > b.score)
		return chasseurs
	var ordre := karts.filter(func(k): return not k.elimine)
	ordre.sort_custom(func(a, b):
		if a.arrivee >= 0.0 and b.arrivee >= 0.0:
			return a.arrivee < b.arrivee
		if a.arrivee >= 0.0 or b.arrivee >= 0.0:
			return a.arrivee >= 0.0
		return a.distance > b.distance)
	# Les éliminés viennent ensuite : le dernier sorti est le mieux classé.
	for i in sortis.size():
		ordre.append(sortis[sortis.size() - 1 - i])
	return ordre


func _process(dt: float) -> void:
	var ordre := classement()
	# Le compte à rebours : un bip par chiffre, et un plus aigu au départ.
	var chiffre := int(ceil(-temps)) if temps < 0.0 else 0
	if not vues.is_empty() and chiffre != dernier_bip and chiffre <= 3:
		dernier_bip = chiffre
		Sons.jouer(self, "partez" if chiffre == 0 else "bip")
	for vue in vues:
		var kart = vue["kart"]
		_faire_du_bruit(vue)
		_montrer_la_mini_carte(vue["carte"])
		if tactile:
			_montrer_les_boutons_tactiles(kart)
		vue["eclat"].color.a = lerpf(vue["eclat"].color.a, 0.42 if kart.pique > 0.0 else 0.0, minf(1.0, dt * 6.0))
		# À contresens depuis plus d'une seconde ? On le dit au joueur.
		var route: Vector3 = -piste.repere(kart.position_piste).basis.z
		var a_l_envers: bool = not kart.auto and kart.arrivee < 0.0 and kart.vitesse > 3.0 and kart.devant().dot(route) < -0.4 and epreuve not in ["chasse", "patate"]
		vue["sens"] = vue["sens"] + dt if a_l_envers else 0.0
		var place := ordre.find(kart) + 1
		vue["tour"].text = "Tour %d / %d" % [clampi(kart.tour(), 1, piste.tours), piste.tours]
		if aerien:
			# Le prochain anneau de ce joueur est entouré de jaune (lui seul le voit).
			var n: int = piste.anneaux.size()
			vue["tour"].text += "     Anneau %d / %d" % [kart.prochain % n + 1, n]
			var anneau: Dictionary = piste.anneaux[kart.prochain % n]
			vue["cible"].global_transform = Transform3D(Basis(anneau["droite"], anneau["axe"], anneau["droite"].cross(anneau["axe"])) * (1.0 + 0.06 * sin(temps * 8.0)), anneau["centre"])
		# En haut à gauche : ce qui compte dans cette épreuve.
		match epreuve:
			"elimination":
				vue["tour"].text = "Tour %d     Encore %d pilotes" % [manche, karts.size() - sortis.size()]
			"chasse":
				vue["tour"].text = "Graines : %d     Temps : %s" % [kart.score, _minutes(maxf(0.0, R.CHASSE_DUREE - temps))]
			"patate":
				vue["tour"].text = "Encore %d pilotes" % (karts.size() - sortis.size())
			"chrono":
				vue["tour"].text += "     %s" % _minutes(maxf(0.0, temps if kart.arrivee < 0.0 else kart.arrivee))
				if record > 0.0:
					vue["tour"].text += "     Record : %s" % _minutes(record)
		vue["place"].text = "1er" if place == 1 else "%de" % place
		vue["place"].add_theme_color_override("font_color", Color(R.COULEUR_BOOST[0]) if place == 1 else Color.WHITE)
		var message := ""
		if temps < -3.0:
			message = ""
		elif temps < 0.0:
			message = str(int(ceil(-temps)))
		elif temps < 1.0:
			message = "Partez !"
		elif kart.elimine:
			message = "Éliminé !"
		elif epreuve == "duel" and fin >= 0.0:
			message = "Gagné !" if ordre[0] == kart else "Perdu !"
		elif kart.arrivee >= 0.0:
			message = "Gagné !" if epreuve in ["elimination", "patate"] else "Arrivée !"
		elif epreuve == "chasse" and temps >= R.CHASSE_DUREE:
			message = "Fini !"
		elif vue["sens"] > 1.0 and int(temps * 3.0) % 2 == 0:
			message = "Demi-tour !"
		vue["message"].text = message
		vue["bonus"].text = "Pépins : %d     Objet : %s" % [kart.pepins, NOMS_OBJETS.get(kart.objet, kart.objet)]
		vue["annonce"].text = kart.annonce if kart.annonce_temps > 0.0 else ""
		_montrer_la_jauge(vue["jauge"], kart, "M" if vues.size() > 1 and vue == vues[0] else "V")
	_cameras(minf(1.0, dt * 5.0))


func _minutes(secondes: float) -> String:
	return "%d:%04.1f" % [int(secondes) / 60, fmod(secondes, 60.0)]


# Chaque caméra suit son kart en douceur. Si le joueur est éliminé, elle suit le premier.
func _cameras(douceur: float) -> void:
	for vue in vues:
		var kart = vue["kart"]
		if kart.elimine:
			kart = classement()[0]
		vue["cap"] = lerp_angle(vue["cap"], kart.cap, douceur)
		var direction := Vector3(-sin(vue["cap"]), 0, -cos(vue["cap"]))
		var ici: Vector3 = kart.ou_suis_je()
		var camera: Camera3D = vue["camera"]
		# Pendant un turbo, la caméra voit plus large : on a l'impression d'aller plus vite.
		camera.fov = lerpf(camera.fov, 76.0 if kart.turbo > 0.0 else 65.0, minf(1.0, douceur * 0.8))
		camera.global_position = ici - direction * 7.5 + Vector3.UP * 3.4
		camera.look_at(ici + direction * 4.0 + Vector3.UP * 0.8)
