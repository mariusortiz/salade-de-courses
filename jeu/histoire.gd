# L'histoire : où en est le joueur. C'est gardé sur l'appareil, dans le même fichier que
# les défis, sous la clé « histoire » :
#   battus    le nombre de boss battus (c'est aussi le numéro du chapitre à jouer)
#   qualifie  le numéro du chapitre dont on a réussi la course (on peut défier son boss), ou -1
extends RefCounted

const Defi = preload("res://jeu/defi.gd")
const H = preload("res://donnees/histoire.gd")


static func _etat() -> Dictionary:
	var etat = Defi._lire().get("histoire", {})
	return etat if etat is Dictionary else {}


static func _noter(cle: String, valeur: int) -> void:
	var tout: Dictionary = Defi._lire()
	var etat := _etat()
	etat[cle] = valeur
	tout["histoire"] = etat
	Defi._ecrire(tout)


static func battus() -> int:
	return clampi(int(_etat().get("battus", 0)), 0, H.CHAPITRES.size())


# Le chapitre est-il ouvert ? Il faut avoir battu tous les boss d'avant.
static func ouvert(chapitre: int) -> bool:
	return chapitre <= battus()


# A-t-on déjà réussi la course de ce chapitre ? Alors on peut défier son boss tout de suite.
static func qualifie(chapitre: int) -> bool:
	return int(_etat().get("qualifie", -1)) == chapitre or chapitre < battus()


static func noter_la_course(chapitre: int) -> void:
	_noter("qualifie", chapitre)


# Note un boss battu. Répond true si c'est la première fois.
static func noter_le_boss(chapitre: int) -> bool:
	if chapitre < battus():
		return false
	_noter("battus", chapitre + 1)
	return true
