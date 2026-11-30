extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 9.2, Etappe 9): Die Faktoren der Stabeigenschaften für die
# Spielerstärke sind in der Simulation gemessen (`tools/measure_runes.gd`, 400 Boss-Kämpfe und 12
# Dungeon-Läufe je Messung). Zielwert einer Eigenschaft: rund 1,10, höchstens 5 Punkte daneben.

const TARGET: float = 1.1
const TOLERANCE: float = 0.05

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _trait_of(staff_id: String) -> StaffTraitDef:
	return (_content.get_item(staff_id) as StaffItemDef).staff_trait


func test_volley_and_burning_glass_are_within_five_points_of_the_target() -> void:
	# Gemessen: Salve 1,08, Brennglas 1,07 (mit 46 % Schaden je gebündeltem Geschoss).
	for staff_id: String in ["iron_staff_volley", "warlock_staff"]:
		assert_almost_eq(_trait_of(staff_id).power_dps_factor, TARGET, TOLERANCE + 0.0001, staff_id)


func test_the_mentor_counts_through_the_higher_rune_level() -> void:
	# Gemessen 1,07: genau der Schritt von Stufe 2 auf Stufe 3 der Rune. Die Stärke rechnet schon
	# mit dem Faktor der höheren Stufe, die Eigenschaft selbst zählt deshalb nicht noch einmal.
	assert_eq(_trait_of("copper_staff").power_dps_factor, 1.0)


func test_resonance_gives_choice_not_power() -> void:
	# Gemessen 0,99 (zweimal Schwere Glut gegen Schwere Glut und Schnelle Geschosse): Weil alle
	# Runen auf denselben Zielwert eingestellt sind, ist die zweite gleiche nicht stärker als eine
	# andere. Offen für Daniel (Bericht Etappe 9): Die Eigenschaft liegt damit unter dem Zielwert.
	assert_eq(_trait_of("iron_staff_resonance").power_dps_factor, 1.0)


func test_the_blood_pact_is_the_exception_with_more_damage_for_life() -> void:
	# Was der Erlass der Preise bringt, hängt von den Runen ab: Gemessen mit sechs Aufbauten aus
	# drei Runen der Stufe 3 (`measure_runes.gd -- 300 8 "Blutpakt Aufbau"`) liegt der Schaden
	# zwischen dem 1,07- und dem 1,50-Fachen dessen, was die Faktoren der Runen erwarten lassen.
	# Die Stärke rechnet mit dem höchsten Wert, damit das Budget kein Aufbau unterläuft. Dafür
	# kostet jede Rune Leben (PRD 4.4: „die Ausnahme mit Absicht“).
	var blood_pact := _trait_of("deathknight_staff") as StaffTraitLifePrice

	assert_eq(blood_pact.power_dps_factor, 1.5)
	assert_gt(blood_pact.power_dps_factor, TARGET + TOLERANCE)
	assert_gt(blood_pact.life_price_percent, 0.0)


func test_bundled_projectiles_deal_less_than_full_damage() -> void:
	var focus := _trait_of("warlock_staff") as StaffTraitFocusedProjectiles

	assert_eq(focus.extra_damage_percent, 46.0)
	assert_eq(focus.validate(), [] as Array[String])
