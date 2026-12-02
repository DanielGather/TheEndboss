extends GutTest

# Neu (PRD GUI-Untermenüs P13): Die Texte der Leerzustände und der Grund am gesperrten Knopf
# „Prägen“ stehen in der `RelicImprintConfig` und dürfen nicht leer sein (Regel 8).

const CONFIG_PATH: String = "res://src/config/relics/relic_imprint_config.tres"


func test_the_shipped_config_is_valid() -> void:
	var config := load(CONFIG_PATH) as RelicImprintConfig

	assert_eq(config.validate(), [] as Array[String])


func test_an_empty_reason_text_is_reported() -> void:
	var config := (load(CONFIG_PATH) as RelicImprintConfig).duplicate() as RelicImprintConfig
	config.choose_relic_text = " "

	assert_eq(config.validate(), ["choose_relic_text darf nicht leer sein."] as Array[String])
