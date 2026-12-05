# Construit un circuit en 3D à partir de sa liste de points (donnees/circuits.gd) :
# la route, les barrières, les turbos, les tremplins et les cagettes à bonus.
# Le décor autour est posé par decor.gd.
extends Node3D

const R = preload("res://donnees/reglages.gd")
const Decor = preload("res://jeu/decor.gd")
const Meteo = preload("res://donnees/meteo.gd")

const FRUITS := ["#e53935", "#fb8c00", "#fdd835", "#8e24aa", "#d81b60", "#7cb342"]

static var textures := {}  # les textures sont dessinées une seule fois, puis gardées

var courbe := Curve3D.new()
var longueur := 0.0
var largeur := 18.0
var tours := 3
var turbos: Array = []    # positions des turbos, en mètres depuis le départ
const RAYON_ANNEAU := 6.0
const LARGEUR_RACCOURCI := 7.0

var anneaux: Array = []   # les anneaux du mode Avions, dans l'ordre
var obstacles: Array = [] # les obstacles : les toucher fait faire un tête-à-queue
var horloge := 0.0
var raccourcis: Array = []  # les raccourcis : leur courbe, où ils commencent et combien de route ils remplacent
var pas_de_raccourci: Array[Vector3] = []  # un point de raccourci tous les 1,5 mètre
var pas_secrets: Array[bool] = []  # pour chacun de ces points : est-il sur un passage secret ?
var graines: Array = []   # les graines à ramasser pendant une chasse aux graines
var regle := ""           # la règle du défi du jour, s'il y en a une (voir donnees/defis.gd)
var niveau_ordis: float = R.NIVEAU_ORDIS
var niveau: Dictionary = R.NIVEAUX[1]  # la difficulté choisie dans le menu (voir donnees/reglages.gd)
var cagettes: Array = []  # les cagettes à bonus posées sur la route
var jalons: Array[Vector3] = []  # un point de la route tous les 4 mètres, pour placer le décor
var zone := Rect2()
var hasard := RandomNumberGenerator.new()
var ambiance: Dictionary  # les couleurs et les réglages du décor (voir decor.gd)
var animes: Array = []    # les objets du décor qui bougent : poissons, bulles, astéroïdes
var meteo := ""           # le temps qu'il fait ("" = tiré au hasard, voir donnees/meteo.gd)
var temps_du_jour := {}   # les réglages de ce temps-là
var air: Environment
var soleil: DirectionalLight3D
var prochain_eclair := 5.0
var bosses: FastNoiseLite  # le bruit qui dessine les collines
var eclair := 0.0         # secondes d'éclair qui restent


# aerien : true = le mode Avions, avec des anneaux à traverser au-dessus de la route.
func construire(def: Dictionary, aerien := false) -> void:
	largeur = def.get("largeur", 18.0)
	tours = def.get("tours", 3)
	var decor: String = def.get("decor", "campagne")
	ambiance = Decor.ambiance(decor)
	# La météo : celle qu'on a choisie, sinon une au hasard dans la liste du circuit ou du décor.
	var possibles: Array = def.get("meteos", ambiance["meteos"])
	if meteo == "" or not Meteo.METEOS.has(meteo):
		meteo = possibles.pick_random()
	temps_du_jour = Meteo.METEOS.get(meteo, {})
	ambiance["adherence"] *= temps_du_jour.get("adherence", 1.0)
	if temps_du_jour.get("tombe", "") == "neige" and not ambiance["sol"].is_empty():
		# Quand il neige, le sol est tout blanc.
		ambiance["sol"] = ambiance["sol"].map(func(c): return Color(c).lerp(Color("#f4f8fc"), 0.82).to_html())
		ambiance["bas_cote"] = "#dfe7ee"
	match regle:
		"lune":
			ambiance["gravite"] *= 0.5
		"patinoire":
			ambiance["adherence"] *= 0.4
		"rapides":
			niveau_ordis = 1.0
	niveau_ordis *= float(niveau.get("ordis", 1.0))
	hasard.seed = 7  # toujours le même décor aux mêmes endroits

	# La courbe passe par tous les points, en arrondissant les virages.
	var points: Array = def["points"]
	var n := points.size()
	courbe.bake_interval = 1.0
	for i in n + 1:
		var p: Vector3 = points[i % n]
		var suivant: Vector3 = points[(i + 1) % n]
		var precedent: Vector3 = points[(i - 1 + n) % n]
		var poignee := (suivant - precedent) / 6.0
		courbe.add_point(p, -poignee, poignee)
	longueur = courbe.get_baked_length()

	var d := 0.0
	while d < longueur:
		var p := courbe.sample_baked(d)
		var plat := Vector2(p.x, p.z)
		zone = Rect2(plat, Vector2.ZERO) if jalons.is_empty() else zone.expand(plat)
		jalons.append(p)
		d += 4.0
	zone = zone.grow(60.0)

	_ciel_et_lumiere()
	_sol()
	if not aerien:
		for bouts in def.get("raccourcis", []):
			_tracer_un_raccourci(float(bouts[0]) * longueur, float(bouts[1]) * longueur, false)
		for bouts in def.get("secrets", []):
			_tracer_un_raccourci(float(bouts[0]) * longueur, float(bouts[1]) * longueur, true)
	_route()
	_bas_cotes()
	_piliers()
	for numero in raccourcis.size():
		_construire_un_raccourci(numero)
	_ligne_de_depart()
	for part in def.get("turbos", []):
		turbos.append(float(part) * longueur)
		_turbo(float(part) * longueur)
	for part in def.get("tremplins", []):
		_tremplin(float(part) * longueur)
	if aerien:
		_anneaux(def)
	else:
		for part in def.get("bonus", []):
			_rangee_de_cagettes(float(part) * longueur)
	if ambiance["tribunes"]:
		_tribunes()
	var decorateur := Decor.new()
	decorateur.planter(self, decor)
	_obstacles(def, aerien, decorateur, decor)


func _process(dt: float) -> void:
	for c in cagettes:
		c.rotate_y(dt * 1.5)
	# Les obstacles : certains ne bougent pas, d'autres vont et viennent.
	horloge += dt
	for o in obstacles:
		var va_et_vient: float = o["amplitude"] * sin(horloge * R.OBSTACLES_VITESSE + o["phase"])
		match o["sorte"]:
			"sauteur":
				# Il rebondit sur place : on passe dessous quand il est en l'air.
				o["noeud"].position = o["base"] + Vector3.UP * absf(va_et_vient)
			"rouleur":
				# Il fait des allers-retours le long de la route, toujours sur la même voie.
				var r := repere(o["depart"] + va_et_vient)
				o["noeud"].position = r.origin + r.basis.x * o["voie"] + r.basis.y * 1.3
				o["distance"] = fposmod(o["depart"] + va_et_vient, longueur)
			_:
				o["noeud"].position = o["base"] + o["axe"] * va_et_vient
				o["voie"] = o["voie_de_base"] + (va_et_vient if o["en_travers"] else 0.0)
		o["noeud"].rotate_y(dt)
	_faire_des_eclairs(dt)
	for g in graines:
		g["noeud"].rotate_y(dt * 3.0)
	for a in animes:
		var noeud: Node3D = a["noeud"]
		if a.has("monte"):
			# Une bulle monte, puis repart du sol.
			noeud.position.y = fposmod(noeud.position.y + a["monte"] * dt, a["plafond"])
		else:
			# Un poisson ou un astéroïde tourne en rond.
			a["angle"] += a["vitesse"] * dt
			noeud.position = a["centre"] + Vector3(cos(a["angle"]), 0.08 * sin(a["angle"] * 3.0), sin(a["angle"])) * a["rayon"]
			noeud.rotation.y = -a["angle"]


# L'orage : de temps en temps, un éclair illumine tout pendant un instant.
func _faire_des_eclairs(dt: float) -> void:
	if not temps_du_jour.get("eclairs", false) or air == null:
		return
	prochain_eclair -= dt
	if prochain_eclair <= 0.0:
		prochain_eclair = randf_range(Meteo.ECLAIRS_TOUTES_LES[0], Meteo.ECLAIRS_TOUTES_LES[1])
		eclair = 0.28
	var avant := eclair
	eclair = maxf(0.0, eclair - dt)
	if avant > 0.0 or eclair > 0.0:
		# Deux flashs très courts, comme un vrai éclair.
		var flash := 1.0 if (eclair > 0.2 or (eclair > 0.04 and eclair < 0.12)) else 0.0
		air.ambient_light_energy = ambiance["lumiere"][1] * temps_du_jour.get("lumiere", 1.0) * (1.0 + 2.5 * flash)
		air.background_energy_multiplier = 1.0 + 3.0 * flash


# Donne la position et l'orientation de la route à une distance du départ.
# basis.x = vers la droite de la route, basis.y = vers le haut, -basis.z = vers l'avant.
func repere(distance: float) -> Transform3D:
	var d := fposmod(distance, longueur)
	var p := courbe.sample_baked(d, true)
	var q := courbe.sample_baked(fposmod(d + 0.5, longueur), true)
	var avant := (q - p).normalized()
	var droite := avant.cross(Vector3.UP).normalized()
	var haut := droite.cross(avant)
	return Transform3D(Basis(droite, haut, -avant), p)


# ── La route et les barrières ────────────────────────────────

# La moitié de la largeur de la route à cet endroit, du côté demandé (-1 = à gauche, 1 = à droite).
# Dans un virage très serré, le bord intérieur se rapproche du milieu : sinon il se replierait
# sur lui-même et la barrière dépasserait sur la route.
func _demi(distance: float, cote: float) -> float:
	var demi := largeur / 2.0
	# On regarde aussi un peu avant et un peu après, pour que le bord reste bien lisse.
	for decalage: float in [-4.0, 0.0, 4.0]:
		var avant_a := -repere(distance + decalage - 3.0).basis.z
		var avant_b := -repere(distance + decalage + 3.0).basis.z
		var angle := Vector2(avant_a.x, avant_a.z).angle_to(Vector2(avant_b.x, avant_b.z))
		var interieur := 1.0 if angle > 0.0 else -1.0
		if cote == interieur and absf(angle) > 0.01:
			demi = minf(demi, maxf(6.0 / absf(angle) - 0.5, 2.5))
	return demi


func _route() -> void:
	var route := SurfaceTool.new()
	var murs := SurfaceTool.new()
	var faux_murs := SurfaceTool.new()  # devant un passage secret : on les voit, mais on passe à travers !
	route.begin(Mesh.PRIMITIVE_TRIANGLES)
	murs.begin(Mesh.PRIMITIVE_TRIANGLES)
	faux_murs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var des_faux := false

	var troncons := int(ceil(longueur / 2.0))
	var h := Vector3.UP * R.HAUTEUR_BARRIERES
	var dalle := Vector3.DOWN * 0.7
	var beton := Color("#8d939e")
	for i in troncons:
		var da := i * longueur / troncons
		var db := (i + 1) * longueur / troncons
		var a := repere(da)
		var b := repere(db)
		var ag := a.origin - a.basis.x * _demi(da, -1.0)
		var ad := a.origin + a.basis.x * _demi(da, 1.0)
		var bg := b.origin - b.basis.x * _demi(db, -1.0)
		var bd := b.origin + b.basis.x * _demi(db, 1.0)
		# La texture de la route se répète tous les 8 mètres.
		var lueur := Color.WHITE
		if ambiance["arc_en_ciel"]:
			lueur = Color.from_hsv(fposmod(da / longueur * 3.0, 1.0), 0.45, 1.0)
		_carre(route, ag, bg, bd, ad, a.basis.y, lueur,
			Vector2(0, da / 8.0), Vector2(0, db / 8.0), Vector2(1, db / 8.0), Vector2(1, da / 8.0))

		# Les barrières ont une épaisseur, et la route repose sur une dalle en béton.
		var rouge_blanc := Color(ambiance["barrieres"][(i >> 1) & 1]) * lueur
		for cote: float in [-1.0, 1.0]:
			var pa := a.origin + a.basis.x * _demi(da, cote) * cote
			var pb := b.origin + b.basis.x * _demi(db, cote) * cote
			var oa := pa + a.basis.x * 0.4 * cote
			var ob := pb + b.basis.x * 0.4 * cote
			var passage := _sur_un_raccourci((pa + pb) / 2.0)
			if passage == 2:
				# Un passage secret : la barrière a l'air vraie, en à peine plus foncé.
				var fausse := rouge_blanc.darkened(0.1)
				_carre(faux_murs, pa, pa + h, pb + h, pb, -a.basis.x * cote, fausse)
				_carre(faux_murs, pa + h, oa + h, ob + h, pb + h, Vector3.UP, fausse.darkened(0.15))
				_carre(faux_murs, oa, oa + h, ob + h, ob, a.basis.x * cote, fausse)
				des_faux = true
			if passage > 0:
				continue  # pas de vraie barrière devant l'entrée ou la sortie d'un raccourci
			_carre(murs, pa, pa + h, pb + h, pb, -a.basis.x * cote, rouge_blanc)
			_carre(murs, pa + h, oa + h, ob + h, pb + h, Vector3.UP, rouge_blanc.darkened(0.15))
			_carre(murs, oa, oa + h, ob + h, ob, a.basis.x * cote, rouge_blanc)
			_carre(murs, oa, ob, ob + dalle, oa + dalle, a.basis.x * cote, beton)

	var bitume := StandardMaterial3D.new()
	bitume.albedo_texture = _texture("route-" + str(ambiance["route"]) + str(ambiance["barrieres"]), "route", ambiance["route"] + ambiance["lignes"] + ambiance["barrieres"], 0.06)
	bitume.vertex_color_use_as_albedo = true
	bitume.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	bitume.cull_mode = BaseMaterial3D.CULL_DISABLED
	bitume.roughness = 0.9
	if temps_du_jour.get("mouille", false):
		bitume.roughness = 0.18  # la route mouillée brille
		bitume.metallic = 0.35
	_poser(route.commit(), "route", bitume)
	var peinture := StandardMaterial3D.new()
	peinture.vertex_color_use_as_albedo = true
	peinture.cull_mode = BaseMaterial3D.CULL_DISABLED
	_poser(murs.commit(), "mur", peinture).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if des_faux:
		var trompe_l_oeil := MeshInstance3D.new()
		trompe_l_oeil.mesh = faux_murs.commit()
		trompe_l_oeil.material_override = peinture
		trompe_l_oeil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(trompe_l_oeil)


# Les bas-côtés : une bande de terre de chaque côté de la route, là où elle est au sol.
# Elle adoucit le passage de la route à l'herbe.
func _bas_cotes() -> void:
	if ambiance["sol"].is_empty() or not ambiance["sol_dessine"]:
		return
	var bande := SurfaceTool.new()
	bande.begin(Mesh.PRIMITIVE_TRIANGLES)
	var troncons := int(ceil(longueur / 2.0))
	var pres := largeur / 2.0 + 0.4
	var loin := pres + 3.6
	var rien := true
	for i in troncons:
		var da := i * longueur / troncons
		var db := (i + 1) * longueur / troncons
		var a := repere(da)
		var b := repere(db)
		if a.origin.y > 0.9 or b.origin.y > 0.9:
			continue  # la route est en l'air : pas de bas-côté
		for cote: float in [-1.0, 1.0]:
			var pa := a.origin + a.basis.x * (_demi(da, cote) + 0.4) * cote + Vector3.DOWN * 0.05
			var pb := b.origin + b.basis.x * (_demi(db, cote) + 0.4) * cote + Vector3.DOWN * 0.05
			if _sur_un_raccourci((pa + pb) / 2.0) > 0:
				continue
			var oa := a.origin + a.basis.x * loin * cote
			var ob := b.origin + b.basis.x * loin * cote
			oa.y = -0.27
			ob.y = -0.27
			_carre(bande, pa, pb, ob, oa, Vector3.UP, Color.WHITE,
				Vector2(0, da / 4.0), Vector2(0, db / 4.0), Vector2(1, db / 4.0), Vector2(1, da / 4.0))
			rien = false
	if rien:
		return
	var terre: Color = Color(ambiance["bas_cote"]) if ambiance["bas_cote"] != "" else Color(ambiance["sol"][0]).lerp(Color("#8a6b45"), 0.65)
	var matiere := _matiere_texture("bas-cote-" + terre.to_html(), "bruit", [terre.darkened(0.15).to_html(), terre.lightened(0.12).to_html()], 0.2)
	matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
	matiere.roughness = 1.0
	var m := MeshInstance3D.new()
	m.mesh = bande.commit()
	m.material_override = matiere
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _carre(outil: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normale: Vector3, couleur: Color,
		ta := Vector2.ZERO, tb := Vector2.ZERO, tc := Vector2.ZERO, td := Vector2.ZERO) -> void:
	for sommet in [[a, ta], [b, tb], [c, tc], [a, ta], [c, tc], [d, td]]:
		outil.set_color(couleur)
		outil.set_normal(normale)
		outil.set_uv(sommet[1])
		outil.add_vertex(sommet[0])


# Affiche un maillage et le rend solide. « sol » dit aux karts sur quoi ils roulent.
func _poser(maillage: ArrayMesh, sol: String, matiere: Material, raccourci := -1) -> MeshInstance3D:
	var visible_ := MeshInstance3D.new()
	visible_.mesh = maillage
	visible_.material_override = matiere
	add_child(visible_)

	var forme: ConcavePolygonShape3D = maillage.create_trimesh_shape()
	forme.backface_collision = true
	_solide(forme, Transform3D.IDENTITY, sol, raccourci)
	return visible_


func _solide(forme: Shape3D, ou: Transform3D, sol: String, raccourci := -1) -> void:
	var corps := StaticBody3D.new()
	corps.set_meta("sol", sol)
	if raccourci >= 0:
		corps.set_meta("raccourci", raccourci)  # pour que le kart sache où il en est (voir kart.gd)
	corps.transform = ou
	var collision := CollisionShape3D.new()
	collision.shape = forme
	corps.add_child(collision)
	add_child(corps)


# ── Les raccourcis ───────────────────────────────────────────

# Un raccourci part de la route, coupe tout droit, et la rejoint plus loin.
# Un passage secret, c'est pareil, mais sans panneau et caché derrière une fausse barrière.
func _tracer_un_raccourci(de: float, a: float, secret: bool) -> void:
	var debut := repere(de)
	var bout := repere(a)
	var corde := bout.origin - debut.origin
	# Il quitte la route en douceur, et la retrouve en douceur.
	var sortie := (-debut.basis.z + corde.normalized()).normalized() * corde.length() * 0.3
	var entree := (-bout.basis.z + corde.normalized()).normalized() * corde.length() * 0.3
	var trace := Curve3D.new()
	trace.bake_interval = 1.0
	trace.add_point(debut.origin, Vector3.ZERO, sortie)
	trace.add_point(bout.origin, -entree, Vector3.ZERO)
	raccourcis.append({"courbe": trace, "longueur": trace.get_baked_length(), "de": de, "remplace": a - de, "secret": secret})
	var d := 0.0
	while d < trace.get_baked_length():
		pas_de_raccourci.append(trace.sample_baked(d))
		pas_secrets.append(secret)
		d += 1.5


# 0 = pas de raccourci ici, 1 = un raccourci, 2 = un passage secret.
func _sur_un_raccourci(ou: Vector3) -> int:
	for i in pas_de_raccourci.size():
		var p := pas_de_raccourci[i]
		if absf(p.y - ou.y) < 2.0 and Vector2(p.x - ou.x, p.z - ou.z).length() < LARGEUR_RACCOURCI / 2.0 + 0.6:
			return 2 if pas_secrets[i] else 1
	return 0


func _construire_un_raccourci(numero: int) -> void:
	var trace: Curve3D = raccourcis[numero]["courbe"]
	var long: float = raccourcis[numero]["longueur"]
	var chemin := SurfaceTool.new()
	var murs := SurfaceTool.new()
	chemin.begin(Mesh.PRIMITIVE_TRIANGLES)
	murs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var demi := LARGEUR_RACCOURCI / 2.0
	var h := Vector3.UP * R.HAUTEUR_BARRIERES
	var dessus := Vector3.UP * 0.04  # un tout petit peu au-dessus de la route, là où ils se touchent
	var troncons := int(ceil(long / 2.0))
	for i in troncons:
		var a := _repere_de(trace, i * long / troncons)
		var b := _repere_de(trace, (i + 1) * long / troncons)
		_carre(chemin, a.origin - a.basis.x * demi + dessus, b.origin - b.basis.x * demi + dessus, b.origin + b.basis.x * demi + dessus, a.origin + a.basis.x * demi + dessus,
			Vector3.UP, Color.WHITE, Vector2(0, i * 0.25), Vector2(0, (i + 1) * 0.25), Vector2(1, (i + 1) * 0.25), Vector2(1, i * 0.25))
		var teinte := Color(ambiance["lignes"][1] if i % 2 == 0 else ambiance["barrieres"][0])
		for cote: float in [-1.0, 1.0]:
			var pa := a.origin + a.basis.x * demi * cote
			var pb := b.origin + b.basis.x * demi * cote
			# Pas de barrière là où le raccourci est encore sur la route.
			var milieu := (pa + pb) / 2.0
			var route := courbe.get_closest_point(milieu)
			if absf(route.y - milieu.y) < 2.5 and Vector2(route.x - milieu.x, route.z - milieu.z).length() < largeur / 2.0 + 0.5:
				continue
			var oa := pa + a.basis.x * 0.3 * cote
			var ob := pb + b.basis.x * 0.3 * cote
			_carre(murs, pa, pa + h, pb + h, pb, -a.basis.x * cote, teinte)
			_carre(murs, pa + h, oa + h, ob + h, pb + h, Vector3.UP, teinte.darkened(0.15))
			_carre(murs, oa + Vector3.DOWN * 0.7, oa + h, ob + h, ob + Vector3.DOWN * 0.7, a.basis.x * cote, teinte)
		# Des piliers si le raccourci est en hauteur.
		if i % 6 == 3 and a.origin.y > 1.5 and not ambiance["sol"].is_empty():
			_objet(_cylindre(0.7, 0.9, 1.0), _matiere("#8d939e"), Vector3(a.origin.x, a.origin.y / 2.0 - 0.2, a.origin.z), Vector3(1, a.origin.y + 0.2, 1))

	var terre := _matiere_texture("raccourci-" + str(ambiance["route"]), "bruit", [Color(ambiance["route"][0]).lightened(0.35).to_html(), Color(ambiance["route"][1]).lightened(0.2).to_html()], 0.25)
	terre.cull_mode = BaseMaterial3D.CULL_DISABLED
	terre.vertex_color_use_as_albedo = true
	_poser(chemin.commit(), "route", terre, numero)
	var peinture := StandardMaterial3D.new()
	peinture.vertex_color_use_as_albedo = true
	peinture.cull_mode = BaseMaterial3D.CULL_DISABLED
	_poser(murs.commit(), "mur", peinture).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Dans un passage secret, pas de panneau : une cagette à bonus récompense celui qui l'a trouvé.
	if raccourcis[numero]["secret"]:
		var milieu := _repere_de(trace, long / 2.0)
		_cagette(milieu.origin + milieu.basis.y * 1.0)
		return
	# Un panneau à l'entrée.
	var entree := _repere_de(trace, minf(22.0, long * 0.3))
	var panneau := Label3D.new()
	panneau.text = "RACCOURCI"
	panneau.font_size = 90
	panneau.pixel_size = 0.012
	panneau.outline_size = 22
	panneau.modulate = Color(ambiance["lignes"][1])
	panneau.outline_modulate = Color("#1d2433")
	panneau.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	panneau.position = entree.origin + Vector3.UP * 4.5
	add_child(panneau)


func _repere_de(trace: Curve3D, distance: float) -> Transform3D:
	var long := trace.get_baked_length()
	var d := clampf(distance, 0.0, long - 0.6)
	var p := trace.sample_baked(d, true)
	var avant := (trace.sample_baked(d + 0.5, true) - p).normalized()
	var droite := avant.cross(Vector3.UP).normalized()
	return Transform3D(Basis(droite, droite.cross(avant), -avant), p)


# Des piliers sous la route quand elle est en hauteur (sauf au-dessus d'une autre route).
func _piliers() -> void:
	if ambiance["sol"].is_empty():
		return  # pas de sol, pas de piliers
	var pilier := CylinderMesh.new()
	pilier.top_radius = 0.9
	pilier.bottom_radius = 1.1
	pilier.height = 1.0
	var beton := _matiere("#8d939e")
	for i in range(0, jalons.size(), 3):
		var p := jalons[i]
		if p.y < 1.5:
			continue
		var libre := true
		for q in jalons:
			if q.y < p.y - 3.0 and Vector2(q.x - p.x, q.z - p.z).length() < largeur / 2.0 + 2.0:
				libre = false
				break
		if libre:
			_objet(pilier, beton, Vector3(p.x, p.y / 2.0 - 0.2, p.z), Vector3(1, p.y + 0.2, 1))


# ── Les outils pour fabriquer des objets ─────────────────────

func _objet(forme: Mesh, matiere: Material, ou: Vector3, echelle := Vector3.ONE, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = forme
	m.material_override = matiere
	m.position = ou
	m.scale = echelle
	(parent if parent != null else self).add_child(m)
	return m


func _boite(taille: Vector3, ou: Transform3D, couleur: String) -> MeshInstance3D:
	var boite := BoxMesh.new()
	boite.size = taille
	var m := _objet(boite, _matiere(couleur), Vector3.ZERO)
	m.transform = ou
	return m


func _boule(rayon: float) -> SphereMesh:
	var boule := SphereMesh.new()
	boule.radius = rayon
	boule.height = rayon * 2.0
	boule.radial_segments = 16
	boule.rings = 8
	return boule


func _cylindre(haut: float, bas: float, hauteur: float) -> CylinderMesh:
	var cylindre := CylinderMesh.new()
	cylindre.top_radius = haut
	cylindre.bottom_radius = bas
	cylindre.height = hauteur
	cylindre.radial_segments = 12
	return cylindre


func _matiere(couleur: String) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_color = Color(couleur)
	return matiere


# Les textures sont dessinées par le jeu lui-même, point par point.
#   cle       un nom pour retrouver la texture (elle n'est dessinée qu'une fois)
#   sorte     "bruit" (deux couleurs mélangées), "route", "bois" ou "damier"
#   couleurs  les couleurs à utiliser
#   grain     petit = grandes taches, grand = petits grains
func _texture(cle: String, sorte: String, couleurs: Array, grain := 0.1) -> ImageTexture:
	if textures.has(cle):
		return textures[cle]
	# La route et l'herbe sont vues de près : elles sont dessinées plus finement.
	var cote := 256 if sorte in ["route", "herbe"] else 128
	var bruit := FastNoiseLite.new()
	bruit.seed = cle.hash()
	bruit.frequency = grain * 128.0 / cote
	bruit.fractal_octaves = 4
	var taches: Image = bruit.get_seamless_image(cote, cote)
	var fin := FastNoiseLite.new()  # un deuxième bruit, tout fin : les petits grains
	fin.seed = cle.hash() + 1
	fin.noise_type = FastNoiseLite.TYPE_VALUE
	fin.frequency = 0.9
	var grains: Image = fin.get_seamless_image(cote, cote)
	var teintes: Array = couleurs.map(func(c): return Color(c))
	var image := Image.create(cote, cote, false, Image.FORMAT_RGB8)
	for y in cote:
		for x in cote:
			var g := taches.get_pixel(x, y).r
			var p := grains.get_pixel(x, y).r
			var couleur := Color.WHITE
			match sorte:
				"route":
					# Le bitume avec ses grains, les traces de pneus, les vibreurs sur les bords,
					# les lignes blanches et les pointillés du milieu.
					var u := x / 255.0
					couleur = teintes[0].lerp(teintes[1], g).darkened(0.16 * p)
					var pneus := exp(-pow((absf(u - 0.5) - 0.2) / 0.07, 2.0))
					couleur = couleur.darkened(0.14 * pneus)
					if x < 13 or x >= 243:
						couleur = teintes[4 + ((y >> 5) & 1)].darkened(0.1 * p)
					elif (x >= 15 and x < 20) or (x >= 236 and x < 241):
						couleur = teintes[2].darkened(0.08 * p)
					elif x >= 125 and x < 131 and y < 128:
						couleur = teintes[3].darkened(0.08 * p)
				"herbe":
					# De grandes taches claires et foncées, et plein de petits brins.
					couleur = teintes[0].lerp(teintes[1], g)
					couleur = couleur.darkened(0.22 * p) if p < 0.5 else couleur.lightened(0.1 * (p - 0.5))
				"bois":
					couleur = Color("#c58b4e").darkened(0.2 * g)
					if y % 32 < 3 or x < 3 or x > 124:
						couleur = Color("#6d4423")  # les fentes entre les planches
				"damier":
					couleur = teintes[((x >> 6) + (y >> 6)) % 2]
				_:
					couleur = teintes[0].lerp(teintes[1], g).darkened(0.1 * p)
			image.set_pixel(x, y, couleur)
	image.generate_mipmaps()
	textures[cle] = ImageTexture.create_from_image(image)
	return textures[cle]


func _matiere_texture(cle: String, sorte: String, couleurs: Array, grain := 0.1, repetition := Vector3.ONE) -> StandardMaterial3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_texture = _texture(cle, sorte, couleurs, grain)
	matiere.uv1_scale = repetition
	matiere.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return matiere


# Y a-t-il de la place ici, assez loin de la route ?
func _libre(ou: Vector2, marge: float) -> bool:
	var tribunes := repere(-14.0).origin
	if ou.distance_to(Vector2(tribunes.x, tribunes.z)) < 22.0:
		return false  # on garde la place des tribunes
	for p in jalons:
		if Vector2(p.x, p.z).distance_to(ou) < largeur / 2.0 + marge:
			return false
	for p in pas_de_raccourci:
		if Vector2(p.x, p.z).distance_to(ou) < LARGEUR_RACCOURCI / 2.0 + marge:
			return false
	return true


func _au_hasard_dans_la_zone() -> Vector2:
	return Vector2(hasard.randf_range(zone.position.x, zone.end.x), hasard.randf_range(zone.position.y, zone.end.y))


# ── Ce qu'on pose sur la route ───────────────────────────────

func _ligne_de_depart() -> void:
	var r := repere(0.0)
	var cases := 8
	var cote := largeur / cases
	for i in cases:
		for j in 2:
			var ou := r.translated_local(Vector3((i + 0.5) * cote - largeur / 2.0, 0.03, (j - 0.5) * cote))
			_boite(Vector3(cote, 0.04, cote), ou, "#111111" if (i + j) % 2 == 0 else "#ffffff")

	# L'arche au-dessus de la ligne, avec le nom du jeu.
	var demi := largeur / 2.0 + 0.9
	for x in [-demi, demi]:
		_boite(Vector3(0.7, 7.0, 0.7), r.translated_local(Vector3(x, 3.2, 0)), "#f5f5f5")
	_boite(Vector3(demi * 2.0 + 0.7, 1.6, 0.6), r.translated_local(Vector3(0, 6.2, 0)), "#e53935")
	for face in [1.0, -1.0]:
		var titre := Label3D.new()
		titre.text = R.TITRE
		titre.font_size = 110
		titre.pixel_size = 0.011
		titre.outline_size = 24
		titre.outline_modulate = Color("#1d2433")
		titre.transform = r.translated_local(Vector3(0, 6.2, 0.32 * face))
		if face < 0.0:
			titre.rotate_object_local(Vector3.UP, PI)
		add_child(titre)


func _turbo(distance: float) -> void:
	var r := repere(distance)
	_boite(Vector3(largeur * 0.5, 0.06, 5.0), r.translated_local(Vector3(0, 0.04, 0)), R.COULEUR_TURBO)
	# Trois flèches pour montrer le sens.
	for i in 3:
		for cote: float in [-1.0, 1.0]:
			var ou := r.translated_local(Vector3(cote * 0.9, 0.08, 1.4 - i * 1.5)).rotated_local(Vector3.UP, cote * 0.7)
			_boite(Vector3(0.45, 0.03, 2.2), ou, "#fff8e1")


func _tremplin(distance: float) -> void:
	var r := repere(distance)
	var taille := Vector3(largeur * 0.6, 0.4, 8.0)
	var base := r.basis.rotated(r.basis.x, 0.2)  # la pente du tremplin
	var centre := r.origin - base.z * (taille.z / 2.0) - base.y * (taille.y / 2.0)
	var ou := Transform3D(base, centre)
	_boite(taille, ou, R.COULEUR_TREMPLIN)
	var forme := BoxShape3D.new()
	forme.size = taille
	_solide(forme, ou, "route")


# Une rangée de cagettes de fruits en travers de la route. C'est course.gd qui regarde
# si un kart en touche une.
func _rangee_de_cagettes(distance: float) -> void:
	var r := repere(distance)
	for i in 4:
		_cagette(r.origin + r.basis.x * (i - 1.5) * largeur / 5.0 + r.basis.y * 1.0)


func _cagette(ou: Vector3) -> void:
	var caisse := BoxMesh.new()
	caisse.size = Vector3.ONE * 1.1
	var cagette := Node3D.new()
	cagette.position = ou
	add_child(cagette)
	_objet(caisse, _matiere_texture("bois", "bois", []), Vector3.ZERO, Vector3.ONE, cagette)
	for j in 4:
		var fruit := _matiere(FRUITS[(cagettes.size() + j) % FRUITS.size()])
		_objet(_boule(0.3), fruit, Vector3((j % 2 - 0.5) * 0.5, 0.6, (j >> 1) * 0.5 - 0.25), Vector3.ONE, cagette)
	cagettes.append(cagette)


# Les anneaux du mode Avions suivent la route, en montant, en descendant et en se décalant.
# Ceux qui sont à la place d'un turbo donnent un turbo, ceux à la place d'un bonus portent des cagettes.
func _anneaux(def: Dictionary) -> void:
	var nombre := maxi(6, int(round(longueur / R.ANNEAUX_ECART)))
	var speciaux := {}  # numéro de l'anneau → "turbo" ou "bonus"
	for sorte in ["bonus", "turbos"]:
		for part in def.get(sorte, []):
			speciaux[int(round((float(part) * longueur - 25.0) / longueur * nombre)) % nombre] = sorte
	var cercle := TorusMesh.new()
	cercle.inner_radius = RAYON_ANNEAU - 0.4
	cercle.outer_radius = RAYON_ANNEAU + 0.4
	cercle.rings = 32
	for k in nombre:
		var d := 25.0 + k * longueur / nombre
		var r := repere(d)
		var centre := r.origin + Vector3.UP * (10.0 + 5.0 * sin(k * 1.7)) + r.basis.x * 4.0 * sin(k * 2.3)
		var turbo: bool = speciaux.get(k, "") == "turbos"
		var matiere := StandardMaterial3D.new()
		matiere.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		matiere.albedo_color = Color(R.COULEUR_ANNEAUX[1 if turbo else 0])
		var m := _objet(cercle, matiere, centre)
		m.basis = Basis(r.basis.x, -r.basis.z, r.basis.y)  # debout, face à la route
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anneaux.append({"centre": centre, "axe": -r.basis.z, "droite": r.basis.x, "distance": d, "turbo": turbo})
		if speciaux.get(k, "") == "bonus":
			for i in 3:
				_cagette(centre + r.basis.x * (i - 1) * 3.0)


# Pose une graine au hasard sur la route (ou la déplace si elle existe déjà).
func semer(graine: Dictionary = {}) -> void:
	if graine.is_empty():
		var forme := _boule(0.75)
		var dore := StandardMaterial3D.new()
		dore.albedo_color = Color("#ffd54f")
		dore.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		graine = {"noeud": _objet(forme, dore, Vector3.ZERO, Vector3(0.7, 1.0, 0.45))}
		graines.append(graine)
	graine["distance"] = randf() * longueur
	graine["voie"] = randf_range(-0.4, 0.4) * largeur
	var r := repere(graine["distance"])
	graine["noeud"].position = r.origin + r.basis.x * graine["voie"] + r.basis.y * 1.1
	graine["noeud"].visible = true


# Les obstacles. En kart : aux endroits écrits dans "obstacles" (une fois sur deux, deux obstacles
# qui ne bougent pas, sinon un obstacle qui traverse la route). En avion : entre deux anneaux.
func _obstacles(def: Dictionary, aerien: bool, decorateur: RefCounted, decor: String) -> void:
	if aerien:
		var pas: int = 1 if regle == "obstacles" else R.OBSTACLES_AVIONS
		for k in range(1, anneaux.size(), pas):
			var a: Dictionary = anneaux[k]
			var b: Dictionary = anneaux[(k + 1) % anneaux.size()]
			var monte := (k / pas) % 2 == 0  # une fois de haut en bas, une fois de gauche à droite
			_obstacle(decorateur, decor, (a["centre"] + b["centre"]) / 2.0, Vector3.UP if monte else a["droite"], 4.0, a["distance"], 0.0, not monte)
		return
	var occupes: Array = def.get("turbos", []) + def.get("tremplins", []) + def.get("bonus", [])
	var numero := 0
	var endroits: Array = def.get("obstacles", [0.3, 0.5, 0.7, 0.9])
	var combien := float(niveau.get("obstacles", 1.0))
	if regle == "obstacles" or combien > 1.5:
		endroits = endroits + endroits.map(func(e): return fposmod(e + 0.1, 1.0))
	elif combien < 0.75:
		endroits = range(0, endroits.size(), 2).map(func(i): return endroits[i])  # un sur deux
	for part in endroits:
		# On décale un obstacle qui tomberait sur un turbo, un tremplin ou des cagettes.
		var ou: float = part
		for autre in occupes:
			if absf(ou - autre) < 0.03:
				ou = autre + 0.045
		var r := repere(ou * longueur)
		var base := r.origin + r.basis.y * 1.3
		# Quatre sortes d'obstacles, chacune à son tour : deux qui ne bougent pas, un qui traverse
		# la route, deux qui rebondissent, un qui roule le long de la route.
		match numero % 4:
			0:
				for voie in [-largeur * 0.3, largeur * 0.3]:
					_obstacle(decorateur, decor, base + r.basis.x * voie, r.basis.x, 0.0, ou * longueur, voie, true)
			1:
				_obstacle(decorateur, decor, base, r.basis.x, largeur / 2.0 - 2.4, ou * longueur, 0.0, true)
			2:
				for voie in [-largeur * 0.3, largeur * 0.3]:
					_obstacle(decorateur, decor, base + r.basis.x * voie, Vector3.UP, R.OBSTACLES_SAUT, ou * longueur, voie, false, "sauteur")
					obstacles[-1]["phase"] = 0.0 if voie < 0.0 else PI / 2.0  # jamais en bas tous les deux
			3:
				var voie: float = largeur * (0.22 if numero % 8 == 3 else -0.22)
				_obstacle(decorateur, decor, base + r.basis.x * voie, r.basis.x, R.OBSTACLES_ROULE, ou * longueur, voie, false, "rouleur")
		numero += 1
	# Un obstacle qui va et vient au milieu de chaque raccourci : il faut le mériter !
	for raccourci in raccourcis:
		if raccourci["secret"]:
			continue
		var milieu := _repere_de(raccourci["courbe"], raccourci["longueur"] / 2.0)
		_obstacle(decorateur, decor, milieu.origin + Vector3.UP * 1.3, milieu.basis.x, LARGEUR_RACCOURCI / 2.0 - 1.9, 0.0, 999.0, false)


# sorte : "" = il ne bouge pas, ou il va et vient le long de « axe ». "sauteur" = il rebondit.
# "rouleur" = il va et vient le long de la route.
func _obstacle(decorateur: RefCounted, decor: String, base: Vector3, axe: Vector3, amplitude: float, distance: float, voie: float, en_travers: bool, sorte := "") -> void:
	var noeud: Node3D = decorateur.obstacle(decor)
	noeud.position = base
	add_child(noeud)
	obstacles.append({"noeud": noeud, "base": base, "axe": axe, "amplitude": amplitude, "phase": obstacles.size() * 1.9,
		"distance": distance, "depart": distance, "voie_de_base": voie, "voie": voie, "en_travers": en_travers, "sorte": sorte})


# ── Le décor ─────────────────────────────────────────────────

# Le ciel, le soleil, le brouillard : ceux du décor, changés par la météo.
func _ciel_et_lumiere() -> void:
	var couleurs: Array = temps_du_jour.get("ciel", ambiance["ciel"])
	var force: float = ambiance["soleil"] * temps_du_jour.get("soleil", 1.0)
	var ciel := Sky.new()
	var bleu := ProceduralSkyMaterial.new()
	bleu.sky_top_color = Color(couleurs[0])
	bleu.sky_horizon_color = Color(couleurs[1])
	bleu.sky_curve = 0.1
	bleu.ground_horizon_color = Color(couleurs[1])
	bleu.ground_bottom_color = Color(couleurs[0] if ambiance["sol"].is_empty() else ambiance["sol"][0])
	bleu.sun_angle_max = 0.0 if force <= 0.0 else 30.0
	ciel.sky_material = bleu
	air = Environment.new()
	air.background_mode = Environment.BG_SKY
	air.sky = ciel
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(ambiance["lumiere"][0])
	air.ambient_light_energy = ambiance["lumiere"][1] * temps_du_jour.get("lumiere", 1.0)
	air.ambient_light_sky_contribution = 0.0
	# Un halo autour de ce qui brille : les cristaux, les flammes des turbos, les étincelles.
	air.glow_enabled = true
	air.glow_intensity = 0.45
	air.glow_bloom = 0.04
	air.glow_hdr_threshold = 1.0
	# Le brouillard : celui de la météo, sinon celui du décor. Dehors, il y a toujours un peu de
	# brume au loin, de la couleur de l'horizon : c'est elle qui donne de la profondeur.
	var brume: Array = temps_du_jour.get("brume", ambiance["brume"])
	var epaisseur: float = maxf(brume[1], ambiance["brume"][1])
	var teinte := Color(brume[0])
	if epaisseur <= 0.0 and ambiance["relief"] > 0.0:
		epaisseur = 0.00045
		teinte = Color(couleurs[1])
	if epaisseur > 0.0:
		air.fog_enabled = true
		air.fog_light_color = teinte
		air.fog_density = epaisseur
		air.fog_sky_affect = 0.3
	var monde := WorldEnvironment.new()
	monde.environment = air
	add_child(monde)

	soleil = DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-temps_du_jour.get("hauteur", 52.0), 35, 0)
	soleil.shadow_enabled = true
	soleil.light_color = Color(temps_du_jour.get("teinte", "#fff4dc"))
	soleil.light_energy = force
	soleil.visible = force > 0.0
	soleil.directional_shadow_max_distance = 130.0
	soleil.shadow_blur = 1.4
	add_child(soleil)


func _sol() -> void:
	if ambiance["sol"].is_empty():
		return  # le vide : un kart qui tombe est reposé sur la piste
	if ambiance["sol_dessine"]:
		_terrain()
	var forme := BoxShape3D.new()
	forme.size = Vector3(2000, 1, 2000)
	_solide(forme, Transform3D(Basis.IDENTITY, Vector3(0, -0.8, 0)), "herbe")


# Le terrain : une grande grille. Autour du circuit il est plat (c'est là qu'on roule et qu'on pose
# le décor). Plus loin, il se soulève en collines : leur hauteur se règle avec "relief" dans decor.gd.
# Chaque point a aussi une teinte un peu plus claire ou plus foncée, pour que le sol ne soit pas uni.
func _terrain() -> void:
	var teintes := FastNoiseLite.new()
	teintes.seed = 12
	teintes.frequency = 0.012
	var cases := 110
	var pas := 22.0
	var coin := Vector3(zone.get_center().x, 0, zone.get_center().y) - Vector3(cases, 0, cases) * pas / 2.0
	var grille := SurfaceTool.new()
	grille.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in cases + 1:
		for i in cases + 1:
			var p := coin + Vector3(i, 0, j) * pas
			p.y = hauteur_du_sol(p.x, p.z)
			var clair := 0.62 + 0.36 * (teintes.get_noise_2d(p.x, p.z) * 0.5 + 0.5)
			grille.set_color(Color(clair, clair, clair))
			grille.set_uv(Vector2(p.x, p.z) / 9.0)
			grille.add_vertex(p)
	for j in cases:
		for i in cases:
			var a := j * (cases + 1) + i
			for sommet in [a, a + 1, a + cases + 2, a, a + cases + 2, a + cases + 1]:
				grille.add_index(sommet)
	grille.generate_normals()
	var herbe := _matiere_texture("sol-" + str(ambiance["sol"]), "herbe", ambiance["sol"], ambiance["sol_grain"])
	herbe.vertex_color_use_as_albedo = true
	herbe.roughness = 1.0
	var m := MeshInstance3D.new()
	m.mesh = grille.commit()
	m.material_override = herbe
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


# La hauteur du sol à un endroit : -0.3 autour du circuit, plus haut dans les collines.
func hauteur_du_sol(x: float, z: float) -> float:
	if bosses == null:
		bosses = FastNoiseLite.new()
		bosses.seed = 11
		bosses.frequency = 0.0035
	# À quelle distance du circuit est-on ? (0 = dans la zone du circuit)
	var dehors := Vector2(maxf(0.0, maxf(zone.position.x - x, x - zone.end.x)), maxf(0.0, maxf(zone.position.y - z, z - zone.end.y))).length()
	var monte := smoothstep(15.0, 330.0, dehors)
	return -0.3 + ambiance["relief"] * monte * (14.0 + 62.0 * (bosses.get_noise_2d(x, z) * 0.5 + 0.5))


# Les tribunes près du départ, avec des fruits qui regardent la course.
func _tribunes() -> void:
	var spectateur := _boule(0.45)
	var feuille := _boule(0.15)
	var vert := _matiere("#43a047")
	for cote: float in [-1.0, 1.0]:
		var r := repere(-14.0)
		var bord := largeur / 2.0 + 3.0
		for marche in 3:
			var hauteur := 1.0 + marche
			var ou := r.translated_local(Vector3(cote * (bord + marche * 1.6 + 0.8), hauteur / 2.0 - 0.3, 0))
			_boite(Vector3(1.6, hauteur, 16.0), ou, "#cfd8dc" if marche % 2 == 0 else "#b0bec5")
			for place in 10:
				var assis := ou.translated_local(Vector3(0, hauteur / 2.0 + 0.4, (place - 4.5) * 1.5 + hasard.randf_range(-0.2, 0.2)))
				_objet(spectateur, _matiere(FRUITS[hasard.randi_range(0, FRUITS.size() - 1)]), assis.origin)
				_objet(feuille, vert, assis.origin + Vector3(0, 0.48, 0), Vector3(1.4, 0.4, 0.8))
		# Le toit et ses poteaux.
		var toit := r.translated_local(Vector3(cote * (bord + 2.4), 5.6, 0))
		_boite(Vector3(5.6, 0.25, 17.0), toit, "#e53935" if cote < 0.0 else "#1e88e5")
		for z in [-8.0, 8.0]:
			_boite(Vector3(0.3, 5.6, 0.3), r.translated_local(Vector3(cote * (bord + 4.9), 2.6, z)), "#f5f5f5")
