extends GutTest

# Neu (PRD Balancing-Simulation, Etappe 7): Die Texte des Simulations-Fensters prüfen sich selbst
# (Platzhalter, ein Name je Mechanik, Farbstufen in Reihenfolge); die Erfolgsquote wird zur
# Bewertung, deren Farbe die Zelle zeigt.


func test_the_real_config_is_valid_and_names_every_mechanic() -> void:
	var configs := ResourceScan.load_all_of_class("res://src/config/balancing", SimulationUiConfig)

	assert_eq(configs.size(), 1)
	var config := configs[0] as SimulationUiConfig
	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.get_mechanic_name(CombatMechanic.Kind.ENEMY_ARROW), "Pfeil")


func test_the_success_rate_becomes_a_rating() -> void:
	var config := SimulationUiConfig.new()

	assert_eq(config.get_rating(1.0), RecommendedPower.Rating.EASY)
	assert_eq(config.get_rating(0.9), RecommendedPower.Rating.EASY)
	assert_eq(config.get_rating(0.75), RecommendedPower.Rating.FAIR)
	assert_eq(config.get_rating(0.3), RecommendedPower.Rating.HARD)
	assert_eq(config.get_rating(0.0), RecommendedPower.Rating.VERY_HARD)


func test_missing_names_and_unordered_steps_are_reported() -> void:
	var config := SimulationUiConfig.new()
	config.mechanic_names = ["Berührung"] as Array[String]
	config.fair_min_rate = 0.95
	config.boss_cell_format = "{rate} %"

	var problems := config.validate()

	assert_true(
		problems.has("mechanic_names braucht %d Namen (ist 1)." % CombatMechanic.Kind.size())
	)
	assert_true(problems.has("Farbstufen: fair_min_rate <= easy_min_rate <= 1."))
	assert_true(problems.has('boss_cell_format braucht den Platzhalter "{time}".'))
	assert_eq(problems.size(), 4, "dazu die Platzhalter {time} und {hp} der Boss-Zelle")
