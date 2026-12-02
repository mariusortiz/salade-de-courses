# Un boss du mode Histoire : c'est un kart conduit par l'ordinateur, plus gros que les autres,
# avec une barre de vie. Chaque pépin reçu lui enlève un point de vie. Ses attaques sont
# lancées par duel.gd. Son apparence est fabriquée ici, une fonction par boss.
extends "res://jeu/kart.gd"

signal blesse(boss: Node3D)

var vie := 3
var vie_max := 3
var ko := false
var invincible := 0.0   # juste après un pépin reçu, il ne peut pas en recevoir un autre


func _apparence(_vehicule: Dictionary) -> Node3D:
	vie_max = int(pilote.get("vie", 3))
	vie = vie_max
	rayon_touche = 2.6
	var racine := Node3D.new()
	var couleurs: Array = pilote["couleurs"]
	creer(racine, pilote.get("allure", ""), Color(couleurs[0]), Color(couleurs[1]))
	racine.scale = Vector3.ONE * (1.55 if pilote.get("allure", "") == "mixeur" else 1.35)
	return racine


func _fabriquer(vehicule: Dictionary) -> void:
	super(vehicule)
	bulle.scale = Vector3.ONE * 1.7
	bulle.position.y = 1.9


func _physics_process(dt: float) -> void:
	invincible = maxf(0.0, invincible - dt)
	if ko:
		toupie = 1.0  # K.-O. : il tourne sur lui-même et ne repart plus
	super(dt)


# Un pépin le touche : il perd un point de vie, sauf s'il a son bouclier.
func recevoir_pepin(dore := false) -> void:
	if ko or invincible > 0.0:
		return
	if bouclier > 0.0:
		bouclier = 0.0  # le bouclier éclate
		if not dore:
			return
	vie -= 1
	invincible = 1.0
	toupie = R.TETE_A_QUEUE
	derapage = 0.0
	if vie <= 0:
		ko = true
	blesse.emit(self)


# Les obstacles le font tourner, mais ne lui enlèvent pas de vie.
func heurter() -> void:
	if protege <= 0.0 and not ko:
		protege = R.TETE_A_QUEUE + 2.0
		toupie = R.TETE_A_QUEUE * 0.6


# Un boss ne ramasse pas les cagettes et ne se sert pas des bonus des karts.
func ramasser() -> void:
	pass


func _bonus_de_l_ordi(_dt: float) -> void:
	pass


# ── L'apparence des boss ─────────────────────────────────────

static func creer(racine: Node3D, allure: String, couleur: Color, char_: Color) -> void:
	_char(racine, char_)
	var corps := Node3D.new()
	corps.position = Vector3(0, 0.95, 0.1)
	racine.add_child(corps)
	match allure:
		"ver":
			_ver(corps, couleur)
		"guepe":
			_guepe(corps, couleur)
		"navet":
			_navet(corps, couleur)
		"yeti":
			_yeti(corps, couleur)
		"chauve-souris":
			_chauve_souris(corps, couleur)
		"piment":
			_piment(corps, couleur)
		"poulpe":
			_poulpe(corps, couleur)
		"glacon":
			_glacon(corps, couleur)
		"mixeur":
			_mixeur(corps, couleur)
		_:
			Fruit._ajouter(corps, Fruit._boule(0.9), Fruit._matiere(couleur), Vector3(0, 0.9, 0))
			_yeux(corps, Vector3(0, 1.1, -0.8), 0.3, 0.22)


# Le char du boss : un gros plateau sur quatre grosses roues, avec un pare-chocs à pointes.
static func _char(racine: Node3D, couleur: Color) -> void:
	var peinture := Fruit._carrosserie(couleur)
	var sombre := Fruit._matiere(Color("#22252e"))
	var metal := Fruit._metal()
	Fruit._ajouter(racine, Fruit._boite(Vector3(1.9, 0.35, 3.1)), peinture, Vector3(0, 0.72, 0))
	Fruit._ajouter(racine, Fruit._boite(Vector3(1.5, 0.2, 2.6)), sombre, Vector3(0, 0.5, 0))
	Fruit._ajouter(racine, Fruit._boite(Vector3(2.5, 0.3, 0.3)), metal, Vector3(0, 0.6, -1.7))  # le pare-chocs
	for i in 5:
		var pointe := CylinderMesh.new()
		pointe.top_radius = 0.0
		pointe.bottom_radius = 0.14
		pointe.height = 0.45
		Fruit._ajouter(racine, pointe, metal, Vector3((i - 2) * 0.5, 0.6, -2.0)).rotation_degrees.x = -90
	for x: float in [-0.55, 0.55]:
		Fruit._membre(racine, Vector3(x, 0.8, 1.4), Vector3(x * 1.3, 1.5, 1.9), 0.12, sombre)  # les pots
	var gomme := Fruit._pneu()
	var jante := Fruit._matiere(couleur.lightened(0.3))
	var tournantes: Array = []
	var directrices: Array = []
	for devant in [true, false]:
		for x: float in [-1.2, 1.2]:
			var pivot := Node3D.new()
			pivot.position = Vector3(x, 0.55, -1.0 if devant else 1.0)
			racine.add_child(pivot)
			var roue := Node3D.new()
			pivot.add_child(roue)
			Fruit._ajouter(roue, Fruit._roue(0.55, 0.5), gomme, Vector3.ZERO).rotation_degrees.z = 90
			Fruit._ajouter(roue, Fruit._roue(0.3, 0.52), jante, Vector3.ZERO).rotation_degrees.z = 90
			Fruit._ajouter(roue, Fruit._boite(Vector3(0.54, 0.8, 0.1)), metal, Vector3.ZERO)
			tournantes.append(roue)
			if devant:
				directrices.append(pivot)
	racine.set_meta("roues", tournantes)
	racine.set_meta("directrices", directrices)


# Deux yeux pas contents : du blanc, une pupille, et un gros sourcil froncé.
static func _yeux(parent: Node3D, centre: Vector3, ecart: float, taille: float, pupille := Color("#1d1d1d")) -> void:
	var blanc := Fruit._matiere(Color.WHITE)
	var noir := Fruit._matiere(pupille)
	var sourcil := Fruit._matiere(Color("#1d1d1d"))
	for cote: float in [-1.0, 1.0]:
		var oeil := centre + Vector3(cote * ecart, 0, 0)
		Fruit._ajouter(parent, Fruit._boule(taille), blanc, oeil).scale = Vector3(1, 1.15, 0.6)
		Fruit._ajouter(parent, Fruit._boule(taille * 0.5), noir, oeil + Vector3(-cote * taille * 0.15, -taille * 0.1, -taille * 0.45))
		Fruit._membre(parent, oeil + Vector3(cote * taille * 1.1, taille * 1.5, -taille * 0.5), oeil + Vector3(-cote * taille * 0.9, taille * 0.75, -taille * 0.6), taille * 0.22, sourcil)


# Une bouche avec des dents pointues.
static func _dents(parent: Node3D, centre: Vector3, largeur: float, nombre: int) -> void:
	Fruit._ajouter(parent, Fruit._boite(Vector3(largeur, 0.16, 0.08)), Fruit._matiere(Color("#3b0d0d")), centre)
	var dent := CylinderMesh.new()
	dent.top_radius = 0.07
	dent.bottom_radius = 0.0
	dent.height = 0.16
	dent.radial_segments = 6
	for i in nombre:
		Fruit._ajouter(parent, dent, Fruit._matiere(Color.WHITE), centre + Vector3((i - (nombre - 1) / 2.0) * largeur / nombre, 0.02, -0.04))


static func _cone(haut: float, bas: float, hauteur: float) -> CylinderMesh:
	var cone := CylinderMesh.new()
	cone.top_radius = haut
	cone.bottom_radius = bas
	cone.height = hauteur
	cone.radial_segments = 16
	return cone


static func _verre(couleur: Color) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matiere.roughness = 0.08
	matiere.metallic = 0.2
	return matiere


# Gros Ver : un ver de pomme tout en anneaux, dressé sur son char, avec un trognon sur la tête.
static func _ver(c: Node3D, couleur: Color) -> void:
	var peau := Fruit._matiere(couleur)
	var ventre := Fruit._matiere(couleur.lightened(0.25))
	var points := [Vector3(0, 0.3, 1.1), Vector3(0, 0.45, 0.45), Vector3(0, 0.9, -0.05), Vector3(0, 1.55, -0.2), Vector3(0, 2.15, -0.45)]
	for i in points.size():
		Fruit._ajouter(c, Fruit._boule(0.62 - i * 0.03), peau if i % 2 == 0 else ventre, points[i])
	var tete: Vector3 = points[-1] + Vector3(0, 0.35, -0.25)
	Fruit._ajouter(c, Fruit._boule(0.68), peau, tete)
	_yeux(c, tete + Vector3(0, 0.15, -0.58), 0.27, 0.2)
	_dents(c, tete + Vector3(0, -0.28, -0.62), 0.6, 4)
	# Le trognon de pomme en chapeau.
	Fruit._ajouter(c, _cone(0.34, 0.2, 0.3), Fruit._matiere(Color("#e53935")), tete + Vector3(0, 0.78, 0))
	Fruit._ajouter(c, _cone(0.14, 0.14, 0.3), Fruit._matiere(Color("#fff3e0")), tete + Vector3(0, 0.52, 0))
	Fruit._ajouter(c, Fruit._boite(Vector3(0.06, 0.25, 0.06)), Fruit._matiere(Color("#6d4c2f")), tete + Vector3(0, 1.02, 0))


# Sergent Guêpe : rayée jaune et noir, avec des ailes, des antennes et un dard à l'arrière.
static func _guepe(c: Node3D, couleur: Color) -> void:
	var jaune := Fruit._matiere(couleur)
	var noir := Fruit._matiere(Color("#1d1d1d"))
	for i in 5:
		var anneau := Fruit._ajouter(c, Fruit._boule(0.75 - absf(i - 1.5) * 0.1), jaune if i % 2 == 0 else noir, Vector3(0, 1.0 + i * 0.08, 1.2 - i * 0.48))
		anneau.scale = Vector3(1, 1, 0.55)
	Fruit._ajouter(c, _cone(0.0, 0.22, 0.9), noir, Vector3(0, 0.95, 1.9)).rotation_degrees.x = -100  # le dard
	var tete := Vector3(0, 1.55, -1.15)
	Fruit._ajouter(c, Fruit._boule(0.6), jaune, tete)
	_yeux(c, tete + Vector3(0, 0.1, -0.5), 0.27, 0.22, Color("#b71c1c"))
	_dents(c, tete + Vector3(0, -0.3, -0.52), 0.5, 3)
	var aile := _verre(Color(0.85, 0.95, 1.0, 0.4))
	for cote: float in [-1.0, 1.0]:
		var a := Fruit._ajouter(c, Fruit._boule(1.0), aile, Vector3(cote * 0.95, 2.0, 0.25))
		a.scale = Vector3(0.8, 0.05, 0.4)
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.rotation_degrees = Vector3(0, cote * 25, cote * 28)
		Fruit._membre(c, tete + Vector3(cote * 0.2, 0.5, -0.1), tete + Vector3(cote * 0.45, 1.05, -0.4), 0.04, noir)
		Fruit._ajouter(c, Fruit._boule(0.1), noir, tete + Vector3(cote * 0.45, 1.05, -0.4))
	# Le képi du sergent.
	Fruit._ajouter(c, _cone(0.4, 0.44, 0.3), Fruit._matiere(Color("#33691e")), tete + Vector3(0, 0.58, 0.05))
	Fruit._ajouter(c, Fruit._boite(Vector3(0.6, 0.05, 0.35)), Fruit._matiere(Color("#1b5e20")), tete + Vector3(0, 0.46, -0.4))


# Astro-Navet : un navet dans son casque de cosmonaute, avec une antenne et un réacteur.
static func _navet(c: Node3D, couleur: Color) -> void:
	var blanc := Fruit._matiere(Color("#f5f0e6"))
	var violet := Fruit._matiere(couleur)
	Fruit._ajouter(c, _cone(0.8, 0.12, 1.3), blanc, Vector3(0, 0.75, 0))
	Fruit._ajouter(c, Fruit._boule(0.82), violet, Vector3(0, 1.45, 0)).scale = Vector3(1, 0.7, 1)
	for i in 4:
		var feuille := Fruit._ajouter(c, Fruit._boule(0.3), Fruit._matiere(Color("#43a047")), Vector3(cos(i * 1.57) * 0.25, 2.15, sin(i * 1.57) * 0.25))
		feuille.scale = Vector3(0.5, 1.6, 0.3)
		feuille.rotation = Vector3(sin(i * 1.57) * 0.4, 0, -cos(i * 1.57) * 0.4)
	_yeux(c, Vector3(0, 1.35, -0.72), 0.28, 0.2, Color("#00695c"))
	_dents(c, Vector3(0, 0.98, -0.6), 0.5, 3)
	# Le casque : une bulle de verre, un col en métal, une antenne qui clignote.
	var casque := Fruit._ajouter(c, Fruit._boule(1.25), _verre(Color(0.7, 0.95, 1.0, 0.28)), Vector3(0, 1.5, 0))
	casque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Fruit._ajouter(c, _cone(1.0, 1.1, 0.25), Fruit._metal(), Vector3(0, 0.55, 0))
	Fruit._membre(c, Vector3(0.7, 2.4, 0.3), Vector3(0.95, 3.2, 0.3), 0.04, Fruit._metal())
	var lampe := StandardMaterial3D.new()
	lampe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lampe.albedo_color = Color("#ff5252")
	Fruit._ajouter(c, Fruit._boule(0.14), lampe, Vector3(0.95, 3.25, 0.3))
	for cote: float in [-1.0, 1.0]:
		Fruit._ajouter(c, _cone(0.22, 0.34, 0.9), Fruit._metal(), Vector3(cote * 0.75, 0.6, 1.25)).rotation_degrees.x = 90


# Yéti Givré : une grosse boule de poils blancs, un visage bleu, deux cornes et les bras levés.
static func _yeti(c: Node3D, couleur: Color) -> void:
	var poil := Fruit._matiere(couleur)
	var bleu := Fruit._matiere(Color("#4fc3f7"))
	Fruit._ajouter(c, Fruit._boule(1.05), poil, Vector3(0, 1.0, 0.1)).scale = Vector3(1, 1.1, 0.95)
	for i in 9:
		var touffe := Fruit._ajouter(c, _cone(0.0, 0.28, 0.6), poil, Vector3(cos(i * 0.7) * 0.95, 0.5 + (i % 3) * 0.55, 0.1 + sin(i * 0.7) * 0.9))
		touffe.rotation = Vector3(sin(i * 0.7) * 1.2, 0, -cos(i * 0.7) * 1.2)
	var tete := Vector3(0, 2.25, -0.15)
	Fruit._ajouter(c, Fruit._boule(0.72), poil, tete)
	Fruit._ajouter(c, Fruit._boule(0.5), bleu, tete + Vector3(0, -0.05, -0.36)).scale = Vector3(1, 0.95, 0.6)
	_yeux(c, tete + Vector3(0, 0.08, -0.66), 0.2, 0.15)
	_dents(c, tete + Vector3(0, -0.3, -0.64), 0.5, 4)
	for cote: float in [-1.0, 1.0]:
		Fruit._ajouter(c, _cone(0.0, 0.14, 0.55), Fruit._matiere(Color("#ffe0b2")), tete + Vector3(cote * 0.5, 0.65, 0)).rotation_degrees.z = -cote * 30
		var epaule := Vector3(cote * 0.95, 1.5, 0)
		var main := Vector3(cote * 1.7, 2.7, -0.3)
		Fruit._membre(c, epaule, main, 0.26, poil)
		Fruit._ajouter(c, Fruit._boule(0.36), bleu, main)
		Fruit._ajouter(c, Fruit._boule(0.42), Fruit._matiere(Color.WHITE), main + Vector3(0, 0.6, 0))  # une boule de neige dans chaque main


# Comtesse Chauve-Souris : de grandes oreilles, deux crocs et des ailes déployées.
static func _chauve_souris(c: Node3D, couleur: Color) -> void:
	var peau := Fruit._matiere(couleur)
	var sombre := Fruit._matiere(couleur.darkened(0.45))
	Fruit._ajouter(c, Fruit._boule(0.85), peau, Vector3(0, 1.0, 0.1)).scale = Vector3(1, 1.15, 0.9)
	Fruit._ajouter(c, Fruit._boule(0.5), Fruit._matiere(couleur.lightened(0.3)), Vector3(0, 0.9, -0.5)).scale = Vector3(1, 1.2, 0.5)
	var tete := Vector3(0, 2.1, -0.2)
	Fruit._ajouter(c, Fruit._boule(0.62), peau, tete)
	_yeux(c, tete + Vector3(0, 0.08, -0.52), 0.24, 0.2, Color("#ffeb3b"))
	_dents(c, tete + Vector3(0, -0.28, -0.54), 0.42, 2)
	for cote: float in [-1.0, 1.0]:
		var oreille := Fruit._ajouter(c, _cone(0.0, 0.3, 0.9), peau, tete + Vector3(cote * 0.42, 0.78, 0))
		oreille.rotation_degrees.z = -cote * 18
		oreille.scale = Vector3(1, 1, 0.5)
		# L'aile : trois os, et la toile entre eux.
		var epaule := Vector3(cote * 0.7, 1.5, 0.1)
		for i in 3:
			var bout := epaule + Vector3(cote * (1.9 - i * 0.25), 0.9 - i * 0.85, 0.35)
			Fruit._membre(c, epaule, bout, 0.06, sombre)
		var toile := Fruit._ajouter(c, Fruit._boite(Vector3(1.7, 1.5, 0.04)), sombre, epaule + Vector3(cote * 0.9, 0.0, 0.33))
		toile.rotation_degrees.z = -cote * 20
	# Le col de la comtesse.
	Fruit._ajouter(c, _cone(0.95, 0.55, 0.5), Fruit._matiere(Color("#b71c1c")), Vector3(0, 1.7, 0.15))


# Chef Piment : un grand piment rouge avec une toque de cuisinier et une moustache.
static func _piment(c: Node3D, couleur: Color) -> void:
	var peau := Fruit._matiere(couleur)
	peau.roughness = 0.25
	var points: Array = []
	for i in 6:
		var t := i / 5.0
		points.append(Vector3(0, 0.25 + 2.2 * t, 0.55 - 0.75 * t * t))
	for i in 5:
		Fruit._membre(c, points[i], points[i + 1], 0.3 + 0.32 * sin((i + 1) / 5.0 * PI * 0.8), peau)
	var tete: Vector3 = points[4] + Vector3(0, 0.15, -0.1)
	_yeux(c, tete + Vector3(0, 0.05, -0.55), 0.22, 0.17)
	var noir := Fruit._matiere(Color("#1d1d1d"))
	for cote: float in [-1.0, 1.0]:
		Fruit._membre(c, tete + Vector3(0, -0.28, -0.6), tete + Vector3(cote * 0.5, -0.2, -0.5), 0.07, noir)  # la moustache
		Fruit._membre(c, tete + Vector3(cote * 0.5, -0.2, -0.5), tete + Vector3(cote * 0.62, -0.02, -0.45), 0.05, noir)
		var epaule := Vector3(cote * 0.5, 1.5, 0.1)
		Fruit._membre(c, epaule, epaule + Vector3(cote * 0.75, 0.25, -0.5), 0.1, peau)
	Fruit._ajouter(c, _cone(0.26, 0.4, 0.3), Fruit._matiere(Color("#2e7d32")), points[5] + Vector3(0, 0.2, 0))
	# La toque.
	var blanc := Fruit._matiere(Color("#fafafa"))
	Fruit._ajouter(c, _cone(0.36, 0.36, 0.55), blanc, points[5] + Vector3(0, 0.6, 0))
	for i in 5:
		Fruit._ajouter(c, Fruit._boule(0.3), blanc, points[5] + Vector3(cos(i * 1.26) * 0.25, 0.98, sin(i * 1.26) * 0.25))
	# La louche, dans la main droite.
	Fruit._membre(c, Vector3(1.25, 1.75, -0.4), Vector3(1.55, 2.7, -0.55), 0.05, Fruit._metal())
	Fruit._ajouter(c, Fruit._boule(0.25), Fruit._metal(), Vector3(1.58, 2.85, -0.56)).scale = Vector3(1, 0.6, 1)


# Poulpe Encre : une grosse tête ronde, de grands yeux, et des tentacules qui débordent du char.
static func _poulpe(c: Node3D, couleur: Color) -> void:
	var peau := Fruit._matiere(couleur)
	peau.roughness = 0.3
	var ventouse := Fruit._matiere(couleur.lightened(0.45))
	Fruit._ajouter(c, Fruit._boule(1.05), peau, Vector3(0, 1.6, 0.25)).scale = Vector3(1, 1.2, 1.1)
	Fruit._ajouter(c, Fruit._boule(0.8), peau, Vector3(0, 0.75, 0))
	_yeux(c, Vector3(0, 1.45, -0.72), 0.36, 0.27, Color("#0d47a1"))
	Fruit._ajouter(c, _cone(0.12, 0.2, 0.3), Fruit._matiere(couleur.darkened(0.3)), Vector3(0, 0.95, -0.85)).rotation_degrees.x = 90  # le bec qui crache l'encre
	for i in 8:
		var angle := i * TAU / 8.0 + 0.4
		var depart := Vector3(cos(angle) * 0.6, 0.45, sin(angle) * 0.6)
		var milieu := Vector3(cos(angle) * 1.35, 0.75 + 0.2 * (i % 2), sin(angle) * 1.5)
		var bout := Vector3(cos(angle) * 1.75, 1.5 + 0.3 * (i % 3), sin(angle) * 1.9)
		Fruit._membre(c, depart, milieu, 0.2, peau)
		Fruit._membre(c, milieu, bout, 0.13, peau)
		Fruit._ajouter(c, Fruit._boule(0.11), ventouse, milieu + Vector3(0, -0.2, 0))
		Fruit._ajouter(c, Fruit._boule(0.1), ventouse, bout)


# Baron Glaçon : un gros glaçon transparent, un chapeau haut-de-forme et un monocle.
static func _glacon(c: Node3D, couleur: Color) -> void:
	var glace := _verre(Color(couleur, 0.7))
	var cube := Fruit._ajouter(c, Fruit._boite(Vector3(1.9, 1.9, 1.7)), glace, Vector3(0, 1.25, 0.1))
	cube.rotation_degrees = Vector3(0, 0, 4)
	Fruit._ajouter(c, Fruit._boite(Vector3(1.2, 1.2, 1.0)), _verre(Color(1, 1, 1, 0.35)), Vector3(0, 1.25, 0.1)).rotation_degrees = Vector3(10, 20, 4)
	_yeux(c, Vector3(0, 1.5, -0.8), 0.4, 0.22, Color("#0d47a1"))
	_dents(c, Vector3(0, 0.95, -0.78), 0.8, 5)
	var noir := Fruit._matiere(Color("#15171c"))
	Fruit._ajouter(c, _cone(0.85, 0.85, 0.07), noir, Vector3(0.1, 2.28, 0.1))
	Fruit._ajouter(c, _cone(0.52, 0.5, 0.85), noir, Vector3(0.1, 2.72, 0.1))
	Fruit._ajouter(c, _cone(0.53, 0.53, 0.14), Fruit._matiere(Color("#1e88e5")), Vector3(0.1, 2.42, 0.1))
	var monocle := TorusMesh.new()
	monocle.inner_radius = 0.24
	monocle.outer_radius = 0.3
	Fruit._ajouter(c, monocle, Fruit._metal(), Vector3(0.4, 1.5, -0.95)).rotation_degrees.x = 90
	for i in 6:
		var stalactite := Fruit._ajouter(c, _cone(0.14, 0.0, 0.5), glace, Vector3((i - 2.5) * 0.36, 0.2, -0.85 + (i % 2) * 0.1))
		stalactite.scale = Vector3(1, 0.7 + (i % 3) * 0.3, 1)


# Le Grand Mixeur : un robot-mixeur, avec son bol plein de smoothie, ses boutons et ses pinces.
static func _mixeur(c: Node3D, couleur: Color) -> void:
	var metal := Fruit._metal()
	var coque := Fruit._matiere(couleur)
	coque.metallic = 0.6
	coque.roughness = 0.3
	var rouge := StandardMaterial3D.new()
	rouge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rouge.albedo_color = Color("#ff1744")
	# Le socle, avec les yeux rouges et les boutons.
	Fruit._ajouter(c, _cone(0.85, 1.05, 1.1), coque, Vector3(0, 0.55, 0))
	for cote: float in [-1.0, 1.0]:
		Fruit._ajouter(c, Fruit._boule(0.2), rouge, Vector3(cote * 0.38, 0.8, -0.86)).scale = Vector3(1.3, 0.7, 0.5)
		Fruit._membre(c, Vector3(cote * 0.7, 1.0, -0.84), Vector3(cote * 0.12, 0.92, -0.92), 0.05, Fruit._matiere(Color("#15171c")))
	for i in 4:
		Fruit._ajouter(c, Fruit._boule(0.09), Fruit._matiere(Color(["#ffd54f", "#66bb6a", "#42a5f5", "#ff7043"][i])), Vector3((i - 1.5) * 0.3, 0.32, -1.0))
	_dents(c, Vector3(0, 0.55, -0.98), 0.9, 6)
	# Le bol : du verre, le smoothie dedans, les lames, le couvercle.
	var bol := Fruit._ajouter(c, _cone(0.95, 0.7, 1.7), _verre(Color(0.8, 0.95, 1.0, 0.3)), Vector3(0, 1.95, 0))
	bol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Fruit._ajouter(c, _cone(0.82, 0.64, 1.0), Fruit._matiere(Color("#ec407a")), Vector3(0, 1.65, 0))
	for i in 5:
		Fruit._ajouter(c, Fruit._boule(0.16), Fruit._matiere(Color(["#fdd835", "#e53935", "#8e24aa", "#fb8c00", "#7cb342"][i])), Vector3(cos(i * 1.26) * 0.45, 2.2, sin(i * 1.26) * 0.45))
	for i in 2:
		Fruit._ajouter(c, Fruit._boite(Vector3(1.0, 0.04, 0.16)), metal, Vector3(0, 1.22, 0)).rotation_degrees.y = i * 90
	Fruit._ajouter(c, _cone(0.9, 1.0, 0.22), Fruit._matiere(Color("#15171c")), Vector3(0, 2.9, 0))
	Fruit._ajouter(c, _cone(0.25, 0.3, 0.25), rouge, Vector3(0, 3.1, 0))
	Fruit._ajouter(c, Fruit._boite(Vector3(0.18, 1.0, 0.5)), Fruit._matiere(Color("#15171c")), Vector3(1.05, 1.95, 0))  # la poignée
	# Les bras, avec leurs pinces.
	for cote: float in [-1.0, 1.0]:
		var epaule := Vector3(cote * 0.95, 0.75, -0.1)
		var coude := Vector3(cote * 1.75, 1.3, -0.5)
		var main := Vector3(cote * 1.55, 1.9, -1.2)
		Fruit._membre(c, epaule, coude, 0.12, metal)
		Fruit._membre(c, coude, main, 0.1, metal)
		Fruit._ajouter(c, Fruit._boule(0.17), coque, coude)
		for doigt: float in [-1.0, 1.0]:
			Fruit._membre(c, main, main + Vector3(doigt * 0.22, 0.25, -0.35), 0.06, coque)
