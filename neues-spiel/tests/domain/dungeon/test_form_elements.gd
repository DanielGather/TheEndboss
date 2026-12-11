extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 11, Etappe A5): Mantel, Welle und Schauer sind Formen;
# ihr Element kommt vom Start-Zauber. Ein Kettenblitz-Lauf bekommt Statikfeld, Donnerwelle und
# Gewitterwolke (Blitz-Treffer, Blitz-Karten, Blitz-Namen), ein Feuer-Lauf bleibt, wie er war.
# Geändert (Etappe B3): Frost-Läufe bekommen Eismantel, Eiswelle und Hagelsturm (Frost-Treffer,
# Frost-Namen, eigene Bilder). Die IDs der Optionen bleiben, damit Relikte und Saves weiter stimmen.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"
const METER_PATH: String = "res://src/config/damage_meter/damage_meter_config.tres"
const STATUS_PATH: String = "res://src/config/combat/status_effect_config.tres"
const RELIC_PATH: String = "res://src/config/relics/defs/vorbestimmung_feuermantel.tres"
const PLAYER: Vector2 = Vector2(1500, 1000)
const FORM_UNLOCK_IDS: Array[String] = ["fire_wave", "flame_cloak", "unlock_meteor_shower"]
const FIRE_NAMES: Array[String] = [
	"Feuerwelle",
	"Flammenmantel",
	"Meteorschauer",
	"Feuersturm",
	"Glutbeben",
	"Weltenbrand",
	"Weltenbrecher",
	"Sternenregen",
	"Glutkrater",
	"Druckwelle",
	"Herzschlag",
	"Aufheizen",
	"Leichenzünder",
	"Glutpanzer",
	"Meteor",
]

var _abilities: DungeonAbilitiesConfig


func before_each() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _state(
	start_spell: DungeonAbility.Id, converted: Element.Kind = Element.Kind.NONE
) -> RunUpgradeState:
	var state := RunUpgradeState.new()
	state.configure(
		_abilities.upgrades,
		_abilities.get_ability_tags(),
		start_spell,
		converted,
		_abilities.get_ability_stat_keys()
	)
	return state


func _form_hits(element: Element.Kind, ability_id: DungeonAbility.Id) -> Array[AbilityHit]:
	var unlocked := UnlockedAbilities.create(_abilities, UpgradeLimits.new())
	unlocked.use_form_element(element)
	unlocked.sync([ability_id] as Array[DungeonAbility.Id])
	var frame := AbilityFrame.create(
		AbilityStatsFixture.build_baseline_stats(),
		func(_id: DungeonAbility.Id) -> Array[AbilityUpgradeEffect]: return [],
		AbilityEffectTally.new(),
		PLAYER,
		Vector2(3000, 2000),
		RandomNumberGenerator.new()
	)
	var enemies: Array[TargetCandidate] = []
	for slot in 12:
		var offset := Vector2.RIGHT.rotated(TAU * slot / 12.0) * (40.0 + slot * 10.0)
		enemies.append(TargetCandidate.create("e%d" % slot, PLAYER + offset, 20.0))
	for step in 1500:
		var hits := unlocked.advance(16.0, enemies, frame)
		if not hits.is_empty():
			return hits
	return [] as Array[AbilityHit]


func test_the_form_element_follows_the_start_spell() -> void:
	var cases: Dictionary[DungeonAbility.Id, Element.Kind] = {
		DungeonAbility.Id.FIREBALL: Element.Kind.FIRE,
		DungeonAbility.Id.CHAIN_LIGHTNING: Element.Kind.LIGHTNING,
		DungeonAbility.Id.RUNE_MINE: Element.Kind.FIRE,
		DungeonAbility.Id.FROST_LANCE: Element.Kind.FROST,
	}
	for start_spell in cases:
		var build := _state(start_spell).build
		assert_eq(build.get_form_element(), cases[start_spell], str(start_spell))
	assert_eq(
		_state(DungeonAbility.Id.FIREBALL, Element.Kind.FROST).build.get_form_element(),
		Element.Kind.FROST,
		"Feuerball mit Frost-Wechselrune ist ein Frost-Lauf"
	)
	assert_eq(
		_state(DungeonAbility.Id.FIREBALL, Element.Kind.LIGHTNING).build.get_form_element(),
		Element.Kind.LIGHTNING
	)


func test_the_forms_carry_the_element_of_the_run_in_their_tags() -> void:
	var lightning := _state(DungeonAbility.Id.CHAIN_LIGHTNING).build
	var fire := _state(DungeonAbility.Id.FIREBALL).build
	for ability_id in RunBuild.FORM_ABILITIES:
		var tags := lightning.get_tags(ability_id)
		assert_true(tags & AbilityTag.Tag.LIGHTNING != 0, str(ability_id))
		assert_eq(tags & AbilityTag.Tag.FIRE, 0, str(ability_id))
		assert_true(fire.get_tags(ability_id) & AbilityTag.Tag.FIRE != 0, str(ability_id))
	assert_eq(lightning.get_element_count(), 1, "Kettenblitz und Statikfeld sind ein Element")


func test_lightning_cards_strengthen_the_static_field_and_fire_cards_do_not() -> void:
	var lightning := _state(DungeonAbility.Id.CHAIN_LIGHTNING).build
	var fire := _state(DungeonAbility.Id.FIREBALL).build
	var cloak := DungeonAbility.Id.FLAME_CLOAK
	var storm_power: Array[String] = ["storm_power"]
	var fire_power: Array[String] = ["fire_power"]

	var upgrades := _abilities.upgrades
	var tags := lightning.get_tags(cloak)
	assert_eq(
		AbilityStats.select_applicable_upgrade_effects(cloak, storm_power, upgrades, tags).size(), 1
	)
	assert_eq(
		AbilityStats.select_applicable_upgrade_effects(cloak, fire_power, upgrades, tags).size(), 0
	)
	tags = fire.get_tags(cloak)
	assert_eq(
		AbilityStats.select_applicable_upgrade_effects(cloak, fire_power, upgrades, tags).size(), 1
	)
	assert_eq(
		AbilityStats.select_applicable_upgrade_effects(cloak, storm_power, upgrades, tags).size(), 0
	)


func test_frost_and_lightning_runs_are_offered_the_forms() -> void:
	var pool := load(POOL_PATH) as UpgradePoolConfig
	for form_id in FORM_UNLOCK_IDS:
		var option := _abilities.get_upgrade(form_id)
		var frost := _state(DungeonAbility.Id.FROST_LANCE)
		frost.player_level = 50
		var lightning := _state(DungeonAbility.Id.CHAIN_LIGHTNING)
		lightning.player_level = 50
		assert_true(UpgradeRoller.is_drawable(option, frost, pool), form_id)
		assert_true(UpgradeRoller.is_drawable(option, lightning, pool), form_id)


func test_a_chain_lightning_run_offers_the_static_field_instead_of_the_flame_cloak() -> void:
	var lightning := CardLabels.resolve(
		_abilities.get_upgrade("flame_cloak"), _abilities, Element.Kind.LIGHTNING
	)
	var fire := CardLabels.resolve(
		_abilities.get_upgrade("flame_cloak"), _abilities, Element.Kind.FIRE
	)

	assert_eq(lightning.id, "flame_cloak", "die ID bleibt")
	assert_eq(lightning.label, "Statikfeld")
	assert_eq(fire.label, "Flammenmantel")
	assert_eq(_abilities.get_upgrade("flame_cloak").label, "Flammenmantel", "Config unverändert")


# Neu (Etappe A8, B3 auch Frost): Eine Blitz- oder Frost-Form zeigt kein Flammen-Bild. Karten mit
# eigenem Bild (nicht dem neutralen Rahmen) bekommen im anderen Element ein anderes; im Feuer bleibt
# das der Option.
func test_no_lightning_or_frost_form_card_shows_a_fire_picture() -> void:
	var neutral := _abilities.get_upgrade("wide_flames").card_background
	for element: Element.Kind in [Element.Kind.LIGHTNING, Element.Kind.FROST]:
		var variant := _abilities.get_form_variant(element)
		for text in variant.texts:
			var option := _abilities.get_upgrade(text.option_id)
			if option.card_background == null or option.card_background == neutral:
				continue
			var card := CardLabels.resolve(option, _abilities, element)
			assert_not_null(card.card_background, text.option_id)
			assert_ne(card.card_background, option.card_background, text.option_id)


func test_a_fire_form_card_keeps_its_picture() -> void:
	var option := _abilities.get_upgrade("fire_wave")

	var card := CardLabels.resolve(option, _abilities, Element.Kind.FIRE)

	assert_eq(card.card_background, option.card_background)


func test_no_fire_name_is_left_on_a_lightning_or_frost_form_card() -> void:
	for element: Element.Kind in [Element.Kind.LIGHTNING, Element.Kind.FROST]:
		_assert_no_fire_name(element)


func _assert_no_fire_name(element: Element.Kind) -> void:
	var variant := _abilities.get_form_variant(element)
	assert_eq(variant.texts.size(), 19, "3 Formen, 9 Wandlungen, 3 Verschmelzungen, 4 Weite Felder")
	for text in variant.texts:
		var card := CardLabels.resolve(_abilities.get_upgrade(text.option_id), _abilities, element)
		var shown: Array[String] = [card.label, card.description]
		if text.ability_display != null:
			(
				shown
				. append_array(
					[
						text.ability_display.display_name,
						text.ability_display.description,
						text.ability_display.upgrade_hint,
					]
				)
			)
		for line in shown:
			for fire_name in FIRE_NAMES:
				assert_false(line.contains(fire_name), "%s: %s" % [text.option_id, line])


func test_each_form_has_its_frost_name_in_the_ability_list() -> void:
	var expected: Dictionary[DungeonAbility.Id, String] = {
		DungeonAbility.Id.FIREWAVE: "Eiswelle",
		DungeonAbility.Id.FLAME_CLOAK: "Eismantel",
		DungeonAbility.Id.METEOR_SHOWER: "Hagelsturm",
		DungeonAbility.Id.FIRESTORM: "Eissturm",
		DungeonAbility.Id.EMBER_QUAKE: "Gletscherbeben",
		DungeonAbility.Id.WORLD_BLAZE: "Weltenwinter",
	}
	for ability_id in expected:
		var display := _abilities.get_form_display(ability_id, Element.Kind.FROST)
		assert_eq(display.display_name, expected[ability_id])


func test_frost_forms_hit_with_frost_and_chill() -> void:
	var statuses := load(STATUS_PATH) as StatusEffectConfig
	for ability_id: DungeonAbility.Id in [
		DungeonAbility.Id.FLAME_CLOAK, DungeonAbility.Id.FIREWAVE, DungeonAbility.Id.FIRESTORM
	]:
		var hits := _form_hits(Element.Kind.FROST, ability_id)
		assert_false(hits.is_empty(), str(ability_id))
		for hit in hits:
			assert_eq(hit.element, Element.Kind.FROST, str(ability_id))
		assert_eq(StatusParams.for_hit(statuses, hits[0]).element, Element.Kind.FROST)


func test_the_frost_look_draws_ice_and_the_lightning_look_arcs() -> void:
	var frost := _abilities.get_form_variant(Element.Kind.FROST).look
	var lightning := _abilities.get_form_variant(Element.Kind.LIGHTNING).look
	assert_eq(frost.style, FormElementLook.Style.FROST)
	assert_eq(lightning.style, FormElementLook.Style.LIGHTNING)
	assert_eq(frost.validate(), [] as Array[String])


func test_each_form_has_its_lightning_name_in_the_ability_list() -> void:
	var expected: Dictionary[DungeonAbility.Id, String] = {
		DungeonAbility.Id.FIREWAVE: "Donnerwelle",
		DungeonAbility.Id.FLAME_CLOAK: "Statikfeld",
		DungeonAbility.Id.METEOR_SHOWER: "Gewitterwolke",
		DungeonAbility.Id.FIRESTORM: "Gewittersturm",
		DungeonAbility.Id.EMBER_QUAKE: "Donnerbeben",
		DungeonAbility.Id.WORLD_BLAZE: "Weltengewitter",
	}
	for ability_id in expected:
		var display := _abilities.get_form_display(ability_id, Element.Kind.LIGHTNING)
		assert_eq(display.display_name, expected[ability_id])
		assert_null(_abilities.get_form_display(ability_id, Element.Kind.FIRE))


func test_lightning_forms_hit_with_lightning_and_fire_forms_with_fire() -> void:
	for ability_id: DungeonAbility.Id in [
		DungeonAbility.Id.FLAME_CLOAK, DungeonAbility.Id.FIREWAVE, DungeonAbility.Id.FIRESTORM
	]:
		var lightning_hits := _form_hits(Element.Kind.LIGHTNING, ability_id)
		var fire_hits := _form_hits(Element.Kind.FIRE, ability_id)
		assert_false(lightning_hits.is_empty(), str(ability_id))
		assert_false(fire_hits.is_empty(), str(ability_id))
		for hit in lightning_hits:
			assert_eq(hit.element, Element.Kind.LIGHTNING, str(ability_id))
		for hit in fire_hits:
			assert_eq(hit.element, Element.Kind.FIRE, str(ability_id))


func test_a_lightning_hit_of_a_form_shocks_and_does_not_burn() -> void:
	var hit := _form_hits(Element.Kind.LIGHTNING, DungeonAbility.Id.FLAME_CLOAK)[0]
	var statuses := load(STATUS_PATH) as StatusEffectConfig
	var status := StatusParams.for_hit(statuses, hit)

	assert_eq(status.element, Element.Kind.LIGHTNING)


func test_the_damage_meter_names_the_lightning_forms() -> void:
	var meter_config := load(METER_PATH) as DamageMeterConfig
	var tally := DamageMeterTally.from_config(meter_config)
	var unlocked := UnlockedAbilities.create(_abilities, UpgradeLimits.new())

	unlocked.use_form_element(Element.Kind.LIGHTNING, tally)
	assert_eq(tally.get_owner_name(&"flame_cloak", meter_config), "Statikfeld")
	assert_eq(tally.get_owner_name(&"world_blaze", meter_config), "Weltengewitter")
	assert_eq(tally.get_owner_name(&"fireball", meter_config), "Feuerball")

	unlocked.use_form_element(Element.Kind.FIRE, tally)
	assert_eq(tally.get_owner_name(&"flame_cloak", meter_config), "Flammenmantel", "neuer Lauf")


# PRD 15: Ein Save mit `flame_cloak` lädt unverändert. Im Spielstand steht die ID nur über das
# Relikt „Vorbestimmung“ (die Läufe selbst werden nicht gespeichert); das Relikt nennt weiter
# `flame_cloak`, und im Kettenblitz-Lauf startet damit das Statikfeld.
func test_the_predetermination_relic_grants_flame_cloak_as_static_field_or_ice_cloak() -> void:
	var relic := load(RELIC_PATH) as RelicDef
	var modifiers := RunModifiers.new()
	for effect in relic.effects:
		(effect as RelicModifierEffect).apply_to(modifiers, 1.0)
	assert_true(modifiers.start_upgrades.has("flame_cloak"))
	var pool := load(POOL_PATH) as UpgradePoolConfig

	var lightning := StartUpgrades.pick(
		modifiers.start_upgrades, _state(DungeonAbility.Id.CHAIN_LIGHTNING), _abilities, pool
	)
	var frost := StartUpgrades.pick(
		modifiers.start_upgrades, _state(DungeonAbility.Id.FROST_LANCE), _abilities, pool
	)

	assert_eq(lightning.size(), 1)
	assert_eq(
		CardLabels.resolve(lightning[0], _abilities, Element.Kind.LIGHTNING).label, "Statikfeld"
	)
	assert_eq(frost.size(), 1, "seit Etappe B3 auch im Frost-Lauf")
	assert_eq(CardLabels.resolve(frost[0], _abilities, Element.Kind.FROST).label, "Eismantel")
