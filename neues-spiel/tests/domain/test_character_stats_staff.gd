extends GutTest

# Neu (Wunsch von Daniel, 30.11.2026), ohne TS-Vorlage: Der Grundwert des Angriffsschadens kommt
# vom Stab im aktiven Raster (`StaffItemDef.attack_damage`), nicht mehr fest aus der
# `CharacterConfig`. Ausrüstung und Passivbaum schlagen darauf auf. Seit dem 07.12. (Daniel) zählt
# die Qualität des Stabs wie bei Ausrüstung: Stabschaden mal Qualitätsfaktor (Kunstwerk 1,3). Ohne
# Stab gilt der Bezugswert 1 (so rechnen Spielerstärke und Dungeon-Gewichtung ihre Vergleichsfigur).
#
# Erwartete Werte von Hand: Stab des Hexers 1,02; die Klauen "claws-1" würfeln den Grundwert
# Angriffsschaden T1 mit Wurf 0: 0,12 * 1,5 = +0,18 (gear_affix_config.tres).

const CLOSE_ENOUGH: float = 0.0001

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _attack(grid: Array[GridItemEntry], qualities: Dictionary[String, int] = {}) -> StatBreakdown:
	return _final_stats(grid, qualities).attack_damage


func _final_stats(
	grid: Array[GridItemEntry], qualities: Dictionary[String, int] = {}
) -> FinalStats:
	return CharacterStats.compute_final_stats(
		grid,
		_content,
		qualities,
		null,
		null,
		{},
		0,
		null,
		SaveFixture.gear_store({"claws-1": SaveFixture.rolled_piece(&"attack_damage", 1, 0.0)})
	)


func _staff(item_id: String) -> GridItemEntry:
	return GridItemEntry.create("staff-1", item_id, 0, 0, 0)


func test_every_staff_has_its_attack_damage() -> void:
	var expected: Dictionary[String, float] = {
		"novice_staff": 1.0,
		"copper_staff": 1.0,
		"iron_staff_resonance": 1.0,
		"iron_staff_volley": 1.0,
		"warlock_staff": 1.02,
		"deathknight_staff": 1.5,
	}
	for item_id in expected:
		var staff := _content.get_item(item_id) as StaffItemDef
		assert_almost_eq(staff.attack_damage, expected[item_id], CLOSE_ENOUGH, item_id)
		assert_gte(staff.attack_damage, 1.0, item_id + ": mindestens 1")


func test_the_staff_in_the_active_grid_gives_the_base_attack_damage() -> void:
	var attack := _attack([_staff("warlock_staff")])

	assert_almost_eq(attack.base, 1.02, CLOSE_ENOUGH)
	assert_almost_eq(attack.flat_bonus, 0.0, CLOSE_ENOUGH)
	assert_almost_eq(attack.total, 1.02, CLOSE_ENOUGH)


## PRD Schadensrechnung wie in PoE (Daniel 07.12.): Die Prozente der Ausrüstung rechnen vom Stab,
## 1,02 × (1 + 0,18) = 1,2036; Grundwert und Prozente stehen getrennt bereit.
func test_equipment_raises_the_damage_of_the_staff_in_percent() -> void:
	var claws := GridItemEntry.create("claws-1", "warlock_claws", 3, 0, 0)

	var final_stats := _final_stats([_staff("warlock_staff"), claws])
	var attack := final_stats.attack_damage

	assert_almost_eq(attack.base, 1.02, CLOSE_ENOUGH)
	assert_almost_eq(attack.flat_bonus, 0.18, CLOSE_ENOUGH)
	assert_almost_eq(attack.total, 1.02 * 1.18, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.get_attack_base(), 1.02, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.get_attack_increased(), 0.18, CLOSE_ENOUGH)


## Ein höherer Stab hebt die Prozente mit: 1,5 × 1,18 = 1,77 (vorher 1,5 + 0,18 = 1,68).
func test_a_stronger_staff_raises_what_the_percents_give() -> void:
	var claws := GridItemEntry.create("claws-1", "warlock_claws", 3, 0, 0)

	var attack := _attack([_staff("deathknight_staff"), claws])

	assert_almost_eq(attack.total, 1.5 * 1.18, CLOSE_ENOUGH)


## Wer nur den Endwert kennt (Simulation, Testfiguren), hat ihn ganz als Grundwert, ohne Prozente.
func test_a_bare_total_counts_as_the_base_without_percents() -> void:
	var final_stats := FinalStats.new()
	final_stats.attack_damage.total = 2.5

	assert_almost_eq(final_stats.get_attack_base(), 2.5, CLOSE_ENOUGH)
	assert_almost_eq(final_stats.get_attack_increased(), 0.0, CLOSE_ENOUGH)


## 1,02 × 1,3 (Kunstwerk) = 1,326.
func test_the_quality_of_the_staff_raises_its_damage() -> void:
	var attack := _attack(
		[_staff("warlock_staff")], {"staff-1": ItemQuality.Tier.ARTWORK} as Dictionary[String, int]
	)

	assert_almost_eq(attack.base, 1.326, CLOSE_ENOUGH)
	assert_almost_eq(attack.total, 1.326, CLOSE_ENOUGH)


func test_without_a_staff_the_reference_value_of_the_config_counts() -> void:
	var attack := _attack([])

	assert_almost_eq(attack.base, _content.character_config.attack_damage.default_value, 0.0)
	assert_almost_eq(attack.total, 1.0, CLOSE_ENOUGH)


func test_a_named_staff_counts_without_a_grid_entry() -> void:
	var staff := _content.get_item("deathknight_staff") as StaffItemDef

	var stats := CharacterStats.compute_final_stats([], _content, {}, null, null, {}, 0, staff)

	assert_almost_eq(stats.attack_damage.total, 1.5, CLOSE_ENOUGH)


## Ein genannter Stab (Referenzfiguren) bringt seine Qualität mit: 1,5 × 1,2 (Meisterwerk) = 1,8.
func test_a_named_staff_counts_with_its_quality() -> void:
	var staff := _content.get_item("deathknight_staff") as StaffItemDef

	var stats := CharacterStats.compute_final_stats(
		[], _content, {}, null, null, {}, 0, staff, null, ItemQuality.Tier.MASTERWORK
	)

	assert_almost_eq(stats.attack_damage.total, 1.8, CLOSE_ENOUGH)


func test_a_staff_without_damage_is_rejected() -> void:
	var staff := (_content.get_item("novice_staff") as StaffItemDef).duplicate() as StaffItemDef
	staff.attack_damage = 0.0

	assert_has(staff.validate(), "attack_damage muss größer als 0 sein (ist 0.0).")


func test_in_the_dungeon_the_damage_of_the_staff_counts_fully() -> void:
	# Gewichtet werden nur die Prozente der Ausrüstung: 1,02 × (1 + 0,18 × Gewicht).
	var claws := GridItemEntry.create("claws-1", "warlock_claws", 3, 0, 0)
	var final_stats := _final_stats([_staff("warlock_staff"), claws])
	var weight := _content.dungeon.stat_weights.get_weight(Stats.StatKey.ATTACK_DAMAGE)

	var dungeon_stats := DungeonStatCalc.compute_dungeon_stats(final_stats, _content)

	assert_almost_eq(dungeon_stats.attack_damage.total, 1.02 * (1.0 + 0.18 * weight), CLOSE_ENOUGH)
	assert_almost_eq(dungeon_stats.get_attack_increased(), 0.18 * weight, CLOSE_ENOUGH)
	assert_almost_eq(dungeon_stats.attack_damage.base, 1.02, CLOSE_ENOUGH)


func test_the_staff_tells_its_damage() -> void:
	var staff := _content.get_item("warlock_staff") as StaffItemDef

	# Angriffsschaden des Stabs als Zahl (Daniel 07.12.).
	assert_eq(
		StaffTexts.describe_damage(staff, _content.staff_config), "Angriffsschaden des Stabs: 1,02"
	)
	var lines := RuneTexts.build_staff_lines(
		staff,
		ItemQuality.Tier.NORMAL,
		StaffRuneSet.create(&"fireball", {}),
		_content,
		_content.runes.ui
	)
	assert_eq(lines[0], "Angriffsschaden des Stabs: 1,02")


## Mit Qualität steht der Schaden, der wirkt, und der Aufschlag: 1,02 × 1,2 = 1,224 → 1,22.
func test_the_staff_tells_its_damage_with_quality() -> void:
	var staff := _content.get_item("warlock_staff") as StaffItemDef

	var lines := RuneTexts.build_staff_lines(
		staff,
		ItemQuality.Tier.MASTERWORK,
		StaffRuneSet.create(&"fireball", {}),
		_content,
		_content.runes.ui
	)

	assert_eq(lines[0], "Angriffsschaden des Stabs: 1,22 (+20 % Qualität)")


func test_the_character_window_names_the_staff_as_the_source() -> void:
	var definition := Stats.get_definition(Stats.StatKey.ATTACK_DAMAGE)

	var text := StatRow.format_breakdown(definition, StatBreakdown.create(1.2, 0.15, 0.0, 1.35))

	# Der Stab als Zahl, die Prozente in Prozent (Daniel 07.12.): 1,2; +0,15 → +15 %; 1,35 → 135 %.
	assert_eq(text, "Stab 1,2 · Ausrüstung +15 % · Gesamt 135 %")


## Daniels Beispiel (07.12.): Stab 1,02, Ausrüstung +0,092, zusammen 1,112.
func test_the_character_window_shows_attack_damage_in_percent_with_one_decimal() -> void:
	var definition := Stats.get_definition(Stats.StatKey.ATTACK_DAMAGE)

	var text := StatRow.format_breakdown(definition, StatBreakdown.create(1.02, 0.092, 0.0, 1.112))

	assert_eq(text, "Stab 1,02 · Ausrüstung +9,2 % · Gesamt 111,2 %")
