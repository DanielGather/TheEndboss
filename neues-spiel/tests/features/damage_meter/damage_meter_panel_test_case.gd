class_name DamageMeterPanelTestCase
extends GutTest
## Gemeinsame Hilfen der Tests des Live-Meters (PRD Damage-Meter A5, Etappe 5): ein Meter in einem
## eigenen SubViewport (1920 x 1080, wie die Basisgröße), ein Zählwerk ohne Anlaufzeit
## (DPS = Schaden ÷ Laufzeit) und eine Laufzeit, die der Test selbst setzt. Der `InterfaceService`
## beginnt und endet ohne Repository mit dem Standard (sichtbar, oben rechts) und mit „Animationen
## reduzieren“, damit Balken sofort ihre Länge haben.

const PanelScene = preload("res://src/features/damage_meter/damage_meter_panel.tscn")
const VIEW_SIZE: Vector2i = Vector2i(1920, 1080)

## Die Laufzeit, die das Meter beim Aktualisieren liest (ms).
var run_ms: float = 10000.0
## Der SubViewport des zuletzt gebauten Meters.
var viewport: SubViewport = null


func before_each() -> void:
	run_ms = 10000.0
	InterfaceService.setup(InterfaceService.interface_config)
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


## Ein Meter mit dieser Config (leer = die echte) in einem eigenen SubViewport, noch nicht gebunden.
func build_panel(config: DamageMeterConfig = null) -> DamageMeterPanel:
	viewport = SubViewport.new()
	viewport.size = VIEW_SIZE
	add_child_autofree(viewport)
	var panel := PanelScene.instantiate() as DamageMeterPanel
	if config != null:
		panel.config = config
	viewport.add_child(panel)
	return panel


## Ein Meter, gebunden an dieses Zählwerk und an `run_ms`.
func build_bound_panel(
	tally: DamageMeterTally, config: DamageMeterConfig = null
) -> DamageMeterPanel:
	var panel := build_panel(config)
	panel.bind(tally, func() -> float: return run_ms)
	return panel


## Ein Zählwerk ohne Anlaufzeit.
func new_tally() -> DamageMeterTally:
	return DamageMeterTally.create(0.0, 5000.0, 240)


## Ein Direkttreffer dieser Zeile.
func hit(tally: DamageMeterTally, owner_id: StringName, amount: float) -> void:
	var source := DamageMeterSource.create(owner_id, DamageMeterSource.PART_DIRECT)
	tally.record_hit(source, amount, 0.0, false, false, false, 0.0)


## Die Namen der gezeigten Zeilen von oben nach unten.
func shown_names(panel: DamageMeterPanel) -> Array[String]:
	var names: Array[String] = []
	for row_view in panel.get_visible_row_views():
		names.append(row_view.get_source_name_text())
	return names


## Die echte Config, als Kopie zum Ändern.
func config_copy() -> DamageMeterConfig:
	return (
		load("res://src/config/damage_meter/damage_meter_config.tres").duplicate()
		as DamageMeterConfig
	)


## Wartet, bis der SubViewport das Meter gelegt hat (Container ordnen verzögert).
func wait_for_layout() -> void:
	await wait_process_frames(2)
