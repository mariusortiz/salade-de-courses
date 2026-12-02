# Les modèles 3D du dossier modeles/ : des arbres, des rochers, des légumes, des poissons...
# Ils viennent de packs gratuits et libres (voir modeles/CREDITS.md).
# Un nom de modèle s'écrit "dossier/Fichier", sans le « .glb » : par exemple "nature/PineTree_1".
extends RefCounted

static var _connus := {}  # le nom → [le maillage, la place de son nœud dans le fichier]


# Le maillage d'un modèle, et la transformation à lui appliquer pour qu'il soit debout et à la bonne taille.
static func maillage(nom: String) -> Array:
	if _connus.has(nom):
		return _connus[nom]
	var trouve: Array = [null, Transform3D.IDENTITY]
	var chemin := "res://modeles/%s.glb" % nom
	if ResourceLoader.exists(chemin):
		var scene: Node3D = load(chemin).instantiate()
		var porteurs := scene.find_children("*", "MeshInstance3D", true, false)
		if not porteurs.is_empty():
			var porteur: MeshInstance3D = porteurs[0]
			var place := Transform3D.IDENTITY
			var noeud: Node = porteur
			while noeud != scene and noeud != null:
				place = (noeud as Node3D).transform * place
				noeud = noeud.get_parent()
			trouve = [porteur.mesh, scene.transform * place]
		scene.free()
	else:
		push_warning("Modèle introuvable : %s" % chemin)
	_connus[nom] = trouve
	return trouve


# Pose beaucoup de modèles d'un coup (c'est bien plus rapide que de les poser un par un).
# poses : une liste de [nom du modèle, où le poser (Transform3D)].
static func semer(parent: Node3D, poses: Array, ombres := true) -> void:
	var par_modele := {}
	for pose in poses:
		if not par_modele.has(pose[0]):
			par_modele[pose[0]] = []
		par_modele[pose[0]].append(pose[1])
	for nom in par_modele:
		var modele := maillage(nom)
		if modele[0] == null:
			continue
		var places: Array = par_modele[nom]
		var lot := MultiMesh.new()
		lot.transform_format = MultiMesh.TRANSFORM_3D
		lot.mesh = modele[0]
		lot.instance_count = places.size()
		for i in places.size():
			lot.set_instance_transform(i, places[i] * modele[1])
		var visible := MultiMeshInstance3D.new()
		visible.multimesh = lot
		if not ombres:
			visible.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(visible)


# Pose un seul modèle. ou : sa position, sa rotation et sa taille.
static func poser(parent: Node3D, nom: String, ou: Transform3D) -> MeshInstance3D:
	var modele := maillage(nom)
	var m := MeshInstance3D.new()
	m.mesh = modele[0]
	m.transform = ou * modele[1]
	parent.add_child(m)
	return m


# Un modèle qui bouge tout seul (un poisson qui nage) : on garde tout le fichier, avec son animation.
# animation : un mot du nom de l'animation à jouer en boucle, par exemple "Swim".
static func anime(parent: Node3D, nom: String, animation: String) -> Node3D:
	var chemin := "res://modeles/%s.glb" % nom
	if not ResourceLoader.exists(chemin):
		push_warning("Modèle introuvable : %s" % chemin)
		return Node3D.new()
	var scene: Node3D = load(chemin).instantiate()
	parent.add_child(scene)
	var lecteurs := scene.find_children("*", "AnimationPlayer", true, false)
	if not lecteurs.is_empty():
		var lecteur: AnimationPlayer = lecteurs[0]
		for a in lecteur.get_animation_list():
			if animation.to_lower() in a.to_lower():
				lecteur.get_animation(a).loop_mode = Animation.LOOP_LINEAR
				lecteur.play(a)
				break
	return scene


# Une transformation toute prête : une position, un angle (en radians) et une taille.
static func ici(ou: Vector3, angle := 0.0, taille := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * taille), ou)
