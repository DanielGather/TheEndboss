class_name WorkbenchTestCase
extends ItemGridBoardTestCase
## Gemeinsame Hilfen der Tests der Werkbank (PRD Item-Umschmieden 7, Etappe 4). Spielstand
## (`start_workbench`): der Standard-Spielstand, der Helm "hat-1" im aktiven Raster kommt aus der
## Krypta (Grundwert Leben T6, Lebensregeneration T6, ein Sockel; Herkunfts-Grenze T4,
## 2 Kupferbarren je Wurf), dazu die Materialien im Lager. Die Schulterplatten "shoulders-1" im
## Lager haben die Herkunft "test" und lassen sich nicht umschmieden; die Handschuhe "gloves-1"
## kommen aus der Krypta, haben aber keinen Sockel-Platz. "Animationen reduzieren" ist aus.

const PanelScene = preload("res://src/features/workbench/workbench_panel.tscn")
const GLOVES: String = "gloves-1"

var _settings_before: UiSettings


func before_each() -> void:
	super.before_each()
	_settings_before = InterfaceService.get_settings()
	InterfaceService.apply_settings(_settings_before.with_reduce_motion(false))
	GameState.reforge_rng.seed = 21


func after_each() -> void:
	InterfaceService.apply_settings(_settings_before)
	super.after_each()


## Die Werte des Krypta-Helms.
static func crypt_hat() -> ItemAffixes:
	return SaveFixture.rolled_piece(
		&"life", 6, 0.0, [SaveFixture.rolled(&"life_regen", 6, 0.0)], 1, "crypt"
	)


## `corrupted`: Der Helm ist schon verderbt (Etappe 6).
func start_workbench(
	materials: Dictionary[String, int] = {},
	quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL,
	corrupted: bool = false
) -> void:
	var hat := crypt_hat().with_corruption() if corrupted else crypt_hat()
	var save := SaveFixture.with_affixes(standard_save(), HAT, hat)
	var gloves := SaveFixture.rolled_piece(
		&"attack_damage", 6, 0.0, [SaveFixture.rolled(&"life", 6, 0.0)], 0, "crypt"
	)
	save = SaveFixture.with_gear_piece(save, GLOVES, "gear_hands", gloves, false, game_content)
	save = save.with_holdings(SaveFixture.holdings_with(materials, game_content, save.holdings))
	if quality != ItemQuality.Tier.NORMAL:
		var qualities: Dictionary[String, int] = {HAT: quality}
		save = save.with_quality_data(qualities, {} as Dictionary[String, String])
	start_game_with(save)


func build_panel() -> WorkbenchPanel:
	return add_child_autofree(PanelScene.instantiate()) as WorkbenchPanel


## Die Werkbank mit dem Krypta-Helm und diesem Schritt.
func panel_with_hat(action_id: StringName = &"reroll") -> WorkbenchPanel:
	var panel := build_panel()
	panel.select_piece(HAT)
	panel.select_action(action_id)
	return panel


func hat_affixes() -> ItemAffixes:
	return GameState.save_data.meta_progression.gear.get_affixes(HAT)


func reroll_step(panel: WorkbenchPanel) -> WorkbenchRerollStep:
	return panel.get_step(&"reroll") as WorkbenchRerollStep
