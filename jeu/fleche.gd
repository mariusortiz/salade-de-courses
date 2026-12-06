# Une flèche dessinée (un triangle), toujours au milieu de sa case.
# On la dessine nous-mêmes parce que les polices du jeu n'ont pas de flèches : dans un navigateur,
# une flèche écrite comme une lettre s'affiche n'importe comment.
extends Control

var vers := Vector2.RIGHT      # la direction de la pointe
var taille := 20.0             # du milieu jusqu'à la pointe
var couleur := Color.WHITE
var contour := Color(0, 0, 0, 0)  # transparent = pas de contour


static func creer(direction: Vector2, grandeur: float, encre: Color, bord := Color(0, 0, 0, 0)) -> Control:
	var fleche: Control = load("res://jeu/fleche.gd").new()
	fleche.vers = direction
	fleche.taille = grandeur
	fleche.couleur = encre
	fleche.contour = bord
	fleche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return fleche


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var milieu := size / 2.0
	var cote := vers.orthogonal()
	var points := PackedVector2Array([
		milieu + vers * taille,
		milieu - vers * taille * 0.7 + cote * taille * 0.95,
		milieu - vers * taille * 0.7 - cote * taille * 0.95,
	])
	if contour.a > 0.0:
		var ferme := points.duplicate()
		ferme.append(points[0])
		draw_polyline(ferme, contour, taille * 0.35, true)
		for p in points:
			draw_circle(p, taille * 0.175, contour)
	draw_colored_polygon(points, couleur)
