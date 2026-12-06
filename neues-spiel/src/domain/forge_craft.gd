class_name ForgeCraft
extends RefCounted
## Die Schmiede als Station (PRD Inventar 5.3) mit den Fächern Barren (Eingabe) und Fertig
## (Ausgabe). Seit dem Item-Umbau (PRD Item-Affixe 5, 06.12.2026) wird hier nichts mehr
## hergestellt: Ausrüstung fällt im Dungeon. Es bleiben die beiden Schritte, die die Fächer füllen
## und leeren; die Werkbank zum Umschmieden kommt mit Teil 2. Reine Schritte im Muster `plan_*`
## (Regel 5); Zustand und Speichern gehören `GameState`.


## Legt alle Barren aus Lager und Taschen in die Eingabe. Fehlschlag: FORGE_UNKNOWN_STATION,
## FORGE_NO_INGOTS (nirgends Barren) oder FORGE_INPUT_FULL. Erfolg ist ein `BulkTransferPlan`.
static func plan_fill_ingots(
	holdings: ItemHoldings, station_id: String, game_content: GameContent
) -> Outcome:
	var bays := _find_bays(holdings, station_id, game_content)
	if bays == null:
		return _unknown_station_failure(station_id)
	return StationBulk.plan_fill_input(
		holdings,
		bays,
		game_content,
		Outcome.failure(ErrorCodes.FORGE_NO_INGOTS, "Es gibt keine Barren zum Einfüllen."),
		Outcome.failure(ErrorCodes.FORGE_INPUT_FULL, "Das Barren-Fach der Schmiede ist voll.")
	)


## Leert die Ausgabe ins Lager (Stücke behalten ihre Instanz-ID und damit ihre Qualität). Was keinen
## Platz findet, bleibt in der Ausgabe. Fehlschlag: FORGE_UNKNOWN_STATION, FORGE_OUTPUT_EMPTY oder
## GRID_NO_SPACE (nicht ein Stück fand Platz). Erfolg ist ein `BulkTransferPlan`.
static func plan_empty_output(
	holdings: ItemHoldings, station_id: String, game_content: GameContent
) -> Outcome:
	var bays := _find_bays(holdings, station_id, game_content)
	if bays == null:
		return _unknown_station_failure(station_id)
	return StationBulk.plan_empty_output(
		holdings,
		bays,
		game_content,
		Outcome.failure(ErrorCodes.FORGE_OUTPUT_EMPTY, "Das Fertig-Fach ist leer."),
		Outcome.failure(ErrorCodes.GRID_NO_SPACE, "Im Lager ist kein Platz für das Fertige.")
	)


static func _find_bays(
	holdings: ItemHoldings, station_id: String, game_content: GameContent
) -> StationBays:
	return StationBays.find(
		holdings, station_id, StationItemDef.StationType.FORGE, game_content, false
	)


static func _unknown_station_failure(station_id: String) -> Outcome:
	return Outcome.failure(
		ErrorCodes.FORGE_UNKNOWN_STATION, 'Die Schmiede "%s" liegt nicht im Lager.' % station_id
	)
