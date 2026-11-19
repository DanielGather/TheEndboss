extends GutTest

# Neu (PRD Balancing-Simulation 2.2): Ein `PlayerHitFilter` entscheidet je Mechanik, ob ihr Treffer
# ankommt. Ohne Filter (wie im Spiel) bleibt alles, wie es ist; tödlicher Schaden eines
# Schadens-Checks geht nie durch den Filter. Der Warlock meldet seine Arkankugeln als ARCANE_ORB.


## Schreibt jede Mechanik mit und lässt keinen Schaden durch.
class RecordingFilter:
	extends PlayerHitFilter
	var mechanics: Array[CombatMechanic.Kind] = []

	func filter(mechanic: CombatMechanic.Kind, _damage: float) -> float:
		mechanics.append(mechanic)
		return 0.0


func test_without_a_filter_the_damage_stays() -> void:
	assert_eq(PlayerHitFilter.apply(null, CombatMechanic.Kind.GRAVE_FIELD, 15.0), 15.0)


func test_no_damage_and_lethal_damage_skip_the_filter() -> void:
	var recording := RecordingFilter.new()

	assert_eq(PlayerHitFilter.apply(recording, CombatMechanic.Kind.ARCANE_ORB, 0.0), 0.0)
	assert_eq(PlayerHitFilter.apply(recording, CombatMechanic.Kind.ARCANE_ORB, INF), INF)
	assert_eq(recording.mechanics, [] as Array[CombatMechanic.Kind])


func test_a_filter_decides_what_arrives() -> void:
	var recording := RecordingFilter.new()

	assert_eq(PlayerHitFilter.apply(recording, CombatMechanic.Kind.ROTATING_BEAMS, 20.0), 0.0)
	assert_eq(
		recording.mechanics, [CombatMechanic.Kind.ROTATING_BEAMS] as Array[CombatMechanic.Kind]
	)


func test_the_warlock_reports_his_arcane_orbs_to_the_filter() -> void:
	# Eine Kugel je Sekunde auf die Figur 200 unter dem Boss: ohne Filter trifft sie, mit dem
	# Filter kommt nichts an, und er hat die Arkankugel gesehen.
	var player := WarlockBossFixture.player_at(WarlockBossFixture.START + Vector2(0.0, 200.0))
	var unfiltered := WarlockBossFixture.build(WarlockBossFixture.shooting_gameplay_config())
	var filtered := WarlockBossFixture.build(WarlockBossFixture.shooting_gameplay_config())
	var recording := RecordingFilter.new()
	filtered.hit_filter = recording
	var unfiltered_damage := 0.0
	var filtered_damage := 0.0

	for frame in 250:
		unfiltered_damage += WarlockBossFixture.step(unfiltered, 16.0, player)
		filtered_damage += WarlockBossFixture.step(filtered, 16.0, player)

	assert_gt(unfiltered_damage, 0.0)
	assert_eq(filtered_damage, 0.0)
	assert_true(recording.mechanics.has(CombatMechanic.Kind.ARCANE_ORB))
