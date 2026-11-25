extends GutTest

# Neu: das Zeichen der Ruhigen Hand prüft sich selbst (Regel 8), die .tres ist gültig.


func test_every_file_is_valid() -> void:
	var configs := ResourceScan.load_all_of_class("res://src/config/mastery", SteadyHandViewConfig)

	assert_gt(configs.size(), 0)
	for config in configs:
		assert_eq((config as SteadyHandViewConfig).validate(), [] as Array[String])


func test_without_an_icon_it_is_rejected() -> void:
	assert_eq(SteadyHandViewConfig.new().validate(), ["icon_texture fehlt."] as Array[String])
