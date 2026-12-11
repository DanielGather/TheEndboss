class_name CarrierMarker
extends RefCounted
## Ein sichtbarer Träger einer Entwicklung (PRD Karten, Builds und Entwicklungen 9.4, Etappe B2):
## wo er steht und welche Art er ist (Eisspiegel, gesammelte Lanze, Pulsstein …). Die Ansicht
## (`SpellCarriersView`) zeichnet ihn nach dem Look seiner Art (`SpellCarriersLook.markers`).

## Die Arten; die Looks stehen in dieser Reihenfolge. Neue nur ans Ende.
enum Kind {
	ICE_MIRROR,
	STORED_LANCE,
	PULSE_STONE,
	BEAM_TOWER,
	BEAM_COLUMN,
	SPIRIT_HORT,
	RUNE_GOLEM,
}

var position: Vector2
var kind: Kind
## Größe relativ zum Look (1 = normal), z. B. für einen Turm, der bald erlischt.
var scale: float = 1.0


static func create(at: Vector2, marker_kind: Kind, marker_scale: float = 1.0) -> CarrierMarker:
	var marker := CarrierMarker.new()
	marker.position = at
	marker.kind = marker_kind
	marker.scale = marker_scale
	return marker
