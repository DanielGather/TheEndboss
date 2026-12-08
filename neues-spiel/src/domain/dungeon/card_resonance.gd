class_name CardResonance
extends RefCounted
## Die Resonanz der Kartenauswahl (PRD Karten, Builds und Entwicklungen 4.6): Das Gewicht einer
## Karte steigt je Tag, das sie mit dem Build teilt und das der Spieler schon gewählt hat.
## „Gewählt“ heißt: Eine Karte mit diesem Tag in `required_tags` oder `required_all_tags` wurde
## genommen; jede Wahl zählt einmal je Tag. Gewicht × (1 + `resonance_per_match` × Treffer),
## höchstens `resonance_max_factor`. Nach zwei Kettenkarten wiegt eine Kettenkarte also × 1,5.

## Je Tag-Bit, wie oft eine Karte mit diesem Tag gewählt wurde.
var _picks_by_tag: Dictionary[int, int] = {}
var _build_tags: int = 0
var _per_match: float = 0.0
var _max_factor: float = 1.0
## Die Tags des gewählten Pfads und ihr Faktor (PRD Karten 10.2: doppelte Resonanz).
var _path_tags: int = 0
var _path_factor: float = 1.0


## Liest die Wahlen aus dem Stand; `options` sind alle Karten des Pools (für ihre Tags).
static func create(
	state: RunUpgradeState, options: Array[AbilityUpgradeOption], config: UpgradePoolConfig
) -> CardResonance:
	var resonance := CardResonance.new()
	resonance._build_tags = state.get_active_tags()
	resonance._per_match = config.resonance_per_match
	resonance._max_factor = config.resonance_max_factor
	resonance._path_tags = state.waypoints.get_path_tags()
	resonance._path_factor = state.waypoints.path_resonance_factor
	var option_by_id: Dictionary[String, AbilityUpgradeOption] = {}
	for option in options:
		option_by_id[option.id] = option
	for option_id in state.get_chosen_ids():
		var chosen: AbilityUpgradeOption = option_by_id.get(option_id)
		if chosen == null:
			continue
		for bit in _bits_of(_tags_of(chosen)):
			resonance._picks_by_tag[bit] = resonance._picks_by_tag.get(bit, 0) + 1
	return resonance


## Der Faktor auf das Gewicht dieser Karte (1 = keine Resonanz).
func get_factor(option: AbilityUpgradeOption) -> float:
	var matches := 0.0
	for bit in _bits_of(_tags_of(option) & _build_tags):
		var bit_factor := _path_factor if (bit & _path_tags) != 0 else 1.0
		matches += _picks_by_tag.get(bit, 0) * bit_factor
	return minf(_max_factor, 1.0 + _per_match * matches)


## Die Tags, nach denen eine Karte gezogen wird (eins oder alle müssen passen).
static func _tags_of(option: AbilityUpgradeOption) -> int:
	return option.required_tags | option.required_all_tags


static func _bits_of(mask: int) -> Array[int]:
	var bits: Array[int] = []
	var bit := 1
	while bit <= mask and bit > 0:
		if (mask & bit) != 0:
			bits.append(bit)
		bit <<= 1
	return bits
