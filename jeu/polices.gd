# Les polices du jeu (dossier polices/) : Fredoka pour les textes, Lilita One pour les titres.
# Elles sont libres (licence OFL, voir les fichiers OFL du dossier).
extends RefCounted

const CORPS := "res://polices/Fredoka.ttf"
const TITRE := "res://polices/LilitaOne-Regular.ttf"

static var _faites := {}


# Fredoka, plus ou moins épaisse : 400 = normale, 700 = grasse.
static func _fredoka(poids: int) -> Font:
	if not _faites.has(poids):
		var police := FontVariation.new()
		if ResourceLoader.exists(CORPS):
			police.base_font = load(CORPS)
			police.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): poids}
		else:
			police.variation_embolden = (poids - 400) / 350.0  # sans le fichier : la police de Godot, épaissie
		_faites[poids] = police
	return _faites[poids]


# La police des textes.
static func corps() -> Font:
	return _fredoka(500)


# La même, en gras : les boutons, les petits titres.
static func gras() -> Font:
	return _fredoka(700)


# La police des grands titres.
static func titre() -> Font:
	return load(TITRE) if ResourceLoader.exists(TITRE) else gras()
