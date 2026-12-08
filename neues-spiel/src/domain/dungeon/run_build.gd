class_name RunBuild
extends RefCounted
## Der Build eines Dungeon-Laufs für die Kartenauswahl (PRD Karten, Builds und Entwicklungen 4.1
## und 4.2): welche Fähigkeiten aktiv sind und welche **wirksamen Tags** und Kennwerte sie im Lauf
## haben. Wirksame Tags sind die Tags der Config plus
## - das Element der Wechsel-Rune am Start-Zauber (ersetzt sein Element-Tag),
## - die Tags, die gewählte Wandlungen und Entwicklungen hinzufügen (`adds_tags`),
## - die zweiten Elemente der Wandelkarten, die nur für die Kartenauswahl zählen.
## Die Kartenauswahl, die Voraussetzungen der Karten und die Tag-Filter der Effekte lesen nur sie.
## Die Formen (Mantel, Welle, Schauer und ihre Verschmelzungen, PRD 11) haben das Element des
## Start-Zaubers (`get_form_element`), nicht das ihrer Config.
## Zustand eines Laufs (`RunUpgradeState.build`), nie im Spielstand.

## Die Formen: Ihr Element kommt vom Start-Zauber (PRD Karten, Builds und Entwicklungen 11).
const FORM_ABILITIES: Array[DungeonAbility.Id] = [
	DungeonAbility.Id.FIREWAVE,
	DungeonAbility.Id.FLAME_CLOAK,
	DungeonAbility.Id.METEOR_SHOWER,
	DungeonAbility.Id.FIRESTORM,
	DungeonAbility.Id.EMBER_QUAKE,
	DungeonAbility.Id.WORLD_BLAZE,
]

var _base_tags: Dictionary[DungeonAbility.Id, int] = {}
var _stat_keys: Dictionary[DungeonAbility.Id, int] = {}
var _added_tags: Dictionary[DungeonAbility.Id, int] = {}
var _start_ability_id: DungeonAbility.Id = DungeonAbility.BASE_ABILITY
var _converted_element: Element.Kind = Element.Kind.NONE
## Element-Tags, die nur für die Kartenauswahl zählen (Wandelkarten).
var _card_element_tags: int = 0
## Die Element-Tags der Zauber aus Zauberbund: Sie zählen nur für die Zahl der Elemente.
var _bond_element_tags: int = 0
var _active_ids: Array[DungeonAbility.Id] = [DungeonAbility.BASE_ABILITY]


## `base_tags` und `stat_keys` je Fähigkeit aus den Configs; `converted_element` ist das Element der
## Wechsel-Rune im Stab (NONE = keine). Der Start-Zauber ist von Anfang an aktiv.
static func create(
	base_tags: Dictionary[DungeonAbility.Id, int],
	stat_keys: Dictionary[DungeonAbility.Id, int],
	start_ability_id: DungeonAbility.Id,
	converted_element: Element.Kind = Element.Kind.NONE
) -> RunBuild:
	var build := RunBuild.new()
	build._base_tags = base_tags
	build._stat_keys = stat_keys
	build._start_ability_id = start_ability_id
	build._converted_element = converted_element
	build._active_ids = [start_ability_id]
	return build


## Der Start-Zauber des Laufs.
func get_start_ability_id() -> DungeonAbility.Id:
	return _start_ability_id


## Die wirksamen Tags dieser Fähigkeit im Lauf (Bitfeld `AbilityTag`); eine unbekannte hat keine.
func get_tags(ability_id: DungeonAbility.Id) -> int:
	var tags: int = _base_tags.get(ability_id, 0)
	if ability_id == _start_ability_id and _converted_element != Element.Kind.NONE:
		tags = Element.replace_tag(tags, _converted_element)
	elif FORM_ABILITIES.has(ability_id):
		tags = Element.replace_tag(tags, get_form_element())
	return tags | _added_tags.get(ability_id, 0)


## Alle wirksamen Tags der aktiven Fähigkeiten zusammen, mit den Elementen der Wandelkarten.
func get_active_tags() -> int:
	var mask := _card_element_tags
	for ability_id in _active_ids:
		mask |= get_tags(ability_id)
	return mask


## Die wirksamen Tags des Start-Zaubers.
func get_start_tags() -> int:
	return get_tags(_start_ability_id)


## Das Element des Start-Zaubers im Lauf, für Kartennamen und Element-Platz; ohne Element Feuer
## (PRD 2: Runenmine ohne Wechsel-Rune gilt als Feuer).
func get_start_element() -> Element.Kind:
	var element := Element.from_tags(get_start_tags() & ~_card_element_tags)
	return Element.Kind.FIRE if element == Element.Kind.NONE else element


## Das Element der Formen im Lauf: Blitz mit einem Blitz-Start-Zauber, sonst Feuer. Frost-Formen
## gibt es in Phase A nicht (Antwort von Daniel vom 08.12.2026, `offers_forms`).
func get_form_element() -> Element.Kind:
	var element := get_start_element()
	return Element.Kind.LIGHTNING if element == Element.Kind.LIGHTNING else Element.Kind.FIRE


## Bekommt der Lauf Formen angeboten? Frost-Läufe nicht (bis Phase B, Antwort von Daniel).
func offers_forms() -> bool:
	return get_start_element() != Element.Kind.FROST


## Wie viele verschiedene Elemente der Build hat (Reaktionen verlangen 2).
func get_element_count() -> int:
	return Element.count_tags(get_active_tags() | _bond_element_tags)


## Ein zweiter Zauber aus Zauberbund (PRD 10.3): Sein Element zählt für die Reaktionen (PRD 8.2);
## seine Tags machen keine Karten wählbar, Karten wirken nicht auf ihn.
func add_bond_spell(ability_id: DungeonAbility.Id) -> void:
	_bond_element_tags |= _base_tags.get(ability_id, 0)


## Hat mindestens eine aktive Fähigkeit einen dieser Kennwerte? 0 = keine Voraussetzung.
func has_stat_keys(required_keys: int) -> bool:
	var keys := 0
	for ability_id in _active_ids:
		keys |= _stat_keys.get(ability_id, 0)
	return AbilityStatKey.matches_any(keys, required_keys)


## Gibt der Fähigkeit im Lauf zusätzliche Tags (Wandlung, Entwicklung).
func add_tags(ability_id: DungeonAbility.Id, tags: int) -> void:
	_added_tags[ability_id] = _added_tags.get(ability_id, 0) | tags


## Ein zweites Element des Start-Zaubers (Wandelkarte, PRD Karten 8.3): Es zählt für die
## Kartenauswahl und für Karten, die nach Tags gelten; das Element des Start-Zaubers
## (`get_start_element`) bleibt das erste.
func add_card_element(element: Element.Kind) -> void:
	_card_element_tags |= Element.get_tag(element)
	add_tags(_start_ability_id, Element.get_tag(element))


## Das zweite Element der Wandelkarte, `NONE` ohne.
func get_card_element() -> Element.Kind:
	return Element.from_tags(_card_element_tags)


## Macht die Fähigkeit aktiv (eine schon aktive bleibt einmal).
func activate(ability_id: DungeonAbility.Id) -> void:
	if not _active_ids.has(ability_id):
		_active_ids.append(ability_id)


## Nimmt die Fähigkeit aus dem Build (eine Verschmelzung ersetzt sie).
func deactivate(ability_id: DungeonAbility.Id) -> void:
	_active_ids.erase(ability_id)


func is_active(ability_id: DungeonAbility.Id) -> bool:
	return _active_ids.has(ability_id)


func get_active_count() -> int:
	return _active_ids.size()


## Die aktiven Fähigkeiten in der Reihenfolge, in der sie dazukamen (eine Kopie).
func get_active_ids() -> Array[DungeonAbility.Id]:
	return _active_ids.duplicate()


## Die Effekte ohne die, die der Build gerade nicht erfüllt: „Mehr Schaden nur mit einem Element“
## (Reinheit, PRD Karten 5.4) fällt weg, sobald ein zweites Element dazukommt.
func keep_fitting(effects: Array[AbilityUpgradeEffect]) -> Array[AbilityUpgradeEffect]:
	if get_element_count() <= 1:
		return effects
	return effects.filter(
		func(effect: AbilityUpgradeEffect) -> bool:
			var more := effect as MoreDamageEffect
			return more == null or not more.requires_single_element
	)
