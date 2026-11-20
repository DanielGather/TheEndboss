class_name DungeonDamageNumbers
extends HitNumberDisplay
## Die Schadenszahlen und Hinweise im Dungeon-Lauf: Jede Zahl ist eine eigene Szene
## (`DamageNumber`) in der Ebene der Welt und spielt ihren Ton (`DungeonAudioCues`). Aus der Welt
## herausgelöst, damit Welt und Trefferanwendung (`DungeonHitApplier`) sie teilen.

var _layer: Node2D
var _scene: PackedScene


static func create(layer: Node2D, number_scene: PackedScene) -> DungeonDamageNumbers:
	var numbers := DungeonDamageNumbers.new()
	numbers._layer = layer
	numbers._scene = number_scene
	return numbers


## Eine Zahl an dieser Stelle, in der Art `kind` (Treffer, Krit, Heilung, Schaden an der Figur).
func show_number(number_position: Vector2, amount: float, kind: DamageNumberKind.Kind) -> void:
	DungeonAudioCues.play_number(kind)
	var number := _scene.instantiate() as DamageNumber
	number.show_number(number_position, amount, kind)
	_layer.add_child(number)


## Ein kurzer Text statt einer Zahl (z. B. der Hinweis auf eine Heilungsreduktion).
func show_hint(hint_position: Vector2, text: String) -> void:
	var hint := _scene.instantiate() as DamageNumber
	hint.show_text(hint_position, text, DamageNumberKind.Kind.HINT)
	_layer.add_child(hint)


## Ein Hinweis in eigener Farbe (z. B. „Truhe!“ in der Farbe ihrer Stufe).
func show_colored_hint(hint_position: Vector2, text: String, text_color: Color) -> void:
	var hint := _scene.instantiate() as DamageNumber
	hint.show_colored_text(hint_position, text, DamageNumberKind.Kind.HINT, text_color)
	_layer.add_child(hint)
