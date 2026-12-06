class_name DamageReportTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Tests des Auswertungsfensters (PRD Damage-Meter A6, Etappe 6): das Fenster
## in einem eigenen SubViewport (1920 x 1080), ein Zählwerk ohne Anlaufzeit (DPS = Schaden ÷
## Laufzeit) und Treffer, Karten, Heilung zum Füllen. „Animationen reduzieren“ ist an, damit das
## Fenster sofort offen steht.

const WindowScene = preload("res://src/features/damage_meter/damage_report_window.tscn")
const VIEW_SIZE: Vector2i = Vector2i(1920, 1080)
## Laufzeit der Beispiele: 10 s, damit DPS = Schaden ÷ 10.
const RUN_MS: float = 10000.0


func before_each() -> void:
	super.before_each()
	InterfaceService.setup(InterfaceService.interface_config)
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


## Ein geschlossenes Fenster in einem eigenen SubViewport.
func build_window() -> DamageReportWindow:
	var viewport := SubViewport.new()
	viewport.size = VIEW_SIZE
	add_child_autofree(viewport)
	var window := WindowScene.instantiate() as DamageReportWindow
	viewport.add_child(window)
	return window


## Ein Fenster, das dieses Zählwerk bei `RUN_MS` zeigt.
func open_window(tally: DamageMeterTally, run_ms: float = RUN_MS) -> DamageReportWindow:
	var window := build_window()
	window.open_report(tally, run_ms)
	return window


## Ein Zählwerk ohne Anlaufzeit.
func new_tally() -> DamageMeterTally:
	return DamageMeterTally.create(0.0, 5000.0, 240)


## Ein Treffer dieser Zeile und dieses Teils.
func hit(
	tally: DamageMeterTally,
	owner_id: StringName,
	amount: float,
	part_id: StringName = DamageMeterSource.PART_DIRECT,
	is_crit: bool = false,
	overkill: float = 0.0,
	was_kill: bool = false
) -> void:
	var source := DamageMeterSource.create(owner_id, part_id)
	tally.record_hit(source, amount, overkill, is_crit, false, was_kill, 1000.0)


## Ein Takt (Brand) dieser Zeile.
func tick(tally: DamageMeterTally, owner_id: StringName, amount: float) -> void:
	var source := DamageMeterSource.create(owner_id, DamageMeterSource.PART_BURN)
	tally.record_hit(source, amount, 0.0, false, true, false, 1000.0)


## Eine Karte, die `unlockable` freischaltet.
func unlock_option(
	option_id: String, label: String, unlockable: UnlockAbilityEffect.Unlockable
) -> AbilityUpgradeOption:
	var effect := UnlockAbilityEffect.new()
	effect.ability = unlockable
	var option := AbilityUpgradeOption.new()
	option.id = option_id
	option.label = label
	option.effect = effect
	return option


## Eine Karte ohne eigene Fähigkeit in dieser Seltenheit.
func card_option(label: String, rarity: UpgradeRarity.Rarity) -> AbilityUpgradeOption:
	var option := AbilityUpgradeOption.new()
	option.id = label.to_snake_case()
	option.label = label
	option.rarity = rarity
	option.effect = DamageBonusEffect.new()
	return option


## Die Zeile (ohne Teile) dieser Quelle, wie sie gezeigt wird; null, wenn sie fehlt.
func line_of(window: DamageReportWindow, owner_id: StringName) -> DamageReportLine:
	for line in window.get_table().get_lines():
		if line.owner_id == owner_id and not line.is_part():
			return line
	return null


## Die Namen der gezeigten Zeilen von oben nach unten (Teile eingerückt mit "  ").
func shown_names(window: DamageReportWindow) -> Array[String]:
	var names: Array[String] = []
	for line in window.get_table().get_lines():
		names.append(
			("  " if line.is_part() else "") + line.get_cell(DamageReportUiConfig.COLUMN_NAME)
		)
	return names


## Wartet, bis der SubViewport das Fenster gelegt hat (Container ordnen verzögert).
func wait_for_layout() -> void:
	await wait_process_frames(3)
