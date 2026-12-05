extends GutTest

# Neu (Wunsch von Daniel, 05.12.2026): Die Stärke auf Karten und Runen passt grammatisch zur Zahl,
# „+1 Sprung“, aber „+2 Sprünge“. Wortlaute aus der echten `UpgradeStrengthTexts` der Dungeon-UI.

const UI_CONFIG_PATH: String = "res://src/config/dungeon/dungeon_ui_config.tres"

var _texts: UpgradeStrengthTexts


func before_all() -> void:
	_texts = (load(UI_CONFIG_PATH) as DungeonUiConfig).strength_texts


func test_the_texts_are_valid() -> void:
	assert_eq(_texts.validate(), [] as Array[String])


func test_one_extra_projectile_is_one_fireball() -> void:
	assert_eq(_texts.describe_additional_projectiles(1, 30.0), "+1 Feuerball (±30°)")
	assert_eq(_texts.describe_additional_projectiles(2, 30.0), "+2 Feuerbälle (±30°)")


func test_one_extra_meteor() -> void:
	assert_eq(_texts.describe_meteor_extra_strikes(1), "+1 Meteor je Schauer")
	assert_eq(_texts.describe_meteor_extra_strikes(2), "+2 Meteore je Schauer")


func test_one_extra_jump() -> void:
	assert_eq(_texts.describe_extra_jumps(1), "+1 Sprung")
	assert_eq(_texts.describe_extra_jumps(2), "+2 Sprünge")


func test_one_split_beam_target() -> void:
	assert_eq(
		_texts.describe_split_beam(1, 40.0), "Spaltet sich auf 1 weiteres Ziel mit 40 % Schaden"
	)
	assert_eq(
		_texts.describe_split_beam(2, 40.0), "Spaltet sich auf 2 weitere Ziele mit 40 % Schaden"
	)


func test_one_extra_ember_spirit() -> void:
	assert_eq(_texts.describe_pack(1), "+1 Glutgeist")
	assert_eq(_texts.describe_pack(2), "+2 Glutgeister")
