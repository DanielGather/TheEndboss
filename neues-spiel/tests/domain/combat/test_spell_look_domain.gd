extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5): Was die Optik der vier Zauber aus der
# Domain braucht: Das Zersplittern zählt am Gegner mit (`EnemyChill.shatter_count`, im Schnappschuss
# `Change.SHATTERED`), die Geister sagen, wann ihr nächster Angriffstakt kommt (Anlauf), und die
# Feuerbälle der Frostlanze sind markiert.

const STATUS_PATH: String = "res://src/config/combat/status_effect_config.tres"


func _frozen() -> EnemyConditions:
	var conditions := EnemyConditions.new()
	var freeze := StatusParams.for_element(
		load(STATUS_PATH) as StatusEffectConfig, Element.Kind.FROST, 0.0
	)
	conditions.apply(freeze, 100.0, &"test", 100.0, false)
	assert_true(conditions.chill.is_frozen())
	return conditions


func test_a_shatter_counts_and_shows_as_a_change() -> void:
	var conditions := _frozen()
	var chill := conditions.chill
	var before := ConditionSnapshot.of_enemy(conditions)
	var key_before := ConditionSnapshot.key_of_enemy(conditions)

	chill.shatter()

	assert_eq(chill.shatter_count, 1)
	var changes := ConditionSnapshot.of_enemy(conditions).get_changes_since(before)
	assert_true(changes.has(ConditionSnapshot.Change.SHATTERED))
	assert_true(changes.has(ConditionSnapshot.Change.THAWED))
	assert_ne(ConditionSnapshot.key_of_enemy(conditions), key_before)


func test_a_thaw_alone_is_no_shatter() -> void:
	var conditions := _frozen()
	var before := ConditionSnapshot.of_enemy(conditions)

	conditions.chill.freeze_remaining_ms = 0.0

	var changes := ConditionSnapshot.of_enemy(conditions).get_changes_since(before)
	assert_false(changes.has(ConditionSnapshot.Change.SHATTERED))


func test_the_pack_tells_how_long_until_its_next_attack() -> void:
	var pack := EmberSpiritPack.new()
	assert_eq(pack.get_ms_until_attack(), 0.0, "vor dem ersten Bild")

	pack.advance(16.0, 2, 12000.0, 3000.0, 1200.0, true)
	assert_almost_eq(pack.get_ms_until_attack(), 1200.0, 0.0001, "eben gestoßen")
	pack.advance(200.0, 2, 12000.0, 3000.0, 1200.0, true)

	assert_almost_eq(pack.get_ms_until_attack(), 1000.0, 0.0001)


func test_frost_lance_shots_are_marked_in_the_dungeon() -> void:
	var shots := DungeonFireballShots.new()
	shots.frost_lance = load("res://src/config/dungeon/frost_lance_config.tres") as FrostLanceConfig
	var flight := FireballFlight.launch(Vector2.ZERO, 0.0, 400.0, DamageRoll.create(1.0, false))

	shots._mark([flight] as Array[FireballFlight])

	assert_true(flight.is_lance)
