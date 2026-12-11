extends GutTest

# Neu (die Referenz zeigt im Level-up-Overlay nur Name und Beschreibung): die Stärke jedes Upgrades
# als Text. Die Zahlen kommen aus dem Effekt der echten Option in `dungeon_abilities.tres`
# (dungeon-ability-upgrades.config.ts: Doppelschuss 2 × 30°, 5 %, 5 %, 0,5, vier Ringstufen,
# Durchschlag 1, Explosion 80 / 0,6, drei Freischaltungen, 15 %, 2 Meteore, 20 %, 20 %), nie aus
# einem zweiten Wert. Regel 8: Config-Test mit `validate()`.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const UI_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ui_config.tres"

## Die Stärke der Stufe 1 jeder Option; die späteren Stufen stehen in `EXPECTED_LATER_STRENGTHS`.
const EXPECTED_STRENGTHS: Dictionary[String, String] = {
	"quick_cast": "−10 % Abklingzeit",
	"glowing_power": "+2 % erhöhter Schaden",
	"glowing_power_rare": "+5 % erhöhter Schaden",
	"glowing_power_epic": "+9 % erhöhter Schaden",
	"glowing_power_legendary": "+20 % erhöhter Schaden",
	"wide_flames": "+2 % AOE-Radius",
	"wide_flames_rare": "+5 % AOE-Radius",
	"wide_flames_epic": "+9 % AOE-Radius",
	"wide_flames_legendary": "+20 % AOE-Radius",
	"swift_feet": "+2 % Bewegungsgeschwindigkeit",
	"swift_feet_rare": "+5 % Bewegungsgeschwindigkeit",
	"swift_feet_epic": "+9 % Bewegungsgeschwindigkeit",
	"swift_feet_legendary": "+20 % Bewegungsgeschwindigkeit",
	"sharp_eye": "+3 % Krit-Chance",
	"sharp_eye_rare": "+5 % Krit-Chance",
	"sharp_eye_epic": "+8 % Krit-Chance",
	"sharp_eye_legendary": "+15 % Krit-Chance",
	"deadly_force": "+10 % Krit-Schaden",
	"deadly_force_rare": "+15 % Krit-Schaden",
	"deadly_force_epic": "+25 % Krit-Schaden",
	"deadly_force_legendary": "+40 % Krit-Schaden",
	"fireball_base_damage_boost": "+12 % erhöhter Schaden",
	"fire_wave": "Neue Fähigkeit",
	"flame_cloak": "Neue Fähigkeit",
	"unlock_meteor_shower": "Neue Fähigkeit",
	"ember_heart": "+0,2 Leben/s · heilt 25 % des fehlenden Lebens",
	"filler_heal": "Heilt 50 % des fehlenden Lebens",
	"filler_exp": "+50 EXP",
	"spark_souls": "1 Funken je EXP-Orb",
	"phoenix_ash": "Einmal wiederbeleben mit 50 % Leben, dazu eine Explosion",
	"firestorm": "Neue Fähigkeit",
	"fireball_korona": "Flammenschweif 1 s, 10 % je 0,25 s",
	"fireball_shard_rain": "Splitter zerfallen noch einmal in 2",
	"fireball_wildfire": "+50 % Pfützenradius",
	"chain_endless_spark": "Springt auch auf getroffene Gegner, je Sprung −10 %",
	"chain_world_thunder": "Jeder Einschlag trifft auch im Umkreis 90",
	"chain_storm_wall": "Linie in beide Richtungen, je 70 %",
	"pulse_avalanche": "Walze ×2 Reichweite",
	"pulse_black_hole": "Mittelschlag hält 0,5 s fest",
	"pulse_polyphony": "Jeder Puls +25 % Radius gegenüber dem vorigen",
	"lance_polar_wind": "Übrige Lanzen lenken nach dem Zersplittern um",
	"lance_ice_prison": "Eisring im Umkreis 90 statt Wand",
	"lance_frost_cascade": "Eingefrorene platzen im Umkreis 70, bis 4",
	"beam_spectrum": "Nebenstrahlen in den übrigen Elementen",
	"beam_plasma_flame": "Brenner bis +200 % Hitze",
	"beam_fire_mill": "Stößt 40 px in Drehrichtung",
	"spirits_spark_sea": "Erlischt ein Geist: 2 Funken je 50 %",
	"spirits_titan": "Der Koloss bildet sich sofort neu",
	"spirits_wisp_brood": "Treffer: Irrlicht für 3 s, 30 %, bis 4",
	"mine_bombardment": "Teilt sich beim Sprung: 2 × 60 %",
	"mine_glyph_ban": "Ring hält Gegner bis 2 s fest",
	"mine_second_ignition": "Legt einmal eine neue mit 50 %",
	"meteor_worldbreaker": "Preis: +30 % Abklingzeit, ×1,5 Vorwarnzeit",
	"meteor_starfall": "Preis: −60 % Schaden, ×2,4 Abklingzeit",
	"meteor_ember_crater": "Preis: −30 % Einschlagschaden",
	"firewave_shockwave": "Preis: −25 % Schaden",
	"firewave_echo": "Preis: +25 % Abklingzeit",
	"firewave_heartbeat": "Preis: −40 % Radius, −60 % Schaden je Puls",
	"cloak_heat_up": "Preis: −40 % Schaden",
	"cloak_corpse_igniter": "Preis: −25 % Schaden",
	"cloak_ember_armor": "Preis: −40 % Radius",
	"ember_quake": "Neue Fähigkeit",
	"world_blaze": "Neue Fähigkeit",
	"eternal_ember": "Phönixasche lädt sich nach 120 s wieder auf",
	"fire_power": "+4 % erhöhter Schaden",
	"fire_power_rare": "+10 % erhöhter Schaden",
	"fire_power_epic": "+18 % erhöhter Schaden",
	"fire_power_legendary": "+35 % erhöhter Schaden",
	"storm_power": "+4 % erhöhter Schaden",
	"storm_power_rare": "+10 % erhöhter Schaden",
	"storm_power_epic": "+18 % erhöhter Schaden",
	"storm_power_legendary": "+35 % erhöhter Schaden",
	"projectile_force": "+4 % erhöhter Schaden",
	"projectile_force_rare": "+10 % erhöhter Schaden",
	"projectile_force_epic": "+18 % erhöhter Schaden",
	"projectile_force_legendary": "+35 % erhöhter Schaden",
	"chain_strength": "+4 % erhöhter Schaden",
	"chain_strength_rare": "+10 % erhöhter Schaden",
	"chain_strength_epic": "+18 % erhöhter Schaden",
	"chain_strength_legendary": "+35 % erhöhter Schaden",
	"precise_projectiles": "+6 % Krit-Chance",
	"precise_projectiles_rare": "+10 % Krit-Chance",
	"precise_projectiles_epic": "+16 % Krit-Chance",
	"precise_chains": "+6 % Krit-Chance",
	"precise_chains_rare": "+10 % Krit-Chance",
	"precise_chains_epic": "+16 % Krit-Chance",
	"flight_wind": "+10 % Geschosstempo",
	"flight_wind_rare": "+20 % Geschosstempo",
	"flight_wind_epic": "+35 % Geschosstempo",
	"second_call": "−15 % Abklingzeit",
	"smolder": "+20 % erhöhter Schaden gegen Brennende",
	"execution": "+30 % erhöhter Schaden unter 30 % Leben",
	"voltage_spike": "+15 Punkte Krit-Chance gegen Geschockte",
	"opening_strike": "Der erste Treffer auf jeden Gegner ist kritisch",
	"spark_igniter": "Krits legen Zustände 2-mal so stark auf",
	"life_spark": "Lebensraub bei Krits 2-mal so hoch",
	"narrowing": "30 % mehr Schaden, −1 Geschoss, Begleiter, Falle (nie unter 1)",
	"glass_power": "40 % mehr Schaden, −20 % maximales Leben",
	"purity": "25 % mehr Schaden, solange alle Fähigkeiten ein Element haben",
	"extra_shot": "+1 Geschoss je Wurf",
	"pierce_shot": "+1 Gegner durchschlagen",
	"bounce_shot": "Geschosse prallen 1-mal ab (mit Abpraller doppelt)",
	"keen_sense": "Geschosse lenken 45° je s (mit Zielsuche doppelt)",
	"impact_splinters": "Zerfällt beim Treffer in 3 Splitter mit je 25 % Schaden",
	"relay": "+1 Sprung",
	"far_jump": "+20 % Sprungweite",
	"forking": "Der erste Sprung teilt sich (+1 Ast)",
	"chain_force": "Jeder Sprung +6 % stärker als der davor",
	"feedback": "Heilt 0,5 % Leben je getroffenem Gegner",
	"second_layer": "Zweiter Ring außen mit 50 % Schaden",
	"retaliation": "Nahkampftreffer: sofort ein Takt (höchstens alle 1 s)",
	"thick_air": "Gegner in der Aura 15 % langsamer",
	"quake_echo": "Flächen wiederholen sich nach 0,5 s mit 30 %",
	"whirl_pull": "Flächen ziehen 30 px zur Mitte (mit Strudel doppelt)",
	"long_burn": "Brand +1 s",
	"flying_fire": "Brandtod: Brand springt auf 2 Gegner (100 px)",
	"ash_explosion": "Brandtod: Explosion mit 15× Takt (70 px)",
	"high_current": "Schock +15 % stärker",
	"short_circuit": "Schocktod: Blitz auf 2 Gegner mit 60 %",
	"biting_cold": "Kälte +15 % stärker",
	"deep_sleep": "Einfrieren +0,5 s",
	"shatter_death": "Frosttod: Scherben auf 3 Gegner mit 40 %",
	"frostbite": "+20 % erhöhter Schaden gegen Eingefrorene",
	"brittle_break": "+50 Punkte Krit-Schaden gegen Eingefrorene",
	"frost_power": "+4 % erhöhter Schaden",
	"frost_power_rare": "+10 % erhöhter Schaden",
	"frost_power_epic": "+18 % erhöhter Schaden",
	"frost_power_legendary": "+35 % erhöhter Schaden",
	"current_flow": "Schock springt auf 1 Gegner (50 % Stärke)",
	"fireball_twin_shot": "+1 Geschoss je Wurf",
	"fireball_heat_core": "+15 % Fläche des Feuerballs",
	"fireball_swift_fire": "−8 % Abklingzeit",
	"chain_full_charge": "+12 % erhöhter Schaden",
	"chain_branch": "+1 Startziel",
	"chain_spark_arc": "+15 % Sprungweite",
	"chain_lightning_path": "+1 Sprung",
	"fireball_fire_ring": "2 Glutkugeln, je 50 % Schaden",
	"fireball_solar_system": "4 Glutkugeln, je 70 % Schaden",
	"fireball_salvo": "5 Würfe je Salve, 30 % mehr Würfe",
	"fireball_drum_fire": "8 Würfe je Salve, 30 % mehr Würfe, je +6 %",
	"fireball_sky_fire": "Jeder 3. Wurf auch von oben, 100 %",
	"fireball_fire_rain": "Jeder Wurf auch von oben, 100 %",
	"chain_ball_lightning": "1 Blitzkugel, 60 % Schaden",
	"chain_plasma_balls": "3 Blitzkugeln, je 60 % Schaden",
	"chain_steady_discharge": "2-mal so oft, je 55 % Schaden",
	"chain_thunderstorm": "3-mal so oft, je 45 %, wechselnde Ziele",
	"chain_conductor": "Tod nach Treffer: Kette mit 40 % (höchstens 3/s)",
	"chain_cascade": "Ketten lösen Ketten aus, 40 % (höchstens 6/s)",
	"fireball_ember_ring": "Jede Welle: 8 Feuerbälle, je 60 % Schaden",
	"chain_thunder_crown": "Jeder Takt: Kettenblitz mit 50 % Schaden",
	"pulse_shock_front": "Jeder Puls: Puls 150 px voraus mit 60 %",
	"lance_thorn_cloak": "Jeder Takt: Lanze auf den Kältesten mit 60 %",
	"beam_sun_corona": "Jeder Takt: Strahlentakt mit 100 % auf jeden im Mantel",
	"spirits_fire_drakes": "Jeder Einschlag: Geisterstoß mit 150 % im Umkreis",
	"mine_wave": "Jede Welle: Minen alle 120 px, 4 Strahlen, je 60 %",
	"plasma": "Brennende Geschockte zünden alles im Umkreis 40 an",
	"glowing_wire": "40 % Schaden als Blitz, Zustand 40 %",
	"thermal_shock": "Feuer auf Eingefrorene: 200 % im Umkreis 90",
	"superconductor": "Ketten springen frei zwischen Eingefrorenen",
	"cold_ember": "40 % Schaden als Frost, Zustand 40 %",
	"thaw": "40 % Schaden als Feuer, Zustand 40 %",
	"frost_spark": "40 % Schaden als Blitz, Zustand 40 %",
	"icy_fire": "40 % Schaden als Frost, Zustand 40 %",
	"burning_storm": "40 % Schaden als Feuer, Zustand 40 %",
	"pulse_force": "+12 % erhöhter Schaden",
	"pulse_width": "+10 % AOE-Radius",
	"pulse_beat": "−8 % Abklingzeit",
	"pulse_glow": "+15 % Zustandsstärke",
	"lance_ice_tip": "+12 % erhöhter Schaden",
	"lance_twin_lance": "+1 Geschoss je Wurf",
	"lance_cold_breath": "+12 % Kälte der Lanze",
	"lance_ice_drill": "+1 Gegner durchschlagen",
	"beam_heat": "+12 % erhöhter Schaden",
	"beam_far_beam": "+10 % Reichweite",
	"beam_preglow": "Heizt 15 % schneller auf",
	"beam_glow": "+15 % Zustandsstärke",
	"spirits_ember_bite": "+12 % erhöhter Schaden",
	"spirits_spirit_call": "+1 Glutgeist",
	"spirits_hunting_drive": "Geister greifen 10 % schneller an",
	"spirits_ember_life": "Geister leben 15 % länger",
	"mine_blast_force": "+12 % erhöhter Schaden",
	"mine_rune_supply": "+1 Mine gleichzeitig",
	"mine_arming": "Minen 15 % schneller scharf",
	"mine_blast_radius": "+10 % AOE-Radius",
	"lance_ice_mirror": "1 Eisspiegel, 50 % Schaden",
	"lance_mirror_hall": "3 Eisspiegel, je 50 % Schaden",
	"lance_cold_store": "Bis 6 Lanzen alle 4 s, je 110 %",
	"lance_lance_wall": "Bis 12 Lanzen alle 4 s, je 130 %",
	"lance_ice_rain": "Jede 3. Lanze auch von oben, 100 %",
	"lance_blizzard": "Jede Lanze auch von oben, 100 %",
	"pulse_stone": "Bis 3 Pulssteine, je 50 %",
	"pulse_stone_circle": "Bis 5 Pulssteine, je 50 %, im Kreis 80 %",
	"pulse_step_pulse": "Puls je 150 px gelaufen, sonst halb so oft",
	"pulse_march_beat": "Puls je 150 px gelaufen, Blink löst 2 Pulse aus",
	"pulse_far_pulse": "Jeder 2. Puls an der größten Gruppe",
	"pulse_pulse_rain": "Jeder Puls auch an der größten Gruppe, 60 %",
	"mine_rune_golem": "1 Runenträger legt jede 2. Mine",
	"mine_pioneer_squad": "2 Runenträger legen jede Mine",
	"mine_carpet": "4 Minen auf einmal in einer Linie, je 100 %",
	"mine_belt": "Zwei Linien aus je 4 Minen, je 60 %",
	"mine_corpse_rune": "Minen-Kill legt eine Mine mit 50 % (höchstens 3/s)",
	"mine_chain_field": "Minen-Kill legt eine Mine mit 80 %, auch Folgeminen (3/s)",
	"beam_glow_tower": "Bis 2 Gluttürme, je 60 %",
	"beam_tower_chain": "Bis 3 Gluttürme, je 60 %, Linien 20 %",
	"beam_heat_bursts": "Stöße von 1 s mit voller Hitze",
	"beam_lasting_glow": "Stöße von 2 s, die Hitze bleibt",
	"beam_glow_pillar": "Alle 3 s eine Glutsäule, 100 %",
	"beam_pillar_field": "Alle 3 s 3 Glutsäulen, je 100 %",
	"spirits_hort": "Ein Geisterhort ruft bis 3 Geister, je 100 %",
	"spirits_castle": "2 Geisterhorte rufen bis 3 Geister, je 130 %",
	"spirits_charge": "Alle Geister stoßen gemeinsam, je 140 %",
	"spirits_storm": "Alle Geister stoßen gemeinsam, je 140 %, jeder 3. doppelt",
	"spirits_bond": "1 Seelenbindung stößt doppelt so oft, 50 %",
	"spirits_chains": "3 Seelenbindungen stoßen doppelt so oft, je 50 %",
	"heat_buildup": "+5 % je 0,5 s am Ziel, höchstens 40 %",
	"wide_beam": "Strahl 12 px breit, Linie 30 %",
	"beam_split": "Zieltod: 1 s lang 1 Strahl mehr",
	"reinforcement": "+1 Begleiter",
	"element_heir": "Zustand der Begleiter +25 %",
	"ember_fall": "Erlöschen: Explosion 80 % (60 px)",
	"trap_supply": "+1 Falle gleichzeitig",
	"spark_gap": "Fallen zünden mit (Umkreis 80)",
	"mine_layer": "Blink legt eine Falle",
	"aura_glow": "+4 % erhöhter Schaden",
	"aura_glow_rare": "+10 % erhöhter Schaden",
	"aura_glow_epic": "+18 % erhöhter Schaden",
	"aura_glow_legendary": "+35 % erhöhter Schaden",
	"spirit_force": "+4 % erhöhter Schaden",
	"spirit_force_rare": "+10 % erhöhter Schaden",
	"spirit_force_epic": "+18 % erhöhter Schaden",
	"spirit_force_legendary": "+35 % erhöhter Schaden",
	"trap_lore": "+4 % erhöhter Schaden",
	"trap_lore_rare": "+10 % erhöhter Schaden",
	"trap_lore_epic": "+18 % erhöhter Schaden",
	"trap_lore_legendary": "+35 % erhöhter Schaden",
	"beam_force": "+4 % erhöhter Schaden",
	"beam_force_rare": "+10 % erhöhter Schaden",
	"beam_force_epic": "+18 % erhöhter Schaden",
	"beam_force_legendary": "+35 % erhöhter Schaden",
	"precise_traps": "+6 % Krit-Chance",
	"precise_traps_rare": "+10 % Krit-Chance",
	"precise_traps_epic": "+16 % Krit-Chance",
	"glow_focus": "+20 % Krit-Schaden",
	"glow_focus_rare": "+30 % Krit-Schaden",
	"glow_focus_epic": "+50 % Krit-Schaden",
	"clockwork": "−8 % Abklingzeit",
	"clockwork_rare": "−15 % Abklingzeit",
	"clockwork_epic": "−25 % Abklingzeit",
	"endurance": "Zustände 10 % länger",
	"endurance_rare": "Zustände 20 % länger",
	"endurance_epic": "Zustände 35 % länger",
}

## Die Stärke der Stufen 2 bis 5 der Fähigkeiten mit Stufen.
const EXPECTED_LATER_STRENGTHS: Dictionary[String, Array] = {
	"flame_cloak":
	[
		"+20 % AOE-Radius",
		"+30 % erhöhter Schaden",
		"−20 % Abklingzeit",
		"Gegner im Mantel: +10 % Schaden",
	],
	"spark_souls":
	[
		"2 Funken je EXP-Orb",
		"2 Funken je EXP-Orb, durchschlagen 1 Gegner",
	],
	"fire_wave":
	[
		"+25 % erhöhter Schaden",
		"−15 % Abklingzeit",
		"+25 % AOE-Radius",
		"Zweite Welle nach 0,4 s",
	],
	"unlock_meteor_shower":
	[
		"+2 Meteore je Schauer, +20 % AOE-Radius, +20 % Schaden",
		"+2 Meteore je Schauer, +20 % AOE-Radius, +20 % Schaden",
		"+2 Meteore je Schauer, +20 % AOE-Radius, +20 % Schaden",
		"+20 % AOE-Radius, +20 % Schaden",
	],
}


func _texts() -> UpgradeStrengthTexts:
	return (load(UI_CONFIG_PATH) as DungeonUiConfig).strength_texts


func test_the_effects_of_the_former_cards_still_describe_themselves() -> void:
	# Mehrfachschuss, Feuerring und Durchschlag sind keine Karten mehr (jetzt Runen); ihre Effekte
	# gibt es weiter.
	var multi_shot := FormerCardFixture.build_multi_shot()

	assert_eq(multi_shot.effect.describe_strength(_texts()), "+2 Feuerbälle (±30°)")
	assert_eq(
		multi_shot.get_effect_for_stack(2).describe_strength(_texts()), "+2 Feuerbälle (±60°)"
	)
	assert_eq(
		FormerCardFixture.build_ring().effect.describe_strength(_texts()), "+1 Ringstufe (von 4)"
	)
	assert_eq(
		FormerCardFixture.build_piercing().effect.describe_strength(_texts()),
		"+1 Gegner durchschlagen"
	)


func test_every_real_option_shows_its_strength_from_its_effect() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	assert_eq(abilities.upgrades.size(), EXPECTED_STRENGTHS.size(), "jede Option hat eine Zeile")

	for option in abilities.upgrades:
		assert_eq(
			option.effect.describe_strength(_texts()),
			EXPECTED_STRENGTHS.get(option.id, ""),
			option.id
		)


func test_every_later_stage_shows_its_strength_from_its_effect() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig

	for option_id in EXPECTED_LATER_STRENGTHS:
		var option := abilities.get_upgrade(option_id)
		var expected: Array = EXPECTED_LATER_STRENGTHS[option_id]
		for stage_index in expected.size():
			assert_eq(
				option.get_effect_for_stack(stage_index + 2).describe_strength(_texts()),
				expected[stage_index],
				"%s Stufe %d" % [option_id, stage_index + 2]
			)


func test_the_strength_follows_the_effect_not_a_second_value() -> void:
	var effect := DamageBonusEffect.new()
	effect.percent = 12.5

	assert_eq(effect.describe_strength(_texts()), "+12,5 % erhöhter Schaden")


func test_the_explosion_shows_its_damage_as_a_percentage_of_the_hit() -> void:
	var effect := ExplosionOnImpactEffect.new()
	effect.radius_px = 95.5
	effect.damage_multiplier = 1.25

	assert_eq(effect.describe_strength(_texts()), "Explosionsradius 95,5, 125 % Schaden")


func test_the_ring_counts_its_tiers() -> void:
	var effect := DirectionalRingEffect.new()
	effect.tier_angles_deg = [PackedFloat64Array([90.0]), PackedFloat64Array([180.0])]

	assert_eq(effect.describe_strength(_texts()), "+1 Ringstufe (von 2)")


func test_numbers_use_a_comma_and_at_most_two_decimals() -> void:
	assert_eq(UpgradeStrengthTexts.format_number(5.0), "5")
	assert_eq(UpgradeStrengthTexts.format_number(0.5), "0,5")
	assert_eq(UpgradeStrengthTexts.format_number(1.25), "1,25")
	assert_eq(UpgradeStrengthTexts.format_number(1.005), "1,01")
	assert_eq(UpgradeStrengthTexts.format_number(80.0), "80")


func test_a_default_set_of_texts_is_valid() -> void:
	assert_eq(UpgradeStrengthTexts.new().validate(), [] as Array[String])


func test_a_template_without_its_placeholder_is_rejected() -> void:
	var texts := UpgradeStrengthTexts.new()
	texts.explosion_format = "Explosionsradius {radius}"

	assert_string_contains(" ".join(texts.validate()), "explosion_format")
	assert_string_contains(" ".join(texts.validate()), "{damage}")


func test_an_empty_text_is_rejected() -> void:
	for property_name: String in ["unlock_text", "damage_bonus_format", "piercing_format"]:
		var texts := UpgradeStrengthTexts.new()
		texts.set(property_name, "  ")

		assert_string_contains(" ".join(texts.validate()), property_name)
