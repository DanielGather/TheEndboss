class_name PassiveSocketGem
extends RefCounted
## Das Relikt in einer Fassung des Passivbaums, wie die Ansicht es zeigt: die Farbe des Steins und
## die Zeilen für den Infokasten (Name mit Wurf, dann die Wirkung).

var color: Color = Color.WHITE
var lines: Array[String] = []


static func create(gem_color: Color, gem_lines: Array[String]) -> PassiveSocketGem:
	var gem := PassiveSocketGem.new()
	gem.color = gem_color
	gem.lines = gem_lines
	return gem
