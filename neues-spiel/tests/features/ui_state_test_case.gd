class_name UiStateTestCase
extends GutTest
## Gemeinsame Hilfen der Panel-Tests: Die Panels lesen den echten Autoload `GameState` (die Szenen
## kennen keinen anderen). Jeder Test bekommt ihn mit einem eigenen `SaveService` und einer
## `FakeSaveRepository` frisch eingerichtet (`GameState.setup` vergisst den alten Zustand), und nach
## dem Test steht er wieder wie beim Start des Projekts: ohne Repository, ohne Spiel. So berührt
## kein Test den echten Spielstand unter `user://`, und die Reihenfolge der Tests ist egal.

var game_content: GameContent
var repository: FakeSaveRepository


func before_all() -> void:
	game_content = SaveFixture.load_content()


func before_each() -> void:
	repository = FakeSaveRepository.new()
	SaveService.setup(repository)
	GameState.setup(game_content, SaveService)
	# Auch die Hauptszene berührt in keinem Test die echten Einstellungen oder Patchnotes, und den
	# Maßstab der UI-Größe bekommt eine Fälschung statt des Fensters des Testlaufs.
	MainScreen.default_settings_repository = FakeSettingsRepository.new()
	MainScreen.default_changelog_source = FakeChangelogSource.new()
	MainScreen.default_display_adapter = FakeDisplayAdapter.new()


func after_each() -> void:
	MainScreen.default_settings_repository = null
	MainScreen.default_changelog_source = null
	MainScreen.default_display_adapter = null
	InterfaceService.setup(InterfaceService.interface_config)
	SaveService.setup(null)
	GameState.setup(game_content, SaveService)


## Lädt dieses Spiel über die Fälschung (so wie es die Hauptszene mit `start()` tut) und leert die
## Schreibvorgänge, damit ein Test nur sieht, was seine Aktion speichert.
func start_game_with(save_data: SaveData) -> void:
	repository.load_outcome = LoadedSave.create(save_data)
	GameState.start()
	repository.saved_documents.clear()


## Ein neuer Charakter (Starter-Items im Lager) mit diesem Inventar.
func new_character_with_inventory(inventory: Dictionary[String, int]) -> SaveData:
	return SaveFixture.with_materials(SaveData.create_new(game_content), inventory, game_content)


## Ein neuer Charakter mit diesem Schmelz-Stand (Level, XP).
func new_character_with_smelting(
	level: int, xp: int, inventory: Dictionary[String, int]
) -> SaveData:
	var skills := SkillSet.create(SkillProgress.create(level, xp), SkillProgress.create_initial())
	return new_character_with_inventory(inventory).with_skills(skills)
