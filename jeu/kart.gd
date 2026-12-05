# Un kart : une boule qui roule vraiment sur la piste (c'est le moteur physique
# qui gère les pentes, les sauts et les chocs), avec le fruit posé dessus.
extends Node3D

signal tire(kart: Node3D)   # le kart lance un pépin
signal verse(kart: Node3D)  # le kart verse une flaque de jus
signal pose(kart: Node3D)   # le kart pose une peau de banane
signal foudre(kart: Node3D) # le kart lance un éclair sur tous les autres

const R = preload("res://donnees/reglages.gd")
const Fruit = preload("res://jeu/fruit.gd")
const Coupes = preload("res://donnees/coupes.gd")

const RAYON := 0.9

var rayon_touche := 1.7   # à quelle distance un pépin touche ce kart

var pilote: Dictionary
var piste: Node3D
var humain := false
var auto := true          # true = conduit par l'ordinateur
var actif := false        # false pendant le compte à rebours
var commande := Vector2.ZERO  # x = volant (-1 gauche, 1 droite), y = gaz (-1 à 1)
var bouton_derapage := false
var bouton_saut := false
var bouton_tir := false
var bouton_objet := false
var bouton_boost := false

var vmax := 30.0
var acceleration := 20.0
var braquage := 2.2

var boule: RigidBody3D
var visuel: Node3D
var cap := 0.0            # direction du kart, en radians
var vitesse := 0.0
var turbo := 0.0
var reserve := 0.0        # la jauge de boost : 0 = vide, 1 = pleine
var booste := false       # true = on est en train de vider la jauge
var vol := 0.0            # depuis combien de secondes on est en l'air
var flammes: Array = []   # les flammes du pot d'échappement, pendant un turbo
var trainee: CPUParticles3D  # les étincelles d'un pilote légendaire
var fumee: CPUParticles3D    # la fumée des pneus, quand on dérape
var au_sol := false
var normale := Vector3.UP # l'inclinaison du sol sous le kart
var penche := 0.0

var derapage := 0.0       # 0 = non, -1 = dérapage à gauche, 1 = à droite
var charge := 0.0         # depuis combien de secondes on dérape
var travers := 0.0        # l'angle du kart mis en travers
var etincelles: Array = []
var lueur := StandardMaterial3D.new()

var pepins := 0           # combien de pépins on peut tirer
var objet := ""           # le bonus gardé en réserve : "turbo", "bouclier", "jus" ou "" (rien)
var annonce := ""         # le texte à montrer au joueur quand il ramasse un bonus
var annonce_temps := 0.0
var bouclier := 0.0       # secondes de bouclier qui restent
var dores := false        # true = ses pépins sont dorés (un cadeau des coupes)
var toupie := 0.0         # secondes de tête-à-queue qui restent
var englue := 0.0         # secondes de ralentissement dans le jus qui restent
var foudroye := 0.0       # secondes pendant lesquelles on est tout petit, après un éclair
var fusee := 0.0          # secondes de fusée qui restent
var taille_vue := 1.0     # la taille du kart à l'écran (plus petit quand on est foudroyé)
var repos_saut := 0.0
# Ce que le joueur a fait pendant la course, pour les défis.
var touches := 0          # obstacles touchés
var tirs := 0             # adversaires touchés avec un pépin
var cagettes := 0         # cagettes ramassées
var glisses := 0          # turbos gagnés en dérapant
var elimine := false      # sorti de la course (épreuves Élimination et Patate chaude)
var score := 0            # les graines ramassées pendant une chasse aux graines
var bonus_vitesse := 1.0  # celui qui porte la patate va plus vite
var proie: Node3D         # l'ordinateur qui porte la patate poursuit ce kart
var sur_raccourci := false
var protege := 0.0        # secondes pendant lesquelles un obstacle ne peut plus nous toucher
var tir_avant := false
var saut_avant := false
var objet_avant := false
var bulle: MeshInstance3D
var modele: Node3D
var volant_vu := 0.0
var adversaires: Array = []  # tous les karts de la course
var attente_ordi := 3.0

var position_piste := 0.0 # où est le kart sur le tour, en mètres depuis le départ
var distance := 0.0       # distance totale parcourue depuis la ligne de départ
var arrivee := -1.0       # temps à l'arrivée (-1 = pas encore arrivé)
var cote := 0.0           # les ordinateurs ne roulent pas tous au milieu
var temps_perdu := 0.0

# Pour les essais automatiques.
var retours := 0
var vitesse_max := 0.0
var hauteur_max := 0.0


func preparer(le_pilote: Dictionary, la_piste: Node3D, est_humain: bool, vehicule: Dictionary = {}) -> void:
	pilote = le_pilote
	piste = la_piste
	humain = est_humain
	auto = not est_humain

	var niveau: float = 1.0 if humain else piste.niveau_ordis * randf_range(0.95, 1.03)
	# Les points du pilote, plus ou moins ceux de son véhicule.
	vmax = (26.0 + (pilote["vitesse"] + vehicule.get("vitesse", 0)) * 1.5) * niveau
	acceleration = 12.0 + (pilote["acceleration"] + vehicule.get("acceleration", 0)) * 4.0
	braquage = 1.5 + (pilote["maniabilite"] + vehicule.get("maniabilite", 0)) * 0.25
	cote = randf_range(-0.3, 0.3) * piste.largeur
	_fabriquer(vehicule)


# Fabrique le corps du kart (la boule qui roule) et son apparence.
func _fabriquer(vehicule: Dictionary) -> void:
	boule = RigidBody3D.new()
	var forme := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RAYON
	forme.shape = sphere
	boule.add_child(forme)
	var glisse := PhysicsMaterial.new()
	glisse.friction = 0.0
	glisse.bounce = 0.0
	boule.physics_material_override = glisse
	boule.gravity_scale = R.GRAVITE * piste.ambiance["gravite"]
	boule.collision_layer = 2    # les karts
	boule.collision_mask = 1 | 2 # se cognent au décor et entre eux
	boule.continuous_cd = true
	add_child(boule)

	visuel = Node3D.new()
	modele = _apparence(vehicule)
	visuel.add_child(modele)
	add_child(visuel)

	_creer_la_bulle()
	_creer_les_flammes(Vector3(0.42, 0.5, 1.55))
	if pilote.has("trainee"):
		_creer_la_trainee(Vector3(0, 0.5, 1.5), pilote["trainee"])
	_creer_la_fumee()

	# Les étincelles du dérapage, sous les roues arrière.
	lueur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var etincelle := SphereMesh.new()
	etincelle.radius = 0.22
	etincelle.height = 0.44
	for x in [-0.8, 0.8]:
		var m := MeshInstance3D.new()
		m.mesh = etincelle
		m.material_override = lueur
		m.position = Vector3(x, 0.15, 1.15)
		m.visible = false
		visuel.add_child(m)
		etincelles.append(m)


# Le fruit dans son véhicule. Un boss a une autre apparence (voir boss.gd).
func _apparence(vehicule: Dictionary) -> Node3D:
	return Fruit.creer(pilote, vehicule)


# Deux flammes à l'arrière, qu'on ne voit que pendant un turbo.
func _creer_les_flammes(ou: Vector3) -> void:
	var feu := StandardMaterial3D.new()
	feu.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	feu.albedo_color = Color(R.COULEUR_BOOST[1])
	var coeur := StandardMaterial3D.new()
	coeur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	coeur.albedo_color = Color(R.COULEUR_BOOST[0])
	var forme := CylinderMesh.new()
	forme.top_radius = 0.17
	forme.bottom_radius = 0.0
	forme.height = 0.85
	forme.radial_segments = 8
	for x: float in [-ou.x, ou.x]:
		var flamme := Node3D.new()
		flamme.position = Vector3(x, ou.y, ou.z)
		flamme.rotation.x = -PI / 2.0  # la pointe vers l'arrière
		flamme.visible = false
		visuel.add_child(flamme)
		for couche in [[feu, 1.0], [coeur, 0.55]]:
			var m := MeshInstance3D.new()
			m.mesh = forme
			m.material_override = couche[0]
			m.scale = Vector3.ONE * couche[1]
			m.position.y = -0.42 * couche[1]
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			flamme.add_child(m)
		flammes.append(flamme)


# La fumée des pneus : de petits nuages blancs derrière le kart, quand il dérape ou qu'il part en tête-à-queue.
func _creer_la_fumee() -> void:
	var blanc := StandardMaterial3D.new()
	blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blanc.albedo_color = Color(1, 1, 1, 0.45)
	blanc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var nuage := SphereMesh.new()
	nuage.radius = 0.3
	nuage.height = 0.6
	nuage.radial_segments = 8
	nuage.rings = 4
	nuage.material = blanc
	fumee = CPUParticles3D.new()
	fumee.mesh = nuage
	fumee.amount = 16
	fumee.lifetime = 0.6
	fumee.local_coords = false
	fumee.direction = Vector3.UP
	fumee.spread = 50.0
	fumee.initial_velocity_min = 0.8
	fumee.initial_velocity_max = 2.2
	fumee.gravity = Vector3(0, 1.5, 0)
	fumee.scale_amount_min = 0.5
	fumee.scale_amount_max = 1.4
	fumee.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fumee.emission_box_extents = Vector3(0.8, 0.1, 0.2)
	fumee.position = Vector3(0, 0.25, 1.1)
	fumee.emitting = false
	fumee.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visuel.add_child(fumee)


# La traînée d'étincelles d'un pilote légendaire.
# couleurs : chaque étincelle prend une couleur au hasard dans cette liste.
func _creer_la_trainee(ou: Vector3, couleurs: Array) -> void:
	var dore := StandardMaterial3D.new()
	dore.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dore.vertex_color_use_as_albedo = true
	var grain := SphereMesh.new()
	grain.radius = 0.09
	grain.height = 0.18
	grain.radial_segments = 6
	grain.rings = 3
	grain.material = dore
	trainee = CPUParticles3D.new()
	trainee.mesh = grain
	var melange := Gradient.new()
	melange.offsets = PackedFloat32Array(range(couleurs.size()).map(func(i): return i / maxf(couleurs.size() - 1.0, 1.0)))
	melange.colors = PackedColorArray(couleurs.map(func(c): return Color(c)))
	trainee.color_initial_ramp = melange
	trainee.amount = 40
	trainee.lifetime = 0.9
	trainee.local_coords = false  # les étincelles restent là où elles sont nées
	trainee.direction = Vector3.UP
	trainee.spread = 60.0
	trainee.initial_velocity_min = 0.5
	trainee.initial_velocity_max = 2.0
	trainee.gravity = Vector3(0, -1.5, 0)
	trainee.scale_amount_min = 0.4
	trainee.scale_amount_max = 1.3
	trainee.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trainee.emission_sphere_radius = 0.5
	trainee.position = ou
	trainee.emitting = false
	visuel.add_child(trainee)


# La bulle du bouclier.
func _creer_la_bulle() -> void:
	var savon := StandardMaterial3D.new()
	savon.albedo_color = Color(0.5, 0.9, 1.0, 0.35)
	savon.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var sphere_bulle := SphereMesh.new()
	sphere_bulle.radius = 1.9
	sphere_bulle.height = 3.8
	bulle = MeshInstance3D.new()
	bulle.mesh = sphere_bulle
	bulle.material_override = savon
	bulle.position = Vector3(0, 1.0, 0)
	bulle.visible = false
	visuel.add_child(bulle)


# Pose le kart sur la piste, à une distance du départ et décalé sur le côté.
func placer(distance_piste: float, decalage: float) -> void:
	var r: Transform3D = piste.repere(distance_piste)
	var ou := r.origin + r.basis.x * decalage + Vector3.UP * (RAYON + 0.1)
	boule.position = ou
	if boule.is_inside_tree():
		PhysicsServer3D.body_set_state(boule.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, ou))
	boule.linear_velocity = Vector3.ZERO
	boule.angular_velocity = Vector3.ZERO
	var avant := -r.basis.z
	cap = atan2(-avant.x, -avant.z)
	vitesse = 0.0
	temps_perdu = 0.0
	position_piste = fposmod(distance_piste, piste.longueur)


func ou_suis_je() -> Vector3:
	return boule.global_position


func tour() -> int:
	return int(floor(distance / piste.longueur)) + 1


# La direction vers l'avant du kart, couchée sur le sol.
func devant() -> Vector3:
	var direction := Vector3(-sin(cap), 0, -cos(cap))
	return (direction - normale * direction.dot(normale)).normalized()


# ── Les bonus ────────────────────────────────────────────────

# Le kart roule sur une cagette : il gagne une chose au hasard.
func ramasser() -> void:
	cagettes += 1
	remplir(R.BOOST_CAGETTE)
	var bonus: String = R.BONUS.pick_random()
	if bonus == "pepins" or objet != "":
		# Si on a déjà un objet en réserve, on gagne des pépins à la place.
		pepins = mini(R.PEPINS_MAXIMUM, pepins + R.PEPINS_PAR_BONUS)
		annonce = "+%d pépins" % R.PEPINS_PAR_BONUS
	else:
		objet = bonus
		annonce = {"turbo": "Turbo !", "bouclier": "Bouclier !", "jus": "Jus !", "banane": "Peau de banane !",
			"eclair": "Éclair !", "fusee": "Fusée !"}.get(bonus, bonus)
	annonce_temps = 1.5
	attente_ordi = randf_range(1.5, 5.0)


# Ajoute du boost dans la jauge (1 = une jauge entière).
func remplir(combien: float) -> void:
	reserve = clampf(reserve + combien, 0.0, 1.0)


# Le boost : tant qu'on tient le bouton et qu'il reste de la jauge, le kart est en turbo.
func _gerer_le_boost(dt: float, bloque: bool) -> void:
	# Un ordinateur attend d'avoir une bonne réserve, puis la vide d'un coup.
	var envie := (booste or reserve >= 0.6) if auto else bouton_boost
	var veut := actif and envie and not bloque
	if booste:
		booste = veut and reserve > 0.0
	elif veut and reserve >= R.BOOST_MINIMUM:
		booste = true
	if booste:
		reserve = maxf(0.0, reserve - dt / R.BOOST_DUREE)
		turbo = maxf(turbo, 0.12)


func _tirer() -> void:
	if pepins > 0:
		pepins -= 1
		tire.emit(self)


func _utiliser_objet() -> void:
	match objet:
		"turbo":
			turbo = R.TURBO_DUREE
		"bouclier":
			bouclier = R.BOUCLIER_DUREE
		"jus":
			verse.emit(self)
		"banane":
			pose.emit(self)
		"eclair":
			foudre.emit(self)
		"fusee":
			fusee = R.FUSEE_DUREE
	objet = ""


# Un éclair lancé par un autre : on devient tout petit et on ralentit, sauf avec un bouclier ou en fusée.
func foudroyer() -> void:
	if bouclier <= 0.0 and fusee <= 0.0 and arrivee < 0.0:
		foudroye = R.ECLAIR_DUREE


# Le kart reçoit un pépin : tête-à-queue, sauf si le bouclier le protège.
# Un pépin doré fait éclater le bouclier et fait quand même faire un tête-à-queue, plus long.
func recevoir_pepin(dore := false) -> void:
	if fusee > 0.0:
		return  # rien n'arrête une fusée
	if bouclier > 0.0:
		bouclier = 0.0  # le bouclier éclate
		if not dore:
			return
	if toupie <= 0.0:
		toupie = R.TETE_A_QUEUE * (Coupes.PEPIN_DORE_TOUPIE if dore else 1.0)
		derapage = 0.0


# Le kart touche un obstacle : tête-à-queue, sauf si le bouclier le protège.
# Ensuite il est tranquille quelques secondes, le temps de repartir.
# Sort le kart de la course : il disparaît et ne bouge plus.
func eliminer() -> void:
	elimine = true
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	_ranger()


func _ranger() -> void:
	boule.freeze = true
	boule.collision_layer = 0
	boule.collision_mask = 0
	boule.global_position = Vector3(0, -1000, 0)


func heurter() -> void:
	if protege > 0.0 or fusee > 0.0:
		return
	protege = R.TETE_A_QUEUE + 2.0
	touches += 1
	if bouclier > 0.0:
		bouclier = 0.0
	else:
		toupie = R.TETE_A_QUEUE
		derapage = 0.0


# Le kart roule dans une flaque de jus : il est ralenti, sauf avec un bouclier.
func rouler_dans_le_jus() -> void:
	if bouclier <= 0.0 and fusee <= 0.0:
		englue = 1.0


# L'ordinateur utilise ses bonus : l'objet après quelques secondes,
# les pépins quand un autre kart est juste devant lui.
func _bonus_de_l_ordi(dt: float) -> void:
	attente_ordi -= dt
	if attente_ordi > 0.0 or not R.ORDIS_UTILISENT_BONUS or not piste.niveau.get("bonus", true) or arrivee >= 0.0:
		return
	if objet != "":
		_utiliser_objet()
		attente_ordi = 2.0
	elif pepins > 0:
		var avant := devant()
		for k in adversaires:
			var vers: Vector3 = k.ou_suis_je() - ou_suis_je()
			var loin := vers.length()
			if k != self and loin > 4.0 and loin < 30.0 and avant.dot(vers / loin) > 0.97:
				_tirer()
				attente_ordi = 1.5
				break


# Les bonus et les ennuis : le bouclier, le jus, le tête-à-queue, les boutons pour tirer
# et pour utiliser l'objet. Répond true pendant un tête-à-queue.
func _gerer_les_bonus(dt: float) -> bool:
	bouclier = maxf(0.0, bouclier - dt)
	englue = maxf(0.0, englue - dt)
	foudroye = maxf(0.0, foudroye - dt)
	fusee = maxf(0.0, fusee - dt)
	if fusee > 0.0:
		turbo = maxf(turbo, 0.15)
	annonce_temps = maxf(0.0, annonce_temps - dt)
	repos_saut = maxf(0.0, repos_saut - dt)
	protege = maxf(0.0, protege - dt)
	var en_toupie := toupie > 0.0
	toupie = maxf(0.0, toupie - dt)
	if en_toupie:
		pass
	elif actif and auto:
		_bonus_de_l_ordi(dt)
	elif actif:
		if bouton_tir and not tir_avant:
			_tirer()
		if bouton_objet and not objet_avant:
			_utiliser_objet()
	tir_avant = bouton_tir
	objet_avant = bouton_objet
	return en_toupie


func _physics_process(dt: float) -> void:
	_avancer(dt)


func _process(dt: float) -> void:
	_dessiner(dt)


# La conduite, soixante fois par seconde.
func _avancer(dt: float) -> void:
	var ici := boule.global_position

	# Qu'y a-t-il sous les roues ?
	var rayon := PhysicsRayQueryParameters3D.create(ici, ici + Vector3.DOWN * (RAYON + 0.4), 1)
	var touche := get_world_3d().direct_space_state.intersect_ray(rayon)
	au_sol = not touche.is_empty()
	var sol := ""
	if au_sol:
		normale = normale.lerp(touche["normal"], minf(1.0, dt * 12.0)).normalized()
		sol = touche["collider"].get_meta("sol", "")
	else:
		normale = normale.lerp(Vector3.UP, minf(1.0, dt * 2.0)).normalized()

	var volant := 0.0
	var gaz := 0.0
	if actif:
		# En fusée, le kart suit la route tout seul.
		var ordre := _pilote_auto() if auto or fusee > 0.0 else commande
		volant = ordre.x
		gaz = ordre.y

	var en_toupie := _gerer_les_bonus(dt)
	if en_toupie:
		volant = 0.0
		gaz = 0.0

	# Le saut : seulement quand on touche le sol.
	# On saute au moment où on appuie : tenir le bouton ne fait pas sauter encore et encore.
	var saute := actif and not auto and bouton_saut and not saut_avant and au_sol and repos_saut <= 0.0 and not en_toupie
	saut_avant = bouton_saut
	if saute:
		repos_saut = 0.5

	# Les turbos.
	for t in piste.turbos:
		if au_sol and not sur_raccourci and absf(wrapf(position_piste - t, -piste.longueur / 2.0, piste.longueur / 2.0)) < 3.0:
			turbo = R.TURBO_DUREE
	_gerer_le_boost(dt, en_toupie)
	turbo = maxf(0.0, turbo - dt)

	# Le temps passé en l'air remplit la jauge de boost, quand on retombe.
	if au_sol:
		if vol > 0.35:
			remplir(R.BOOST_VOL * minf(vol, 2.5))
		vol = 0.0
	elif actif:
		vol += dt

	# Le dérapage : on appuie sur le bouton en tournant, le kart se met en travers.
	# Plus on tient longtemps, plus le turbo est fort quand on relâche.
	var bouton := actif and not auto and bouton_derapage
	if derapage == 0.0:
		if bouton and au_sol and absf(volant) > 0.3 and vitesse > vmax * 0.5:
			derapage = signf(volant)
			charge = 0.0
	elif not bouton or vitesse < vmax * 0.3 or en_toupie:
		if not bouton and charge >= R.DERAPAGE_GRAND_TURBO:
			turbo = R.TURBO_DUREE
			glisses += 1
		elif not bouton and charge >= R.DERAPAGE_PETIT_TURBO:
			turbo = R.TURBO_DUREE * 0.5
			glisses += 1
		derapage = 0.0
	elif au_sol:
		charge += dt
		remplir(R.BOOST_DERAPAGE * dt)
	if derapage != 0.0:
		volant = derapage * 0.6 + volant * 0.5  # on tourne toujours du côté du dérapage
	travers = lerpf(travers, derapage * 0.45, minf(1.0, dt * 8.0))
	var niveau := 0 if derapage == 0.0 else (2 if charge >= R.DERAPAGE_GRAND_TURBO else (1 if charge >= R.DERAPAGE_PETIT_TURBO else 0))
	lueur.albedo_color = Color(R.COULEUR_ETINCELLES[niveau])
	for e in etincelles:
		e.visible = derapage != 0.0
		e.scale = Vector3.ONE * (0.6 + 0.4 * niveau + 0.15 * sin(charge * 40.0))

	# La vitesse. On ne change que la vitesse vers l'avant : la gravité et les chocs
	# restent gérés par le moteur physique.
	var direction := Vector3(-sin(cap), 0, -cos(cap))
	if au_sol:
		var avant := (direction - normale * direction.dot(normale)).normalized()
		var v := boule.linear_velocity
		var v_avant := v.dot(avant)
		var v_haut := v.dot(normale)
		var v_cote := v - avant * v_avant - normale * v_haut

		var limite := vmax * bonus_vitesse * (R.HERBE if sol == "herbe" else 1.0)
		if englue > 0.0:
			limite *= R.JUS_RALENTI
		if foudroye > 0.0:
			limite *= R.ECLAIR_RALENTI
		if fusee > 0.0:
			limite *= R.FUSEE_FORCE
		if en_toupie:
			limite *= 0.2
		if saute:
			v_haut = maxf(v_haut, 0.0) + R.SAUT_FORCE * sqrt(piste.ambiance["gravite"])
		if turbo > 0.0:
			limite *= R.TURBO_FORCE
			gaz = 1.0
		if gaz > 0.0:
			if v_avant < limite:
				v_avant = minf(limite, v_avant + acceleration * gaz * (3.0 if turbo > 0.0 else 1.0) * dt)
		elif gaz < 0.0:
			v_avant = maxf(-vmax * 0.35, v_avant - 30.0 * dt)
		else:
			v_avant = move_toward(v_avant, 0.0, 8.0 * dt)
		if v_avant > limite:
			v_avant = maxf(limite, v_avant - (60.0 if en_toupie else 30.0) * dt)

		v_cote *= exp(-R.ADHERENCE * piste.ambiance["adherence"] * (R.DERAPAGE_GLISSE if derapage != 0.0 else 1.0) * dt)
		boule.linear_velocity = avant * v_avant + v_cote + normale * v_haut
		vitesse = v_avant

	# Le volant. On tourne moins bien à l'arrêt et en l'air.
	var prise := clampf(absf(vitesse) / 8.0, 0.0, 1.0) * (1.0 if vitesse >= 0.0 else -1.0)
	if not au_sol:
		prise *= 0.4
	cap -= volant * braquage * prise * dt
	penche = lerpf(penche, volant * prise * 0.12, minf(1.0, dt * 8.0))
	volant_vu = volant

	# Où en est-on sur le tour ?
	var p: float = piste.courbe.get_closest_offset(ici)
	var venait_d_un_raccourci := sur_raccourci
	sur_raccourci = au_sol and touche["collider"].has_meta("raccourci")
	if sur_raccourci:
		# Sur un raccourci, on avance plus vite que la route : on compte la route qu'il remplace.
		var raccourci: Dictionary = piste.raccourcis[touche["collider"].get_meta("raccourci")]
		var fait: float = raccourci["courbe"].get_closest_offset(ici) / raccourci["longueur"]
		p = fposmod(raccourci["de"] + fait * raccourci["remplace"], piste.longueur)
	var avance := wrapf(p - position_piste, -piste.longueur / 2.0, piste.longueur / 2.0)
	# Entre la route et un raccourci, le compte peut sauter un peu : on le permet.
	var saut_permis := 30.0 if sur_raccourci or venait_d_un_raccourci else 15.0
	var perdu := absf(avance) > saut_permis or ici.y < -5.0 or (au_sol and sol == "herbe")
	if not perdu:
		distance += avance
		position_piste = p
	if actif and auto and absf(vitesse) < 2.0:
		perdu = true  # un ordinateur coincé contre une barrière
	temps_perdu = temps_perdu + dt if perdu else 0.0
	if temps_perdu > 2.0:
		retours += 1
		placer(position_piste, 0.0)  # retour sur la piste
	vitesse_max = maxf(vitesse_max, vitesse)
	hauteur_max = maxf(hauteur_max, ici.y - piste.courbe.sample_baked(position_piste).y)


func _dessiner(dt: float) -> void:
	# Le fruit suit la boule, tourné dans la direction du kart et incliné comme le sol.
	var direction := Vector3(-sin(cap), 0, -cos(cap))
	var avant := (direction - normale * direction.dot(normale)).normalized()
	var droite := avant.cross(normale).normalized()
	var tete_a_queue := toupie / R.TETE_A_QUEUE * TAU * 2.0  # deux tours sur soi-même
	var base := Basis(droite, normale, -avant).rotated(avant, -penche).rotated(normale, -travers + tete_a_queue)
	taille_vue = lerpf(taille_vue, 0.55 if foudroye > 0.0 else 1.0, minf(1.0, dt * 8.0))
	visuel.global_transform = Transform3D(base.scaled(Vector3.ONE * taille_vue), boule.global_position - normale * RAYON)
	bulle.visible = bouclier > 0.0
	_animer_les_flammes()

	# Les roues tournent, et celles de devant suivent le volant.
	for roue in modele.get_meta("roues", []):
		roue.rotate_x(-vitesse * dt / 0.34)
	for pivot in modele.get_meta("directrices", []):
		pivot.rotation.y = lerpf(pivot.rotation.y, -volant_vu * 0.45, minf(1.0, dt * 10.0))


func _animer_les_flammes() -> void:
	if trainee != null:
		trainee.emitting = absf(vitesse) > 4.0
	if fumee != null:
		fumee.emitting = au_sol and (derapage != 0.0 or toupie > 0.0)
	for flamme in flammes:
		flamme.visible = turbo > 0.0
		flamme.scale = Vector3.ONE * (1.0 + 0.25 * sin(Time.get_ticks_msec() * 0.05 + flamme.position.x))


# L'ordinateur vise un point un peu plus loin sur la piste.
func _pilote_auto() -> Vector2:
	var cible: Transform3D = piste.repere(position_piste + 8.0 + absf(vitesse) * 0.35)
	# Il se décale s'il y a un obstacle devant lui.
	var voie := cote
	# Pendant une chasse aux graines, il vise la graine la plus proche devant lui.
	var plus_pres := 32.0
	for g in piste.graines:
		var devant_moi := wrapf(g["distance"] - position_piste, -piste.longueur / 2.0, piste.longueur / 2.0)
		if g["noeud"].visible and devant_moi > 6.0 and devant_moi < plus_pres:
			plus_pres = devant_moi
			voie = g["voie"]
	var bord: float = piste.largeur / 2.0 - 1.5
	for o in piste.obstacles:
		var devant_moi := wrapf(o["distance"] - position_piste, -piste.longueur / 2.0, piste.longueur / 2.0)
		if devant_moi > 0.0 and devant_moi < 30.0 and absf(o["voie"] - voie) < 3.2:
			voie = o["voie"] + (3.8 if voie >= o["voie"] else -3.8)
			if absf(voie) > bord:
				voie = o["voie"] - signf(voie) * 3.8
	var vers := cible.origin + cible.basis.x * voie - boule.global_position
	# Avec la patate chaude, il fonce sur le kart le plus proche devant lui.
	if proie != null and is_instance_valid(proie) and not proie.elimine:
		var vers_la_proie: Vector3 = proie.ou_suis_je() - boule.global_position
		if vers_la_proie.length() < 28.0 and devant().dot(vers_la_proie.normalized()) > 0.3:
			vers = vers_la_proie
	var ecart := wrapf(atan2(-vers.x, -vers.z) - cap, -PI, PI)
	var trop_vite := absf(ecart) > 0.6 and vitesse > vmax * 0.6
	return Vector2(clampf(-ecart * 3.0, -1.0, 1.0), -1.0 if trop_vite else 1.0)
