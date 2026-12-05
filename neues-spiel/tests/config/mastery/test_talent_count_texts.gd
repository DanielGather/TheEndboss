extends GutTest

# Neu (Wunsch von Daniel, 05.12.2026): Die Stärke der Talente passt grammatisch zur Zahl („1 Lanze“,
# „3 Lanzen“). Wortlaute aus den echten Talent-Texten der Dungeon-UI.

const UI_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ui_config.tres"

var _texts: UpgradeStrengthTexts


func before_all() -> void:
	_texts = (load(UI_CONFIG_PATH) as DungeonUiConfig).strength_texts


func test_the_talent_texts_are_valid() -> void:
	assert_eq(_texts.chain_lightning_talents.validate(), [] as Array[String])
	assert_eq(_texts.ember_beam_talents.forms.validate(), [] as Array[String])
	assert_eq(_texts.ember_beam_talents.validate(), [] as Array[String])
	assert_eq(_texts.frost_lance_talents.forms.validate(), [] as Array[String])
	assert_eq(_texts.frost_lance_talents.validate(), [] as Array[String])
	assert_eq(_texts.pulse_talents.forms.validate(), [] as Array[String])
	assert_eq(_texts.rune_mine_talents.forms.validate(), [] as Array[String])


func test_hammer_blow_points() -> void:
	var chain := _texts.chain_lightning_talents
	assert_eq(chain.describe_hammer_blow(1.0), "Jeder weitere Einschlag: +1 Punkt Krit-Chance")
	assert_eq(chain.describe_hammer_blow(10.0), "Jeder weitere Einschlag: +10 Punkte Krit-Chance")


func test_eye_of_storm_jumps() -> void:
	var chain := _texts.chain_lightning_talents
	assert_eq(chain.describe_eye_of_storm(1), "Im Stand: +1 Sprung")
	assert_eq(chain.describe_eye_of_storm(2), "Im Stand: +2 Sprünge")


func test_prism_and_refraction_side_beams() -> void:
	var forms := _texts.ember_beam_talents.forms
	assert_eq(forms.describe_prism(1, 35.0, 4), "1 Nebenstrahl je 35 %, eigene Hitze (bis 4)")
	assert_eq(forms.describe_prism(2, 35.0, 4), "2 Nebenstrahlen je 35 %, eigene Hitze (bis 4)")
	assert_eq(forms.describe_refraction(1, 5), "1 Nebenstrahl (mit Streulicht bis 5)")
	assert_eq(forms.describe_refraction(3, 5), "3 Nebenstrahlen (mit Streulicht bis 5)")


func test_torch_targets() -> void:
	var forms := _texts.ember_beam_talents.forms
	assert_eq(forms.describe_torch(50.0, 30.0, 2.0, 1), "Kegel 30°, 50 % Weite, Hitze ×2, 1 Ziel")
	assert_eq(forms.describe_torch(50.0, 30.0, 2.0, 8), "Kegel 30°, 50 % Weite, Hitze ×2, 8 Ziele")


func test_beacon_ticks_and_counter_light_beams() -> void:
	var forms := _texts.ember_beam_talents.forms
	assert_eq(forms.describe_beacon(2000.0, 1), "Kreist: Runde in 2 s, 1 Takt je Gegner")
	assert_eq(forms.describe_beacon(2000.0, 5), "Kreist: Runde in 2 s, 5 Takte je Gegner")
	assert_eq(forms.describe_counter_light(1), "1 Strahl kreist")
	assert_eq(forms.describe_counter_light(2), "2 Strahlen kreisen")


func test_outburst_ticks() -> void:
	var beam := _texts.ember_beam_talents
	assert_eq(beam.describe_outburst(90.0, 1), "Volle Hitze bricht aus: Umkreis 90, 1 Takt")
	assert_eq(beam.describe_outburst(90.0, 5), "Volle Hitze bricht aus: Umkreis 90, 5 Takte")


func test_fan_and_star_fan_lances() -> void:
	var forms := _texts.frost_lance_talents.forms
	assert_eq(forms.describe_fan(1, 45.0, 100.0), "1 Lanze im Abstand von 0,1 s, je 45 %")
	assert_eq(forms.describe_fan(3, 45.0, 100.0), "3 Lanzen im Abstand von 0,1 s, je 45 %")
	assert_eq(forms.describe_star_fan(1, 25), "1 Lanze je Fächer, bis 25 je Wurf")
	assert_eq(forms.describe_star_fan(5, 25), "5 Lanzen je Fächer, bis 25 je Wurf")


func test_shatter_chain_frozen() -> void:
	var lance := _texts.frost_lance_talents
	assert_eq(
		lance.describe_shatter_chain(1), "Scherben zersplittern bis zu 1 weiteren Eingefrorenen"
	)
	assert_eq(
		lance.describe_shatter_chain(4), "Scherben zersplittern bis zu 4 weitere Eingefrorene"
	)


func test_twin_pulse_and_center_crit() -> void:
	var forms := _texts.pulse_talents.forms
	assert_eq(forms.describe_twin_pulse(1, 250.0, 60.0), "1 Puls im Abstand von 0,25 s, je 60 %")
	assert_eq(forms.describe_twin_pulse(2, 250.0, 60.0), "2 Pulse im Abstand von 0,25 s, je 60 %")
	assert_eq(forms.describe_center_crit(1.0), "Mittelschlag: +1 Punkt Krit-Chance")
	assert_eq(forms.describe_center_crit(25.0), "Mittelschlag: +25 Punkte Krit-Chance")


func test_glyph_ring_and_dense_field_mines() -> void:
	var forms := _texts.rune_mine_talents.forms
	assert_eq(forms.describe_glyph_ring(5, 1, 40.0), "Jedes 5. Legen: 1 kleine Mine mit 40 %")
	assert_eq(forms.describe_glyph_ring(5, 4, 40.0), "Jedes 5. Legen: 4 kleine Minen mit 40 %")
	assert_eq(forms.describe_dense_field(1), "+1 Mine gleichzeitig")
	assert_eq(forms.describe_dense_field(2), "+2 Minen gleichzeitig")
