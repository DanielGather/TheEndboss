extends GutTest

# Kartenbilder der Level-up-Auswahl (Daniel, 20.11.2026, zum Ausprobieren): Feuerwelle und
# Flammenmantel haben ein Flammenbild als Hintergrund. Es ist abgedunkelt und die Schrift hat einen
# dunklen Umriss, damit sie auch vor hellen Flammen lesbar bleibt (Werte in der `DungeonUiConfig`).
# Eine Option ohne Bild bleibt einfarbig wie bisher. Seit dem Abend des 20.11.2026: alle Karten des
# Meteorschauers mit Meteorhagel, die neutralen Werte-Karten (Schaden, Tempo, Krit, Abklingzeit,
# Radius, Ersatzkarten) mit dem blauen Nebelrahmen, Feuersturm, Glutherz und Funkenseelen mit
# eigenem Bild. Seit dem 21.11.2026 auch der Mehrfachschuss.

const OverlayScene = preload("res://src/features/dungeon/ui/level_up_overlay.tscn")
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const WAVE_IMAGE: String = "res://assets/upgrade_cards/flammen_welle.png"
const CLOAK_IMAGE: String = "res://assets/upgrade_cards/flammen_umhang.png"
const METEOR_IMAGE: String = "res://assets/upgrade_cards/meteorhagel.png"
const NEUTRAL_IMAGE: String = "res://assets/upgrade_cards/nebelrahmen_blau.png"
const FIRESTORM_IMAGE: String = "res://assets/upgrade_cards/feuersturm.png"
const EMBER_HEART_IMAGE: String = "res://assets/upgrade_cards/flammendes_herz.png"
const SPARK_SOULS_IMAGE: String = "res://assets/upgrade_cards/funkenseele.png"
const MULTI_SHOT_IMAGE: String = "res://assets/upgrade_cards/mehrfachschuss_feuerbaelle.png"

var _abilities: DungeonAbilitiesConfig
var _ui: DungeonUiConfig


func before_each() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func after_each() -> void:
	get_tree().paused = false


func _card_for(option_id: String) -> LevelUpCard:
	var overlay := OverlayScene.instantiate() as LevelUpOverlay
	_ui = overlay.ui_config
	add_child_autofree(overlay)
	var options: Array[AbilityUpgradeOption] = [_abilities.get_upgrade(option_id)]
	overlay.show_choices(options, 2)
	return overlay.get_cards()[0]


func test_fire_wave_and_flame_cloak_have_their_images() -> void:
	assert_eq(_abilities.get_upgrade("fire_wave").card_background.resource_path, WAVE_IMAGE)
	assert_eq(_abilities.get_upgrade("flame_cloak").card_background.resource_path, CLOAK_IMAGE)
	assert_null(_abilities.get_upgrade("fireball_piercing").card_background)


func test_multi_shot_has_its_image() -> void:
	assert_eq(_abilities.get_upgrade("multi_shot").card_background.resource_path, MULTI_SHOT_IMAGE)


func test_firestorm_ember_heart_and_spark_souls_have_their_images() -> void:
	assert_eq(_abilities.get_upgrade("firestorm").card_background.resource_path, FIRESTORM_IMAGE)
	assert_eq(
		_abilities.get_upgrade("ember_heart").card_background.resource_path, EMBER_HEART_IMAGE
	)
	assert_eq(
		_abilities.get_upgrade("spark_souls").card_background.resource_path, SPARK_SOULS_IMAGE
	)


func test_meteor_and_neutral_cards_have_their_images() -> void:
	for meteor_id: String in [
		"unlock_meteor_shower",
		"meteor_shower_extra_meteors",
		"meteor_shower_radius_boost",
		"meteor_shower_damage_boost",
	]:
		assert_eq(
			_abilities.get_upgrade(meteor_id).card_background.resource_path, METEOR_IMAGE, meteor_id
		)
	var neutral_ids: Array[String] = ["quick_cast", "filler_heal", "filler_exp"]
	for base: String in ["glowing_power", "wide_flames", "swift_feet", "sharp_eye", "deadly_force"]:
		for suffix: String in ["", "_rare", "_epic", "_legendary"]:
			neutral_ids.append(base + suffix)
	for neutral_id in neutral_ids:
		assert_eq(
			_abilities.get_upgrade(neutral_id).card_background.resource_path,
			NEUTRAL_IMAGE,
			neutral_id
		)


func test_a_card_with_an_image_shows_it_dimmed() -> void:
	var card := _card_for("fire_wave")

	assert_true((card.get_node("%Background") as Control).visible)
	var image := card.get_node("%BackgroundImage") as TextureRect
	assert_eq(image.texture.resource_path, WAVE_IMAGE)
	assert_eq((card.get_node("%BackgroundDim") as ColorRect).color, _ui.card_background_dim_color)


func test_the_text_on_an_image_gets_a_dark_outline() -> void:
	var card := _card_for("flame_cloak")

	for label_name: String in ["NameLabel", "StrengthLabel", "DescriptionLabel", "PicksLabel"]:
		var label := card.get_node("%" + label_name) as Label
		assert_eq(
			label.get_theme_constant(&"outline_size"),
			_ui.card_background_text_outline_px,
			label_name
		)
		assert_eq(
			label.get_theme_color(&"font_outline_color"),
			_ui.card_background_text_outline_color,
			label_name
		)


func test_on_an_image_the_frame_draws_only_its_border() -> void:
	# Die halbdurchsichtige Fläche des Rahmens würde das Bild beim Darüberfahren fast verdecken; der
	# Rahmen zeigt den Zustand dann nur über seinen Rand.
	var frame := _card_for("fire_wave").get_button()

	for state: StringName in [&"normal", &"hover", &"pressed"]:
		assert_false((frame.get_theme_stylebox(state) as StyleBoxFlat).draw_center, state)


func test_a_card_without_an_image_stays_plain() -> void:
	var card := _card_for("fireball_piercing")

	assert_false((card.get_node("%Background") as Control).visible)
	assert_true((card.get_button().get_theme_stylebox(&"normal") as StyleBoxFlat).draw_center)
	assert_eq((card.get_node("%NameLabel") as Label).get_theme_constant(&"outline_size"), 0)


func test_the_outline_must_not_be_negative() -> void:
	var ui := DungeonUiConfig.new()
	ui.card_background_text_outline_px = -1

	assert_has(
		ui.validate(),
		"card_background_text_outline_px muss endlich und mindestens 0 sein (ist -1.0)."
	)
