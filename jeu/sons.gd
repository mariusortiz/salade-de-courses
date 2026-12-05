# Les bruitages du jeu. Il n'y a aucun fichier de son : chaque bruit est fabriqué ici, à partir
# de notes (des ondes) et de souffle (du bruit), un peu comme sur une vieille console.
# Pour jouer un son n'importe où :  Sons.jouer(self, "turbo")
# Le volume se règle dans donnees/reglages.gd (VOLUME_SONS).
extends RefCounted

const R = preload("res://donnees/reglages.gd")

const CADENCE := 22050  # le nombre de mesures par seconde de son

static var _prets := {}  # les sons déjà fabriqués


# Joue un son une fois. parent : n'importe quel nœud de la scène. hauteur : 1 = normal, 2 = plus aigu.
static func jouer(parent: Node, nom: String, volume := 1.0, hauteur := 1.0) -> void:
	if R.VOLUME_SONS <= 0.0 or parent == null or not parent.is_inside_tree():
		return
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = son(nom)
	lecteur.volume_db = linear_to_db(R.VOLUME_SONS * volume)
	lecteur.pitch_scale = hauteur
	lecteur.finished.connect(lecteur.queue_free)
	parent.add_child(lecteur)
	lecteur.play()


# Un son qui tourne en boucle (le moteur, le dérapage) : on règle ensuite son volume et sa hauteur.
static func boucle(parent: Node, nom: String) -> AudioStreamPlayer:
	var lecteur := AudioStreamPlayer.new()
	lecteur.stream = son(nom)
	lecteur.volume_db = -80.0
	parent.add_child(lecteur)
	if R.VOLUME_SONS > 0.0:
		lecteur.play()
	return lecteur


# Règle une boucle : volume de 0 (muet) à 1, hauteur 1 = normale.
static func regler(lecteur: AudioStreamPlayer, volume: float, hauteur := 1.0) -> void:
	lecteur.volume_db = linear_to_db(maxf(0.0001, R.VOLUME_SONS * volume))
	lecteur.pitch_scale = clampf(hauteur, 0.3, 3.0)


static func son(nom: String) -> AudioStreamWAV:
	if not _prets.has(nom):
		_prets[nom] = _fabriquer(nom)
	return _prets[nom]


# ── Les recettes ─────────────────────────────────────────────
# note(de, a, duree, forme) : une note qui glisse d'une hauteur à une autre (en hertz).
# souffle(duree, grave) : du bruit, plus ou moins sourd.

static func _fabriquer(nom: String) -> AudioStreamWAV:
	match nom:
		"moteur":
			return _wav(_moteur(), true)
		"derapage":
			return _wav(_souffle(0.5, 0.35, false), true)
		"clic":
			return _wav(_note(700, 950, 0.06, "carre", 0.35))
		"bip":
			return _wav(_note(520, 520, 0.18, "carre", 0.5))
		"partez":
			return _wav(_note(1040, 1040, 0.5, "carre", 0.5))
		"saut":
			return _wav(_note(260, 620, 0.16, "rond", 0.6))
		"turbo":
			return _wav(_melange(_note(180, 900, 0.5, "scie", 0.4), _souffle(0.5, 0.2, true)))
		"tir":
			return _wav(_note(900, 240, 0.14, "carre", 0.45))
		"touche":
			return _wav(_melange(_note(300, 70, 0.45, "scie", 0.55), _souffle(0.3, 0.5, true)))
		"cagette":
			return _wav(_suite([[660, 0.07], [880, 0.07], [1320, 0.14]], "rond"))
		"bouclier":
			return _wav(_suite([[440, 0.08], [554, 0.08], [660, 0.08], [880, 0.2]], "rond"))
		"jus":
			return _wav(_note(500, 140, 0.3, "rond", 0.6))
		"citron":
			return _wav(_melange(_souffle(0.35, 0.1, true), _note(1400, 500, 0.3, "rond", 0.45)))
		"piment":
			return _wav(_melange(_note(120, 1300, 0.9, "scie", 0.4), _souffle(0.9, 0.3, true)))
		"chataigne":
			return _wav(_note(820, 300, 0.2, "rond", 0.6))
		"tour":
			return _wav(_suite([[784, 0.1], [1047, 0.22]], "carre"))
		"arrivee":
			return _wav(_suite([[523, 0.12], [659, 0.12], [784, 0.12], [1047, 0.4]], "carre"))
		"achat":
			return _wav(_suite([[988, 0.07], [1319, 0.3]], "rond"))
		"boss":
			return _wav(_note(160, 60, 0.6, "scie", 0.6))
	return _wav(_note(440, 440, 0.1, "rond", 0.4))


static func _note(de: float, a: float, duree: float, forme: String, force: float) -> PackedFloat32Array:
	var n := int(duree * CADENCE)
	var onde := PackedFloat32Array()
	onde.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += lerpf(de, a, t) / CADENCE
		var x := fmod(phase, 1.0)
		var v := sin(x * TAU)
		if forme == "carre":
			v = (0.6 if x < 0.5 else -0.6) + v * 0.3
		elif forme == "scie":
			v = (x * 2.0 - 1.0) * 0.7
		# Le son monte très vite, puis s'éteint doucement.
		onde[i] = v * force * minf(1.0, t * 40.0) * (1.0 - t) ** 1.5
	return onde


static func _suite(notes: Array, forme: String) -> PackedFloat32Array:
	var onde := PackedFloat32Array()
	for n in notes:
		onde.append_array(_note(n[0], n[0], n[1], forme, 0.45))
	return onde


# grave : de 0 (un sifflement) à 0.9 (un grondement). eteint : true = le souffle s'éteint à la fin.
static func _souffle(duree: float, grave: float, eteint: bool) -> PackedFloat32Array:
	var n := int(duree * CADENCE)
	var onde := PackedFloat32Array()
	onde.resize(n)
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 11
	var avant := 0.0
	for i in n:
		avant = lerpf(hasard.randf_range(-1.0, 1.0), avant, grave)
		onde[i] = avant * 0.5 * ((1.0 - float(i) / n) if eteint else 1.0)
	if not eteint:
		# Une boucle : la fin se fond dans le début, pour qu'on n'entende pas la couture.
		var fondu := n / 8
		for i in fondu:
			var t := float(i) / fondu
			onde[i] = onde[i] * t + onde[n - fondu + i] * (1.0 - t)
		onde.resize(n - fondu)
	return onde


# Le moteur : un ronronnement grave, qu'on rend plus aigu quand le kart va vite.
static func _moteur() -> PackedFloat32Array:
	var tours := 12  # le nombre de battements dans la boucle
	var n := int(CADENCE * tours / 70.0)
	var onde := PackedFloat32Array()
	onde.resize(n)
	for i in n:
		var x := fmod(float(i) * tours / n, 1.0)
		onde[i] = ((x * 2.0 - 1.0) * 0.35 + sin(x * TAU) * 0.4 + sin(x * TAU * 2.0) * 0.15) * 0.5
	return onde


static func _melange(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var onde := PackedFloat32Array()
	onde.resize(maxi(a.size(), b.size()))
	for i in onde.size():
		onde[i] = (a[i] if i < a.size() else 0.0) + (b[i] if i < b.size() else 0.0)
	return onde


static func _wav(onde: PackedFloat32Array, en_boucle := false) -> AudioStreamWAV:
	var octets := PackedByteArray()
	octets.resize(onde.size() * 2)
	for i in onde.size():
		octets.encode_s16(i * 2, int(clampf(onde[i], -1.0, 1.0) * 32000.0))
	var flux := AudioStreamWAV.new()
	flux.format = AudioStreamWAV.FORMAT_16_BITS
	flux.mix_rate = CADENCE
	flux.stereo = false
	flux.data = octets
	if en_boucle:
		flux.loop_mode = AudioStreamWAV.LOOP_FORWARD
		flux.loop_begin = 0
		flux.loop_end = onde.size()
	return flux
