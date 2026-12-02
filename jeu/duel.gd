# Le duel contre un boss (mode Histoire) : ses attaques, sa barre de vie à l'écran,
# et l'élastique qui garde le duel serré. C'est course.gd qui le crée et qui l'appelle.
# Les réglages sont dans donnees/histoire.gd.
extends Node3D

const R = preload("res://donnees/reglages.gd")
const H = preload("res://donnees/histoire.gd")

var course: Node
var boss: Node3D
var joueur: Node3D
var piste: Node3D
var couleur := Color.WHITE

var prochaine := 4.0      # le moment de la prochaine attaque
var numero := 0           # le numéro de la prochaine attaque dans sa liste
var a_faire: Array = []   # ce qui est prévu pour plus tard : [quand, quoi]
var tombants: Array = []  # ce qui tombe du ciel
var mines: Array = []     # les pièges posés sur la route
var ondes: Array = []     # les ondes de choc qui s'agrandissent
var taches: Array = []    # les taches d'encre sur l'écran
var encre_fin := 0.0
var coeurs: Array = []
var paroles: Label
var camera: Camera3D     # la caméra du joueur


func preparer(la_course: Node, le_boss: Node3D, le_joueur: Node3D, ecran: Control, la_camera: Camera3D) -> void:
	course = la_course
	camera = la_camera
	boss = le_boss
	joueur = le_joueur
	piste = course.piste
	couleur = Color(boss.pilote["couleur"])
	prochaine = 3.0 + float(boss.pilote["rythme"]) * 0.5
	boss.blesse.connect(_boss_blesse)
	if ecran != null:
		_creer_l_ecran(ecran)


# ── L'écran : le nom du boss, sa vie, ce qu'il dit ───────────

func _creer_l_ecran(ecran: Control) -> void:
	var bandeau := PanelContainer.new()
	bandeau.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bandeau.offset_top = 14
	bandeau.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bandeau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fond := StyleBoxFlat.new()
	fond.bg_color = Color("#1d2433", 0.82)
	fond.set_corner_radius_all(18)
	fond.set_content_margin_all(8)
	fond.content_margin_left = 18
	fond.content_margin_right = 18
	fond.set_border_width_all(3)
	fond.border_color = couleur.lightened(0.2)
	bandeau.add_theme_stylebox_override("panel", fond)
	ecran.add_child(bandeau)
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)
	bandeau.add_child(ligne)
	var nom := Label.new()
	nom.text = str(boss.pilote["nom"]).to_upper() + "  "
	nom.add_theme_font_size_override("font_size", 24)
	nom.add_theme_font_override("font", course.gras)
	nom.add_theme_color_override("font_color", couleur.lightened(0.45))
	ligne.add_child(nom)
	for i in boss.vie_max:
		var coeur := Panel.new()
		coeur.custom_minimum_size = Vector2(26, 26)
		coeur.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(13)
		style.set_border_width_all(3)
		style.border_color = Color("#f4f6ff")
		coeur.add_theme_stylebox_override("panel", style)
		ligne.add_child(coeur)
		coeurs.append(style)

	paroles = Label.new()
	paroles.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	paroles.offset_top = 150
	paroles.offset_left = 120
	paroles.offset_right = -120
	paroles.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	paroles.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	paroles.add_theme_font_size_override("font_size", 30)
	paroles.add_theme_font_override("font", course.gras)
	paroles.add_theme_color_override("font_color", couleur.lightened(0.55))
	paroles.add_theme_color_override("font_outline_color", Color("#1d2433"))
	paroles.add_theme_constant_override("outline_size", 10)
	paroles.text = "%s : « %s »" % [boss.pilote["nom"], boss.pilote["defi"]]
	ecran.add_child(paroles)

	# Les taches d'encre : cachées tant que le boss n'en crache pas.
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 5
	for i in 9:
		var tache := Panel.new()
		var cote := hasard.randf_range(220, 460)
		tache.size = Vector2(cote, cote * hasard.randf_range(0.7, 1.0))
		tache.set_meta("place", Vector2(hasard.randf_range(-0.1, 0.8), hasard.randf_range(-0.1, 0.7)))
		tache.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var noir := StyleBoxFlat.new()
		noir.bg_color = Color("#0b0d14")
		noir.set_corner_radius_all(int(cote / 2.0))
		tache.add_theme_stylebox_override("panel", noir)
		tache.visible = false
		ecran.add_child(tache)
		ecran.move_child(tache, 1)  # juste au-dessus de l'image du jeu, sous les textes
		taches.append(tache)


func _process(_dt: float) -> void:
	for i in coeurs.size():
		coeurs[i].bg_color = Color("#ff1744") if i < boss.vie else Color("#1d2433", 0.6)
	if paroles != null and course.temps > 1.0 and not boss.ko:
		paroles.visible = false
	# L'encre s'efface doucement à la fin.
	var reste: float = encre_fin - course.temps
	for tache in taches:
		tache.visible = reste > 0.0
		tache.modulate.a = clampf(reste, 0.0, 1.0)
		var place: Vector2 = tache.get_meta("place")
		tache.position = place * tache.get_parent().size
	# Le boss clignote quand il vient d'être touché. Et quand il colle le joueur, on le cache :
	# sinon, comme il est gros, il bouche la caméra.
	var cache: bool = boss.ou_suis_je().distance_to(camera.global_position) < 6.5 if camera != null else false
	boss.visuel.visible = not cache and (boss.invincible <= 0.0 or int(course.temps * 14.0) % 2 == 0)


func _boss_blesse(_boss: Node3D) -> void:
	if paroles == null:
		return
	if boss.ko:
		paroles.text = "%s : « %s »" % [boss.pilote["nom"], boss.pilote["battu"]]
		paroles.visible = true
	else:
		joueur.annonce = "Touché !"
		joueur.annonce_temps = 1.0


# ── Le déroulement, soixante fois par seconde ────────────────

func avancer(dt: float) -> void:
	# L'élastique : plus le boss a d'avance, plus il lève le pied.
	var avance: float = boss.distance - joueur.distance
	var part := clampf(avance / H.ELASTIQUE_DISTANCE, -1.0, 1.0) * 0.5 + 0.5  # 0 = loin derrière, 1 = loin devant
	boss.bonus_vitesse = lerpf(H.ELASTIQUE[1], H.ELASTIQUE[0], part)

	var t: float = course.temps
	if not boss.ko and boss.arrivee < 0.0 and joueur.arrivee < 0.0:
		if t >= prochaine and boss.toupie <= 0.0:
			var attaques: Array = boss.pilote["attaques"]
			_attaquer(attaques[numero % attaques.size()])
			numero += 1
			prochaine = t + float(boss.pilote["rythme"])
		for prevu in a_faire.duplicate():
			if t >= prevu[0]:
				a_faire.erase(prevu)
				prevu[1].call()
	_faire_tomber(dt)
	_surveiller_les_mines()
	_agrandir_les_ondes(dt)


func _attaquer(nom: String) -> void:
	match nom:
		"flaque":
			course._verser_du_jus(boss)
		"tir":
			if boss.ou_suis_je().distance_to(joueur.ou_suis_je()) > H.TIR_PORTEE:
				boss.turbo = H.CHARGE_DUREE  # trop loin pour tirer : il fonce
				return
			_prevenir("Attention, il tire !")
			for i in 3:
				a_faire.append([course.temps + 0.5 + i * 0.3, _tirer])
		"pluie":
			_prevenir("Ça tombe du ciel !")
			for i in 3:
				_viser(joueur.position_piste + 26.0 + maxf(joueur.vitesse, 10.0) * 1.1 + i * 11.0, [-0.3, 0.3, 0.0][i] * piste.largeur)
		"mine":
			_poser_une_mine()
		"encre":
			if boss.ou_suis_je().distance_to(joueur.ou_suis_je()) < H.ENCRE_PORTEE:
				_prevenir("De l'encre !")
				encre_fin = course.temps + H.ENCRE_DUREE
		"onde":
			_prevenir("Saute !")
			_onde(H.ONDE_DELAI, Color("#ffffff"), false)
			a_faire.append([course.temps + H.ONDE_DELAI, _lacher_l_onde])
		"charge":
			boss.turbo = H.CHARGE_DUREE
		"bouclier":
			boss.bouclier = H.BOUCLIER_DUREE


func _prevenir(texte: String) -> void:
	joueur.annonce = texte
	joueur.annonce_temps = 1.3


func _lumineux(teinte: Color) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matiere.albedo_color = teinte
	return matiere


func _objet(forme: Mesh, matiere: Material, ou: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = forme
	m.material_override = matiere
	m.position = ou
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


# Le boss tire vers le joueur. Le projectile suit le sol, comme un pépin : on peut sauter par-dessus.
func _tirer() -> void:
	if boss.ko:
		return
	var vers: Vector3 = joueur.ou_suis_je() + joueur.devant() * joueur.vitesse * 0.4 - boss.ou_suis_je()
	vers.y = 0.0
	course._lancer_un_pepin(boss, vers.normalized(), couleur)


# Un rond rouge sur la route, puis quelque chose tombe dessus.
func _viser(distance: float, voie: float) -> void:
	var r: Transform3D = piste.repere(distance)
	var ou: Vector3 = r.origin + r.basis.x * voie
	var rond := TorusMesh.new()
	rond.inner_radius = H.PLUIE_RAYON - 0.45
	rond.outer_radius = H.PLUIE_RAYON
	var cible := _objet(rond, _lumineux(Color("#ff1744")), ou + r.basis.y * 0.15)
	cible.basis = Basis(r.basis.x, r.basis.y, r.basis.z)
	var boule := SphereMesh.new()
	boule.radius = 1.5
	boule.height = 3.0
	var projectile := _objet(boule, _matiere_du_boss(), ou + Vector3.UP * 60.0)
	tombants.append({"cible": cible, "projectile": projectile, "ou": ou, "quand": course.temps + H.PLUIE_DELAI})


func _matiere_du_boss() -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = couleur
	matiere.emission_enabled = true
	matiere.emission = couleur.darkened(0.4)
	return matiere


func _faire_tomber(dt: float) -> void:
	for t in tombants.duplicate():
		var reste: float = t["quand"] - course.temps
		t["projectile"].position = t["ou"] + Vector3.UP * maxf(0.0, reste) * 40.0
		t["projectile"].rotate_x(dt * 4.0)
		t["cible"].scale = Vector3.ONE * (1.0 + 0.08 * sin(course.temps * 18.0))
		if reste <= 0.0:
			if joueur.ou_suis_je().distance_to(t["ou"]) < H.PLUIE_RAYON + 0.6:
				joueur.heurter()
			_onde_ici(t["ou"], couleur, H.PLUIE_RAYON)
			t["cible"].queue_free()
			t["projectile"].queue_free()
			tombants.erase(t)


# Un piège lâché derrière le boss : une boule à piquants, entourée de rouge.
func _poser_une_mine() -> void:
	var ou: Vector3 = boss.ou_suis_je() - boss.devant() * 3.5
	var sol := piste.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ou + Vector3.UP * 2.0, ou + Vector3.DOWN * 5.0, 1))
	if sol.is_empty() or sol["collider"].get_meta("sol", "") != "route":
		return
	var mine := Node3D.new()
	mine.position = sol["position"] + Vector3.UP * 1.2
	add_child(mine)
	var boule := SphereMesh.new()
	boule.radius = 0.9
	boule.height = 1.8
	var coeur := MeshInstance3D.new()
	coeur.mesh = boule
	coeur.material_override = _matiere_du_boss()
	mine.add_child(coeur)
	var pique := CylinderMesh.new()
	pique.top_radius = 0.0
	pique.bottom_radius = 0.22
	pique.height = 0.7
	pique.radial_segments = 6
	for i in 8:
		var direction := Vector3(cos(i * 2.4) * sin(i * 0.8 + 0.4), cos(i * 0.8 + 0.4), sin(i * 2.4) * sin(i * 0.8 + 0.4))
		var p := MeshInstance3D.new()
		p.mesh = pique
		p.material_override = coeur.material_override
		p.position = direction * 1.1
		p.basis = Basis(Quaternion(Vector3.UP, direction))
		mine.add_child(p)
	var alerte := TorusMesh.new()
	alerte.inner_radius = 1.75
	alerte.outer_radius = 2.0
	for axe in [Vector3(PI / 2.0, 0, 0), Vector3(0, 0, PI / 2.0)]:
		var cercle := MeshInstance3D.new()
		cercle.mesh = alerte
		cercle.material_override = _lumineux(Color("#ff1744"))
		cercle.rotation = axe
		mine.add_child(cercle)
	mines.append({"noeud": mine, "fin": course.temps + H.MINE_DUREE})


func _surveiller_les_mines() -> void:
	for m in mines.duplicate():
		m["noeud"].rotate_y(0.03)
		var touchee: bool = joueur.ou_suis_je().distance_to(m["noeud"].position) < 2.2
		if touchee:
			joueur.heurter()
		if touchee or course.temps > m["fin"]:
			m["noeud"].queue_free()
			mines.erase(m)


# L'onde de choc : un cercle se resserre sur le boss pour prévenir, puis l'onde part.
# Elle fait faire un tête-à-queue au joueur s'il est près du boss et qu'il touche le sol.
func _lacher_l_onde() -> void:
	if boss.ko:
		return
	_onde(0.45, couleur, true)
	if joueur.au_sol and joueur.ou_suis_je().distance_to(boss.ou_suis_je()) < H.ONDE_RAYON:
		joueur.heurter()


func _onde(duree: float, teinte: Color, grandit: bool) -> void:
	var rond := TorusMesh.new()
	rond.inner_radius = 0.9
	rond.outer_radius = 1.0
	var cercle := _objet(rond, _lumineux(teinte), boss.ou_suis_je())
	ondes.append({"noeud": cercle, "debut": course.temps, "duree": duree, "grandit": grandit, "suit": true, "rayon": H.ONDE_RAYON})


func _onde_ici(ou: Vector3, teinte: Color, rayon: float) -> void:
	var rond := TorusMesh.new()
	rond.inner_radius = 0.8
	rond.outer_radius = 1.0
	var cercle := _objet(rond, _lumineux(teinte), ou + Vector3.UP * 0.3)
	ondes.append({"noeud": cercle, "debut": course.temps, "duree": 0.4, "grandit": true, "suit": false, "rayon": rayon * 1.6})


func _agrandir_les_ondes(_dt: float) -> void:
	for o in ondes.duplicate():
		var part: float = clampf((course.temps - o["debut"]) / o["duree"], 0.0, 1.0)
		var taille: float = o["rayon"] * (part if o["grandit"] else 1.0 - part * 0.85)
		o["noeud"].scale = Vector3(taille, 1.0, taille)
		if o["suit"]:
			o["noeud"].position = boss.ou_suis_je() - Vector3.UP * 0.5
		if part >= 1.0:
			o["noeud"].queue_free()
			ondes.erase(o)
