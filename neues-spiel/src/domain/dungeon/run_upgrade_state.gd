# gdlint: disable=max-public-methods
class_name RunUpgradeState
extends RefCounted
## Der Stand der Upgrades eines Dungeon-Laufs (`RunUpgradeState` in PRD Fähigkeiten-Upgrades 5):
## welche Optionen wie oft gewählt wurden (Stufen), welche Fähigkeiten aktiv sind, wie viele
## legendäre Upgrades schon dabei sind, der Mitleids-Zähler (Pity) und was eine Verschmelzung
## ersetzt hat. Die Ziehung (`UpgradeRoller`) liest nur diesen Stand; `RunLeveling` besitzt ihn und
## gibt Stufen und Wahlen aus ihm zurück. Zustand eines Laufs, nie im Spielstand.

## Das Spieler-Level im Lauf; die Welt setzt es vor jeder Ziehung.
var player_level: int = 1
## Level-ups ohne angebotene legendäre Karte (Pity). `UpgradeRoller.roll` pflegt ihn.
var pity_counter: int = 0
## Wie oft in diesem Lauf schon neu gewürfelt wurde (`UpgradePoolConfig.rerolls_per_run`).
var rerolls_used: int = 0
## Der Pity-Zähler vor der Ziehung des offenen Level-ups; ein Neu-Würfeln setzt ihn zurück, damit
## es nicht als weiteres Level-up zählt (`UpgradeRoller.roll` merkt ihn sich).
var pity_before_roll: int = 0
## Rerolls zusätzlich zur Config (`RunModifiers.extra_rerolls`, Würfelmarken).
var extra_rerolls: int = 0
## Verbannungen zusätzlich zur Config (`RunModifiers.extra_banishes`, Bannsiegel).
var extra_banishes: int = 0
## Zusätzliche Karten je Level-up (Relikte); `UpgradeRoller` begrenzt sie.
var extra_choices: int = 0
## Spätestens beim Level-up auf dieses Level eine legendäre Karte (Gezinkte Karte); 0 = aus.
var guaranteed_legendary_by_level: int = 0
## Wurde in diesem Lauf schon eine legendäre Karte angeboten?
var has_offered_legendary: bool = false
## Wie oft in diesem Lauf schon verbannt wurde.
var banishes_used: int = 0
## Welche Fähigkeiten gewandelt oder deren Wandlung abgelehnt wurde (PRD Fähigkeiten-Wandlung).
var transformations: RunTransformations = RunTransformations.new()
## Die Entwicklung des Start-Zaubers und ihre Vollendung (PRD Karten, Builds und Entwicklungen 9.3).
var evolutions: RunEvolutions = RunEvolutions.new()
## Die Wegmarken des Laufs und ihre gewählten Optionen (PRD Karten, Builds und Entwicklungen 10).
var waypoints: RunWaypoints = RunWaypoints.new()
## Wie lange die verbrauchte Phönixasche noch auflädt (Ewige Glut), in Millisekunden; -1 = sie lädt
## gerade nicht. `PhoenixRevive.advance_recharge` pflegt es.
var phoenix_recharge_remaining_ms: float = -1.0
## Aktive Fähigkeiten mit ihren wirksamen Tags und Kennwerten (PRD Karten, Builds und Entwicklungen
## 4.1, 4.2); `configure` legt ihn an.
var build: RunBuild = RunBuild.create({}, {}, DungeonAbility.BASE_ABILITY)

var _chosen_ids: Array[String] = []
var _options_by_id: Dictionary[String, AbilityUpgradeOption] = {}
var _legendary_pick_count: int = 0
var _replaced_ids: Dictionary[String, bool] = {}
## Ersetzte Optionen, deren Effekte weiter wirken (`keeps_required_effects`).
var _kept_ids: Dictionary[String, bool] = {}
var _consumed_effects: Array[AbilityUpgradeEffect] = []
var _banished: Array[String] = []


## Gibt dem Stand die Optionen und die Tags der Fähigkeiten (ohne beides geht ein Stand nur ohne
## Tags und ohne Verschmelzung). `ability_tags` ist je Fähigkeit das Bitfeld `AbilityTag`.
## `start_ability_id` ist die Fähigkeit, mit der der Lauf beginnt: die der Fertigkeits-Rune im
## Stab (PRD Stäbe/Runen/Passivbaum 5.6). `converted_element` ist das Element der Wechsel-Rune im
## Stab (NONE = keine), `stat_keys` je Fähigkeit die Kennwerte (`AbilityStatKey`). Vor der ersten
## Wahl aufrufen.
func configure(
	options: Array[AbilityUpgradeOption],
	ability_tags: Dictionary[DungeonAbility.Id, int],
	start_ability_id: DungeonAbility.Id = DungeonAbility.BASE_ABILITY,
	converted_element: Element.Kind = Element.Kind.NONE,
	stat_keys: Dictionary[DungeonAbility.Id, int] = {}
) -> void:
	build = RunBuild.create(ability_tags, stat_keys, start_ability_id, converted_element)
	_options_by_id.clear()
	for option in options:
		_options_by_id[option.id] = option


## Merkt sich eine Wahl: Stufe plus 1, legendäre zählen, neue Fähigkeiten werden aktiv. Eine
## Verschmelzung ersetzt ihre Voraussetzungen samt deren Fähigkeiten (zwei Plätze werden einer).
func apply(option: AbilityUpgradeOption) -> void:
	_chosen_ids.append(option.id)
	if option.rarity == UpgradeRarity.Rarity.LEGENDARY:
		_legendary_pick_count += 1
	if option.is_fusion() or option.is_spell_fusion():
		_replace_required_options(option)
	if option.is_transformation():
		transformations.record_choice(option)
	evolutions.record_choice(option)
	var shift := option.effect as ElementShiftEffect
	if shift != null:
		build.add_card_element(shift.to_element)
	if option.adds_tags != 0:
		build.add_tags(option.get_target_ability(build.get_start_ability_id()), option.adds_tags)
	var granted_ability_id := (
		option.get_effect_for_stack(get_stacks(option.id)).get_granted_ability_id()
	)
	if granted_ability_id != AbilityUpgradeEffect.NO_ABILITY:
		build.activate(granted_ability_id as DungeonAbility.Id)


## Alle gewählten Upgrades in der Reihenfolge der Wahl (eine Kopie), dieselbe ID mehrfach = Stapel.
func get_chosen_ids() -> Array[String]:
	return _chosen_ids.duplicate()


## Die Effekte aller Wahlen in der Reihenfolge der Wahl (ein Stapel zählt mehrfach). Eine
## unbekannte Option (ohne `configure`) und eine von einer Verschmelzung ersetzte werden
## übersprungen:
## Der Feuersturm ersetzt Feuerwelle und Flammenmantel samt ihren Stufen.
func get_chosen_effects() -> Array[AbilityUpgradeEffect]:
	var effects: Array[AbilityUpgradeEffect] = []
	var stack_by_id: Dictionary[String, int] = {}
	for option_id in _chosen_ids:
		stack_by_id[option_id] = stack_by_id.get(option_id, 0) + 1
		var option: AbilityUpgradeOption = _options_by_id.get(option_id)
		if option != null and (not is_replaced(option_id) or _kept_ids.has(option_id)):
			effects.append(option.get_effect_for_stack(stack_by_id[option_id]))
	effects.append_array(waypoints.get_effects())
	return effects


## Gibt eine gewählte Karte mit allen Stufen auf (Pakt Opfer). Eine Karte, die eine Fähigkeit
## freischaltet, gibt es hier nicht (`WaypointPacts` bietet sie nicht an).
func give_up(option_id: String) -> void:
	var option: AbilityUpgradeOption = _options_by_id.get(option_id)
	if option != null and option.rarity == UpgradeRarity.Rarity.LEGENDARY:
		_legendary_pick_count -= get_stacks(option_id)
	while _chosen_ids.has(option_id):
		_chosen_ids.erase(option_id)


## Die Option mit dieser ID, oder `null`.
func get_option(option_id: String) -> AbilityUpgradeOption:
	return _options_by_id.get(option_id)


## Alle Optionen des Laufs (aus `configure`).
func get_options() -> Array[AbilityUpgradeOption]:
	return _options_by_id.values()


## Wie oft jede Option gewählt wurde.
func get_pick_counts() -> Dictionary[String, int]:
	var counts: Dictionary[String, int] = {}
	for option_id in _chosen_ids:
		counts[option_id] = counts.get(option_id, 0) + 1
	return counts


## Wie oft diese Option gewählt wurde (ihre Stufe).
func get_stacks(option_id: String) -> int:
	return _chosen_ids.count(option_id)


## Hat eine Verschmelzung diese Option ersetzt? Sie wird dann nicht mehr angeboten.
func is_replaced(option_id: String) -> bool:
	return _replaced_ids.has(option_id)


## Merkt einen verbrauchten Effekt (Phönixasche): Das Upgrade bleibt gewählt, wirkt aber nicht mehr.
func consume_effect(effect: AbilityUpgradeEffect) -> void:
	if not _consumed_effects.has(effect):
		_consumed_effects.append(effect)


## Gibt einen verbrauchten Effekt wieder frei (Ewige Glut: die Phönixasche ist aufgeladen).
func restore_effect(effect: AbilityUpgradeEffect) -> void:
	_consumed_effects.erase(effect)


## Ist dieser Effekt verbraucht?
func is_effect_consumed(effect: AbilityUpgradeEffect) -> bool:
	return _consumed_effects.has(effect)


## Ist die Fähigkeit aktiv?
func is_ability_active(ability_id: DungeonAbility.Id) -> bool:
	return build.is_active(ability_id)


## Wie viele Fähigkeiten gleichzeitig aktiv sind, die Start-Fähigkeit eingerechnet.
func get_active_ability_count() -> int:
	return build.get_active_count()


## Alle wirksamen Tags der aktiven Fähigkeiten zusammen (Bitfeld, `RunBuild`).
func get_active_tags() -> int:
	return build.get_active_tags()


## Wie viele aktive Fähigkeiten diese Verschmelzung ersetzen würde (für den Platz: zwei werden
## eine).
func count_abilities_replaced_by(fusion: AbilityUpgradeOption) -> int:
	var count := 0
	for required_id in fusion.fusion_requires_ids:
		var required_option: AbilityUpgradeOption = _options_by_id.get(required_id)
		if required_option == null:
			continue
		var granted_ability_id := required_option.effect.get_granted_ability_id()
		if (
			granted_ability_id != AbilityUpgradeEffect.NO_ABILITY
			and is_ability_active(granted_ability_id as DungeonAbility.Id)
		):
			count += 1
	return count


## Wie viele legendäre Upgrades gewählt wurden (Verschmelzungen zählen nicht).
func get_legendary_pick_count() -> int:
	return _legendary_pick_count


## Hat diese Option ihre Maximalstufe erreicht? Eine unbegrenzte Option nie.
func is_maxed(option_id: String) -> bool:
	var option: AbilityUpgradeOption = _options_by_id.get(option_id)
	return (
		option != null
		and option.has_pick_limit()
		and get_stacks(option_id) >= option.max_picks_per_run
	)


## Übernimmt, was Verbrauchsgüter und Relikte am Level-up ändern (PRD_Verbrauchsgueter_Verbannen
## 4.1, PRD_Sockel_Praegen 4.3).
func apply_run_modifiers(modifiers: RunModifiers) -> void:
	extra_rerolls = modifiers.extra_rerolls
	extra_banishes = modifiers.extra_banishes
	extra_choices = modifiers.extra_choices
	guaranteed_legendary_by_level = modifiers.guaranteed_legendary_by_level


## Verbannt diese Option für den Rest des Laufs und zählt die Verbannung.
func banish(option_id: String) -> void:
	if not _banished.has(option_id):
		_banished.append(option_id)
	banishes_used += 1


func is_banished(option_id: String) -> bool:
	return _banished.has(option_id)


## Die verbannten Optionen in der Reihenfolge des Verbannens (eine Kopie).
func get_banished_ids() -> Array[String]:
	return _banished.duplicate()


func _replace_required_options(fusion: AbilityUpgradeOption) -> void:
	for required_id in fusion.fusion_requires_ids:
		_replaced_ids[required_id] = true
		if fusion.keeps_required_effects:
			_kept_ids[required_id] = true
		var required_option: AbilityUpgradeOption = _options_by_id.get(required_id)
		if required_option == null:
			continue
		var granted_ability_id := required_option.effect.get_granted_ability_id()
		if granted_ability_id != AbilityUpgradeEffect.NO_ABILITY:
			build.deactivate(granted_ability_id as DungeonAbility.Id)
