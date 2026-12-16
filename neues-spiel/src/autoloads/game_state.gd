# gdlint: disable=max-public-methods,max-file-lines
# GameState bündelt alle Aktionen des Spielers an einer Stelle; mehr als 20 sind hier gewollt.
extends Node
## GameState (Autoload): der Spielzustand und die Aktionen des Spielers (`gameStore.ts` in
## TheIdle). Er hält die `SaveData`, führt die Domain-Regeln aus (`plan_*` entscheidet, `apply_*`
## wendet an, Regel 5), ersetzt danach seinen Stand durch einen neuen, meldet die Änderung per
## typisiertem Signal (Regel 10: "Call down, signal up", die UI hört auf die Signale, statt Werte
## zu cachen) und fordert beim `SaveService` das Speichern an.
##
## Der Spielstand ändert sich nur durch Spieleraktionen und durch das Ergebnis eines Dungeon-Laufs
## oder Boss-Kampfs. Es gibt keine `_process`-Schleife, keinen Tick und keinen Autosave-Timer; die
## Echtzeit-Läufe (Phase 7 und 8) deckeln ihr `delta` selbst und melden am Ende ein Ergebnis.
##
## Zustände (`LoadState`): `NOT_LOADED` (vor dem Laden), `LOADED` (das Spiel läuft) und
## `LOAD_FAILED` (der Spielstand ließ sich nicht laden; das Spiel wartet auf die Entscheidung des
## Spielers: `start_new_character_after_load_failure()` oder Beenden, Beschluss 29). Solange kein
## Spiel geladen ist, weist jede Aktion mit GAME_STATE_NOT_LOADED ab und es wird nichts
## gespeichert.
##
## Eine Aktion gibt ein `Outcome` zurück: Erfolg oder Fehlschlag mit stabilem Code der Domain
## (`SMITHING_MISSING_MATERIALS`, `GRID_OVERLAP`, ...); ein Fehlschlag ändert nichts, speichert
## nichts und meldet kein Signal. Ein gescheitertes Speichern hält das Spiel nicht an: Der Code
## wird mit `push_error` geloggt (nie Spielstandinhalte), die Aktion selbst ist gelungen.
##
## Der Autoload lädt den Spielstand nicht von selbst, sondern mit `start()` aus der Hauptszene
## (Phase 5b): sonst berührte jeder Testlauf den echten Spielstand. Auch das Repository bringt die
## Hauptszene mit (`SaveService.setup`). Wie der `SaveService` hat er keinen `class_name` (er würde
## den Autoload-Namen verdecken).

## Der Ladezustand hat gewechselt (z. B. nach dem Laden oder nach "Neu anfangen").
signal load_state_changed(new_state: LoadState)
## Die Endwerte können sich geändert haben (aktives Raster, Passivbaum, Runen). Die UI liest
## `get_final_stats()` neu, statt Werte zu cachen (Regel 9).
signal stats_changed
## Die Menge eines Materials (Rohstoffe, Barren) hat sich geändert, in welchem Container auch
## immer sie liegt.
signal inventory_changed
## Das aktive Raster, das Lager oder der Inhalt einer Tasche hat sich geändert.
signal grid_changed
## Beim Ablegen der Beute eines Dungeon-Laufs war kein Platz mehr (Item-ID -> verfallene Menge).
## Die UI zeigt dazu "Lager voll" (PRD Inventar 4.5).
signal dungeon_loot_lost(lost_quantities: Dictionary[String, int])
## Der Bestand an Verbrauchsgütern hat sich geändert (Beute, Verbrauch, Dev-Werkzeug).
signal consumables_changed
## Die Relikte haben sich geändert (Würfe im Lager, Sockel, wartende Funde; PRD_Sockel_Praegen).
signal relics_changed
## Das Gold hat sich geändert (Verkauf, Kauf).
signal gold_changed
## Die All-Time-Zähler haben sich geändert.
signal account_stats_changed
## Die Versuche und Siege gegen Bosse haben sich geändert (der Profil-Bildschirm hört darauf).
signal boss_records_changed
## Der Dungeon-Fortschritt (geschaffte Stufen, zuletzt gewählte Stufe) hat sich geändert.
signal dungeon_progress_changed
## Der Fortschritt der Talentbäume (Kills oder gewählte Optionen) hat sich geändert.
signal mastery_changed
## Level oder Passivbaum haben sich geändert (Gesamt-Kills oder vergebene Knoten).
signal meta_progression_changed
## Runenwörter wurden entdeckt: zum ersten Mal in einem Stab gebildet oder von einer Runentafel
## verraten (PRD Zauber, Auslöser, Runenwörter 6.2). `word_ids` nennt nur die neuen.
signal rune_words_discovered(word_ids: Array[StringName])
## Neue Ereignisse (neueste zuerst in `events`); die Liste enthält nur die neuen.
signal events_added(added_events: Array[GameEvent])
## `events` wurde geleert (Fortschritt zurückgesetzt).
signal events_cleared
## Die Auswahl von „Auswählen“ in der Werkbank wurde gezeigt, gewählt oder verworfen.
signal affix_choice_changed

enum LoadState {
	NOT_LOADED,
	LOADED,
	LOAD_FAILED,
}

const SaveServiceScript = preload("res://src/autoloads/save_service.gd")

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
## So viele Ereignisse hält `events` höchstens (MAX_KEPT_EVENTS in TheIdle).
const MAX_KEPT_EVENTS: int = 20
## So viele Barren rechnet die Vorschau des Schmelzofens höchstens durch (mehr passt nie hinein).
const PREVIEW_INGOT_LIMIT: int = 1000

## Alle Configs des Spiels (`game_content.tres`); Tests und `setup` setzen einen eigenen.
var game_content: GameContent = null
var load_state: LoadState = LoadState.NOT_LOADED
## Der Grund, warum der Spielstand nicht geladen wurde (Code und Meldung); null außer im Zustand
## `LOAD_FAILED`. Die UI zeigt ihn im Dialog "Neu anfangen / Beenden".
var load_failure: Outcome = null
## Der Spielstand. Wird nie verändert, jede Aktion ersetzt ihn durch einen neuen. null, solange kein
## Spiel geladen ist.
var save_data: SaveData = null
## Die letzten Ereignisse, neueste zuerst, höchstens `MAX_KEPT_EVENTS`.
var events: Array[GameEvent] = []
## Der Zufallsgenerator des Herstellens (Typ eines Rahmens) und der Dev-Ausrüstung (zufällig
## gesetzt; Tests setzen einen festen Seed).
var quality_rng := RandomNumberGenerator.new()
## Zufall der Würfe gefundener Relikte (PRD_Sockel_Praegen 4.2); Tests setzen einen festen Seed.
var relic_rng := RandomNumberGenerator.new()
## Zufall des Verderbens einer Rune (PRD Barriere/Schwarzglut/Verderben 6.2); Tests setzen einen
## festen Seed.
var corruption_rng := RandomNumberGenerator.new()
## Zufall der Runentafel, welches unbekannte Wort sie verrät; Tests setzen einen festen Seed.
var tablet_rng := RandomNumberGenerator.new()
## Zufall der Werkbank in der Schmiede (Neu würfeln, Qualität, PRD Item-Umschmieden); Tests setzen
## einen festen Seed.
var reforge_rng := RandomNumberGenerator.new()
## Dev-Werkzeug „Werkbank kostenlos“ (PRD Item-Umschmieden 8): Die Schritte der Werkbank planen mit
## aufgefülltem Besitz (`DebugReforge`) und buchen nichts ab. Nur der Debug-Item-Geber setzt das,
## und den gibt es nur im Debug-Build; nicht gespeichert.
var debug_free_reforge: bool = false
## Dev-Werkzeug: Ausgang, den jedes Verderben von Ausrüstung nimmt (`ItemCorruption.Result`), oder
## -1 für gewürfelt. Nur der Debug-Item-Geber setzt das; nicht gespeichert.
var debug_forced_item_corruption: int = -1

var _save_service: SaveServiceScript = null
## Der Passivbaum als Graph, einmal aus dem Inhalt gebaut (`setup`).
var _passive_tree: PassiveTree = null
## Die gezeigte Auswahl von „Auswählen“, die auf eine Wahl wartet (nur im Speicher, PRD
## Boss-Ressourcen und Unikate 4.1: endet das Spiel, bleibt der alte Affix), oder null.
var _pending_affix_choice: AffixChoiceOffer = null


func _ready() -> void:
	setup(load(GAME_CONTENT_PATH) as GameContent, SaveService)
	# Im Debug-Build laut melden, wenn der Inhalt nicht stimmt (Referenz: main.tsx im Dev-Modus).
	if OS.is_debug_build():
		report_content_problems(game_content)


## Setzt Inhalt und `SaveService` (Autoload in der Produktion, Tests geben eigene) und vergisst
## einen früheren Zustand.
func setup(content: GameContent, save_service: SaveServiceScript) -> void:
	if _save_service != null and _save_service.save_failed.is_connected(_on_save_failed):
		_save_service.save_failed.disconnect(_on_save_failed)
	game_content = content
	_passive_tree = PassiveTree.build(content.passive_tree)
	_save_service = save_service
	_save_service.save_failed.connect(_on_save_failed)
	save_data = null
	load_failure = null
	events = []
	load_state = LoadState.NOT_LOADED


## Startet das Spiel: Der Spielstand wird geladen (Aufruf der Hauptszene, Beschluss 33). Das
## Repository verdrahtet die Hauptszene vorher, als einzige Stelle: Hier wird nichts angelegt, damit
## ein Test, der eine Fälschung gesetzt hat, nie auf dem echten Spielstand landet.
func start() -> void:
	load_game()


## Lädt den Spielstand. Gelingt es, läuft das Spiel (`LOADED`, alle Signale werden gemeldet, damit
## sich eine Ansicht füllen kann; eine fehlende Datei ist ein neuer Charakter). Scheitert es,
## wartet das Spiel im Zustand `LOAD_FAILED` auf die Entscheidung des Spielers und nichts wird
## gespeichert.
func load_game() -> void:
	var outcome := _save_service.load_game(game_content)
	if outcome.is_ok:
		_adopt((outcome as LoadedSave).save_data)
		_release_unfit_relics()
		grant_owed_skill_runes()
		grant_owed_rune_tablets()
		return

	save_data = null
	load_failure = outcome
	push_error(
		"%s: Der Spielstand konnte nicht geladen werden. %s" % [outcome.code, outcome.message]
	)
	_set_load_state(LoadState.LOAD_FAILED)


## "Neu anfangen" nach einem Ladefehler: Die beschädigte Datei wird als
## `savegame.corrupt-<Zeit>.json` gesichert (nie gelöscht) und ein neuer Charakter beginnt.
## Scheitert das Sichern, bleibt das Spiel im Zustand `LOAD_FAILED`. "Beenden" braucht keine
## Aktion: Der Aufrufer beendet das Spiel, ohne dass etwas gespeichert wird.
func start_new_character_after_load_failure() -> Outcome:
	if load_state != LoadState.LOAD_FAILED:
		return Outcome.failure(
			ErrorCodes.SAVE_NO_LOAD_FAILURE,
			"Es gibt keinen Ladefehler, der Spielstand wird nicht angefasst."
		)
	var outcome := _save_service.start_new_character(
		game_content, int(Time.get_unix_time_from_system())
	)
	if not outcome.is_ok:
		push_error("%s: Neu anfangen gescheitert. %s" % [outcome.code, outcome.message])
		return outcome
	_adopt((outcome as LoadedSave).save_data)
	return Outcome.success()


## Wo der Spielstand liegt (Pfad des Betriebssystems): Der Ladefehler-Dialog nennt ihn.
func get_save_location() -> String:
	return _save_service.get_save_location()


## Läuft ein Spiel (der Spielstand ist geladen)?
func has_game() -> bool:
	return load_state == LoadState.LOADED


## Die Endwerte des Charakters (Regel 9): die Ausrüstung im aktiven Raster.
## Jede Fähigkeit liest ihre Zahlen hier (Schaden aus `attack_damage`, Krit aus `crit_chance` und
## `crit_damage`, Heilung aus `lifesteal` und `hp_regen`, Tempo aus `move_speed`, Abklingzeit aus
## `cooldown_reduction`). Ohne Spiel sind es die Basiswerte.
func get_final_stats() -> FinalStats:
	if save_data == null:
		return CharacterStats.compute_final_stats([], game_content)
	return _compute_final_stats(_compute_meta_bonus(), _compute_percent_bonus())


## Die Endwerte für die gemessene Stärke (PRD Berufungen und Passivbaum 5.7): wie
## `get_final_stats`, aber ohne die Berufung. Stärke-Anzeigen und Einschätzungen lesen diese, bis
## das Budget die Berufung einrechnet.
func get_measured_final_stats() -> FinalStats:
	if save_data == null:
		return CharacterStats.compute_final_stats([], game_content)
	return _compute_final_stats(_compute_meta_bonus(false), _compute_percent_bonus(false))


## Die Endwerte mit diesen Boni des Passivbaums (flach und in Prozent).
func _compute_final_stats(passive_bonus: StatBlock, percent_bonus: StatBlock) -> FinalStats:
	return CharacterStats.compute_final_stats(
		save_data.active_grid,
		game_content,
		save_data.item_qualities,
		passive_bonus,
		percent_bonus,
		save_data.meta_progression.frame_types,
		save_data.holdings.growth.active_rows,
		null,
		save_data.meta_progression.gear
	)


## Der Rahmenbonus dieser Instanz je Wert (0,15 = +15 %), wie er in die Endwerte eingeht; `null`,
## wenn sie keinen hat (auch im Lager oder ohne Spiel).
func get_frame_bonus_of(instance_id: String) -> StatBlock:
	if save_data == null:
		return null
	var frame_bonus := CharacterStats.compute_frame_bonus(
		save_data.active_grid,
		game_content,
		save_data.meta_progression.frame_types,
		save_data.holdings.growth.active_rows
	)
	return frame_bonus.get_stat_bonus(instance_id)


## Die Kunstwerk-Effekte, die im aktiven Raster gelten (PRD Crafting-Qualität 5.1). Dungeon und
## Boss-Arena holen das Set zu Laufbeginn; es ändert sich während eines Laufs nicht. Ein Kunstwerk
## im Lager zählt nicht.
func get_active_artwork_effects() -> ArtworkEffectSet:
	if save_data == null:
		return ArtworkEffectSet.new()
	return ArtworkEffectSet.from_grid(
		save_data.active_grid,
		save_data.item_artwork_effects,
		game_content.artwork_effect_pool,
		game_content.forge_artwork_effect_pool
	)


# Aktionen


## Schmilzt ein Rezept sofort (ohne Produktionszeit): Material weg, Barren ins Inventar.
func craft_smelting_recipe(recipe_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var state := _crafting_state()
	var plan := SmeltingCraft.plan_smelting_craft(state, recipe_id, game_content)
	if not plan.is_ok:
		return plan
	_commit_crafting(SmeltingCraft.apply_smelting_craft(state, plan as SmeltingCraftPlan))
	return Outcome.success()


## Legt alles Erz aus Lager und Taschen in die Eingabe des Schmelzofens (PRD Inventar 5.2). Erfolg
## ist ein `BulkTransferPlan`.
func fill_smelter_with_ore(station_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := SmelterCraft.plan_fill_ore(save_data.holdings, station_id, game_content)
	return _commit_bulk_transfer(plan)


## Schmilzt bis zu `max_ingots` Barren im Ofen (Erz und Kohle aus den Fächern, Barren in die
## Ausgabe). Erfolg ist ein `SmeltResult`.
func smelt_in_smelter(station_id: String, max_ingots: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var smelting := SmelterCraft.smelt(_crafting_state(), station_id, max_ingots, game_content)
	if not smelting.is_ok:
		return smelting
	var smelt_result := smelting as SmeltResult
	_commit_crafting(CraftResult.create(smelt_result.state, smelt_result.events))
	return smelting


## Wie viele Barren der Ofen mit seinem Inhalt jetzt schmelzen könnte (Erfolg ist ein
## `SmeltResult` oder der Fehlschlag von `smelt_in_smelter`). Ändert nichts, meldet kein Signal und
## speichert nicht; das Fenster zeigt es in der Infozeile.
func preview_smelter(station_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	return SmelterCraft.smelt(_crafting_state(), station_id, PREVIEW_INGOT_LIMIT, game_content)


## Leert die Ausgabe des Ofens in Taschen und Lager. Erfolg ist ein `BulkTransferPlan`.
func empty_smelter_output(station_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := SmelterCraft.plan_empty_output(save_data.holdings, station_id, game_content)
	return _commit_bulk_transfer(plan)


## Legt alle Barren aus Lager und Taschen in die Eingabe der Schmiede (PRD Inventar 5.3). Erfolg
## ist ein `BulkTransferPlan`.
func fill_forge_with_ingots(station_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := ForgeCraft.plan_fill_ingots(save_data.holdings, station_id, game_content)
	return _commit_bulk_transfer(plan)


## Räumt das Fertige der Schmiede ins Lager. Erfolg ist ein `BulkTransferPlan`.
func empty_forge_output(station_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := ForgeCraft.plan_empty_output(save_data.holdings, station_id, game_content)
	return _commit_bulk_transfer(plan)


## Legt alle Barren aus Lager und Taschen in die Eingabe der Juwelier-Station (PRD Inventar 5.5).
## Erfolg ist ein `BulkTransferPlan`.
func fill_jeweler_with_ingots(station_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := JewelerCraft.plan_fill_ingots(save_data.holdings, station_id, game_content)
	return _commit_bulk_transfer(plan)


## Stellt das Rezept in der Juwelier-Station her (Barren aus der Eingabe, das Stück in die
## Ausgabe). Erfolg ist ein `JewelerResult`.
func craft_in_jeweler(station_id: String, recipe_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var crafting := JewelerCraft.craft(
		_crafting_state(), station_id, recipe_id, quality_rng, game_content
	)
	if not crafting.is_ok:
		return crafting
	var jeweler_result := crafting as JewelerResult
	_commit_crafting(CraftResult.create(jeweler_result.state, jeweler_result.events))
	return crafting


## Fragt, ob die Juwelier-Station dieses Rezept jetzt herstellen könnte (Erfolg oder der Fehlschlag,
## den `craft_in_jeweler` gäbe). Ändert nichts, würfelt mit eigenem Zufall und speichert nicht; das
## Fenster zeigt den Grund neben dem Knopf.
func check_jeweler(station_id: String, recipe_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var crafting := JewelerCraft.craft(
		_crafting_state(), station_id, recipe_id, RandomNumberGenerator.new(), game_content
	)
	if not crafting.is_ok:
		return crafting
	return Outcome.success()


## Räumt das Fertige der Juwelier-Station ins Lager. Erfolg ist ein `BulkTransferPlan`.
func empty_jeweler_output(station_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := JewelerCraft.plan_empty_output(save_data.holdings, station_id, game_content)
	return _commit_bulk_transfer(plan)


## Stellt ein Juwelier-Rezept sofort her: Barren weg, der Rahmen ins Lager.
func craft_jewelcrafting_recipe(recipe_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var state := _crafting_state()
	var plan := JewelcraftingCraft.plan_jewelcrafting_craft(state, recipe_id, game_content)
	if not plan.is_ok:
		return plan
	_commit_crafting(
		JewelcraftingCraft.apply_jewelcrafting_craft(
			state, plan as JewelcraftingCraftPlan, game_content, quality_rng
		)
	)
	return Outcome.success()


## Fragt, ob dieses Juwelier-Rezept jetzt herstellbar wäre: Erfolg, oder der Fehlschlag mit Code
## und Meldung, die `craft_jewelcrafting_recipe` zurückgäbe. Ändert nichts, meldet kein Signal und
## speichert nicht; das Juwelier-Fenster zeigt den Grund neben dem Knopf.
func check_jewelcrafting_recipe(recipe_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := JewelcraftingCraft.plan_jewelcrafting_craft(
		_crafting_state(), recipe_id, game_content
	)
	if not plan.is_ok:
		return plan
	return Outcome.success()


## Dev: legt ein Ausrüstungs-Item (z. B. einen Rahmen) ohne Herstellen ins Lager (Instanz-ID
## `debug-<n>`). Nur der Debug-Item-Geber ruft das, und der gibt es nur im Debug-Build. Ein volles
## Lager ändert nichts (GRID_NO_SPACE). Mit einer Qualität über Normal steht sie samt Effekt
## (`artwork_effect_id`, nur bei Kunstwerk) an der Instanz; eine unbekannte Effekt-ID ändert nichts
## (SAVE_INVALID_ARTWORK_EFFECT). Ein Rahmen bekommt mit `frame_type_id` diesen Typ statt des festen
## Wurfs (z. B. „Schutz“ für die Barriere, PRD Barriere/Schwarzglut/Verderben 7). Rüstung und
## Schmuck kommen mit gewürfelten Werten aus ihrer Herkunft (`GearOrigin`: der Boss oder der erste
## Dungeon, der das Teil gibt, Stufe 1), gewürfelt mit `quality_rng`; mit `fixed_affixes`
## stattdessen genau diese Werte (`add_debug_gear_piece`).
func add_debug_equipment_to_storage(
	item_id: String,
	quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL,
	artwork_effect_id: String = "",
	frame_type_id: String = "",
	fixed_affixes: ItemAffixes = null
) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	if not artwork_effect_id.is_empty():
		if game_content.find_artwork_effect(artwork_effect_id) == null:
			return Outcome.failure(
				ErrorCodes.SAVE_INVALID_ARTWORK_EFFECT, "Unbekannter Effekt: %s" % artwork_effect_id
			)

	var used_instance_ids: Dictionary[String, bool] = {}
	for grid_entry in save_data.get_all_grid_entries():
		used_instance_ids[grid_entry.instance_id] = true
	var debug_number := 0
	while used_instance_ids.has("debug-%d" % debug_number):
		debug_number += 1
	var instance_id := "debug-%d" % debug_number

	var addition := save_data.holdings.add_equipment_to_storage(
		item_id, instance_id, ErrorCodes.GRID_NO_SPACE, "Das Lager ist voll", game_content
	)
	if not addition.is_ok:
		return addition
	var updated := (
		save_data
		. with_holdings((addition as HoldingsAddition).holdings)
		. with_quality_data(
			_with_debug_quality(save_data.item_qualities, instance_id, quality),
			_with_debug_effect(save_data.item_artwork_effects, instance_id, artwork_effect_id)
		)
	)
	if not frame_type_id.is_empty():
		var frame_types := updated.meta_progression.frame_types.duplicate()
		frame_types[instance_id] = frame_type_id
		updated = updated.with_meta_progression(
			updated.meta_progression.with_frame_types(frame_types)
		)
	# Rüstung und Schmuck gibt es nie ohne gewürfelte Werte (PRD Item-Affixe 4.1).
	var rolled := fixed_affixes
	if rolled == null:
		rolled = GearOrigin.roll_affixes(item_id, game_content, quality_rng)
	if rolled != null:
		updated = updated.with_meta_progression(
			updated.meta_progression.with_gear(
				updated.meta_progression.gear.with_piece(instance_id, rolled)
			)
		)
	_commit(updated)
	return Outcome.success()


## Dev (Item-Umbau Teil 1, Etappe 11): legt ein Rüstungs- oder Schmuckstück mit genau diesen Werten
## und dieser Qualität ins Lager (ohne Kunstwerk-Effekt; ein Kunstwerk ohne Effekt ist gültig). Was
## nicht zum Pool der Item-Art passt, ändert nichts (`DebugGearPiece.plan`,
## GEAR_DEBUG_INVALID_PIECE); ein volles Lager ebenso (GRID_NO_SPACE).
func add_debug_gear_piece(
	item_id: String,
	quality: ItemQuality.Tier,
	base: RolledAffix,
	affixes: Array[RolledAffix],
	socket_count: int
) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var plan := DebugGearPiece.plan(item_id, base, affixes, socket_count, game_content)
	if not plan.is_ok:
		return plan
	return add_debug_equipment_to_storage(
		item_id, quality, "", "", (plan as DebugGearPiece).item_affixes
	)


## Dev (PRD Boss-Ressourcen und Unikate 7): legt ein Unikat ins Lager, gewürfelt wie sein Fund
## (`UniqueRoll`: Grundwert im Fenster seines Bosses, Sockel, Qualität wie Boss-Beute), mit
## `quality_rng`. Kein Unikat: GEAR_DEBUG_INVALID_PIECE; volles Lager: GRID_NO_SPACE.
func add_debug_unique(item_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var drop := UniqueRoll.roll_piece(item_id, game_content, quality_rng)
	if drop == null:
		return Outcome.failure(
			ErrorCodes.GEAR_DEBUG_INVALID_PIECE, '"%s" ist kein Unikat.' % item_id
		)
	return add_debug_equipment_to_storage(item_id, drop.quality, "", "", drop.affixes)


## Ob dieses Rezept freigeschaltet ist (Erfolg), sonst `RECIPE_LOCKED` mit dem Text für den Spieler
## (`Eligibility.get_recipe_lock`: die Voraussetzung des Rezepts gegen Dungeon-Fortschritt und
## Boss-Rekorde). Die Rezept-Fenster zeigen ihn am gesperrten Rezept.
func get_recipe_lock(recipe: RecipeDef) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return Eligibility.get_recipe_lock(recipe, save_data.dungeon_progress, save_data.boss_records)


## Zerstört eine Item-Instanz im aktiven Raster oder Lager für immer (ohne Erstattung). Das
## Aufräumen des Spielers, `ItemDestruction` entscheidet.
func destroy_item(instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := ItemDestruction.plan_item_destruction(
		save_data.holdings, instance_id, game_content, save_data.meta_progression.staff_runes
	)
	if not plan.is_ok:
		return plan

	var remaining := ItemDestruction.apply_item_destruction(save_data.holdings, instance_id)
	var relics := save_data.meta_progression.relics
	relics = relics.without_relic(instance_id).with_sockets(instance_id, [] as Array[MintedRelic])
	_commit(
		save_data.with_holdings(remaining).without_quality_of(instance_id).with_meta_progression(
			(
				save_data
				. meta_progression
				. with_relics(relics)
				. without_item_data_of([instance_id])
				. with_economy(save_data.meta_progression.economy.without_bag(instance_id))
				. with_corrupted_runes(get_corrupted_runes().without_rune(instance_id))
			)
		)
	)
	return Outcome.success()


## Schmilzt Ausrüstung ein (PRD Einschmelzen): Barren und Essenz kommen zurück, Qualität,
## gewürfelte Werte und geprägte Relikte der Stücke verschwinden. `ItemSalvage` entscheidet;
## passt der Ertrag nicht in Taschen und Lager, ändert sich nichts. Erfolg: der `SalvagePlan`.
func salvage_items(instance_ids: Array[String]) -> Outcome:
	var plan := check_salvage(instance_ids)
	if not plan.is_ok:
		return plan

	var salvage_plan := plan as SalvagePlan
	var salvaged := ItemSalvage.apply_salvage(_crafting_state(), salvage_plan)
	var relics := save_data.meta_progression.relics
	for instance_id in salvage_plan.instance_ids:
		if not relics.get_sockets(instance_id).is_empty():
			relics = relics.with_sockets(instance_id, [] as Array[MintedRelic])
	var salvaged_state := salvaged.state
	var updated_save_data := save_data.with_holdings(salvaged_state.holdings).with_quality_data(
		salvaged_state.item_qualities, salvaged_state.item_artwork_effects
	)
	updated_save_data = updated_save_data.with_meta_progression(
		save_data.meta_progression.with_relics(relics).without_item_data_of(
			salvage_plan.instance_ids
		)
	)
	_replace_save_data(updated_save_data)
	_add_events(salvaged.events)
	_request_save()
	return plan


## Die Stücke, die das Massen-Einschmelzen mit dieser Wahl nähme
## (`ItemSalvage.find_bulk_candidates`); ohne Spiel keine.
func find_bulk_salvage_candidates(
	max_tier: ItemQuality.Tier, kinds: Array[ItemCategory.Kind]
) -> Array[String]:
	if not has_game():
		return [] as Array[String]
	return ItemSalvage.find_bulk_candidates(
		_crafting_state(), save_data.meta_progression.relics, max_tier, kinds, game_content
	)


## Was das Einschmelzen dieser Stücke brächte, ohne etwas zu ändern: der `SalvagePlan` oder der
## Grund, warum es nicht geht.
func check_salvage(instance_ids: Array[String]) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return ItemSalvage.plan_salvage(
		_crafting_state(),
		instance_ids,
		game_content,
		save_data.meta_progression.staff_runes,
		save_data.meta_progression.gear
	)


## Die Essenzen fürs Neu würfeln dieses Stücks, von klein nach groß, je mit dem Fenster nach der
## Herkunfts-Grenze und dem Vorrat (`ItemReforge.list_essence_options`). Leer ohne Spiel oder wenn
## das Stück sich nicht umschmieden lässt.
func get_reroll_options(instance_id: String) -> Array[ReforgeEssenceOption]:
	if not has_game():
		return [] as Array[ReforgeEssenceOption]
	return ItemReforge.list_essence_options(
		save_data.holdings, save_data.meta_progression.gear, instance_id, game_content
	)


## Was ein Wurf mit dieser Essenz kostet (Item-ID → Menge: die Essenz und die Barren der Herkunft);
## leer ohne Spiel oder wenn das Stück sich nicht umschmieden lässt.
func get_reroll_cost(instance_id: String, essence_item_id: String) -> Dictionary[String, int]:
	if not has_game():
		return {} as Dictionary[String, int]
	return ItemReforge.get_reroll_cost(
		save_data.meta_progression.gear, instance_id, essence_item_id, game_content
	)


## Ob sich dieses Stück mit dieser Essenz neu würfeln lässt, ohne zu würfeln
## (`ItemReforge.check_reroll`: REFORGE_NOT_REFORGEABLE, REFORGE_NO_ESSENCE, REFORGE_NO_MATERIAL).
func check_reroll(instance_id: String, essence_item_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return ItemReforge.check_reroll(
		_reforge_holdings(),
		save_data.meta_progression.gear,
		instance_id,
		essence_item_id,
		game_content
	)


## Würfelt beide Affixe des Stücks mit dieser Essenz neu (PRD Item-Umschmieden 4), bucht Essenz und
## Barren ab und speichert. Erfolg: der `ReforgePlan` (Affixe vorher und nachher); sonst wie
## `check_reroll`, und nichts ändert sich.
func reroll_affixes(instance_id: String, essence_item_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_reforge(
		ItemReforge.plan_reroll(
			_reforge_holdings(),
			save_data.meta_progression.gear,
			instance_id,
			essence_item_id,
			game_content,
			reforge_rng
		)
	)


## Was der nächste Sockel dieses Stücks kostet (Item-ID → Menge Geisteressenz, PRD 5.1: 1, 2, 4,
## 8); leer ohne Spiel oder wenn das Stück keinen weiteren Sockel bekommen kann.
func get_socket_cost(instance_id: String) -> Dictionary[String, int]:
	if not has_game():
		return {} as Dictionary[String, int]
	return ItemReforge.get_socket_cost(save_data.meta_progression.gear, instance_id, game_content)


## Ob dieses Stück einen weiteren Sockel bekommen kann (`ItemReforge.check_add_socket`:
## REFORGE_NOT_REFORGEABLE, REFORGE_NO_SOCKETS_ON_TYPE, REFORGE_MAX_SOCKETS, REFORGE_NO_MATERIAL).
func check_add_socket(instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return ItemReforge.check_add_socket(
		_reforge_holdings(), save_data.meta_progression.gear, instance_id, game_content
	)


## Gibt dem Stück einen weiteren Sockel (PRD Item-Umschmieden 5.1), bucht die Geisteressenz ab und
## speichert. Geprägte Relikte bleiben. Erfolg: der `ReforgePlan`; sonst wie `check_add_socket`.
func add_socket(instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_reforge(
		ItemReforge.plan_add_socket(
			_reforge_holdings(), save_data.meta_progression.gear, instance_id, game_content
		)
	)


## Was ein Qualitäts-Wurf kostet (Item-ID → Menge, PRD 5.2: 3 Knochenstaub); leer ohne Spiel.
func get_quality_cost() -> Dictionary[String, int]:
	if not has_game():
		return {} as Dictionary[String, int]
	return ItemReforge.get_quality_cost(game_content)


## Ob sich die Qualität dieses Stücks neu würfeln lässt (`ItemReforge.check_reroll_quality`:
## REFORGE_NOT_REFORGEABLE, REFORGE_NO_MATERIAL).
func check_reroll_quality(instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return ItemReforge.check_reroll_quality(
		_reforge_holdings(), save_data.meta_progression.gear, instance_id, game_content
	)


## Ob die Werkbank vor dem Qualitäts-Wurf dieses Stücks nachfragen soll: ab Meisterwerk, weil die
## neue Qualität schlechter sein kann (PRD 5.2). Ohne Spiel false.
func needs_quality_reroll_confirmation(instance_id: String) -> bool:
	if not has_game():
		return false
	var quality := ItemQuality.get_tier(save_data.item_qualities, instance_id)
	return ItemReforge.needs_quality_confirmation(quality, game_content)


## Würfelt die Qualität des Stücks neu (PRD Item-Umschmieden 5.2), bucht den Knochenstaub ab und
## speichert. Kunstwerk-Effekte kommen und gehen mit der Stufe. Erfolg: der `ReforgePlan`
## (`changes_quality`); sonst wie `check_reroll_quality`.
func reroll_quality(instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_reforge(
		ItemReforge.plan_reroll_quality(
			_reforge_holdings(),
			save_data.meta_progression.gear,
			save_data.item_qualities,
			save_data.item_artwork_effects,
			instance_id,
			game_content,
			reforge_rng
		)
	)


## Was ein Verderben kostet (Item-ID → Menge, PRD Item-Umschmieden 6.1: 1 Schwarzglut); leer ohne
## Spiel.
func get_item_corruption_cost() -> Dictionary[String, int]:
	if not has_game():
		return {} as Dictionary[String, int]
	return ItemCorruption.get_cost(game_content)


## Ob sich dieses Stück verderben lässt, ohne zu würfeln (`ItemCorruption.check_corrupt`:
## REFORGE_NOT_REFORGEABLE, ITEM_ALREADY_CORRUPTED, ITEM_CORRUPT_NO_CURRENCY).
func check_item_corruption(instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return ItemCorruption.check_corrupt(
		_reforge_holdings(), save_data.meta_progression.gear, instance_id, game_content
	)


## Verdirbt ein Rüstungs- oder Schmuckstück mit Schwarzglut (PRD Item-Umschmieden 6): genau einer
## von fünf Ausgängen, nicht rückgängig zu machen, das Stück bleibt. Würfelt mit `corruption_rng`
## wie das Verderben der Runen. Erfolg: der `ItemCorruptionPlan`; sonst wie
## `check_item_corruption`, und nichts ändert sich. Mit dem Dev-Werkzeug
## `debug_forced_item_corruption` nimmt es diesen Ausgang statt eines gewürfelten.
func corrupt_item(instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var holdings := _reforge_holdings()
	var gear := save_data.meta_progression.gear
	if debug_forced_item_corruption >= 0:
		return _commit_reforge(
			ItemCorruption.plan_forced(
				holdings,
				gear,
				instance_id,
				debug_forced_item_corruption as ItemCorruption.Result,
				game_content,
				corruption_rng
			)
		)
	return _commit_reforge(
		ItemCorruption.plan_corrupt(holdings, gear, instance_id, game_content, corruption_rng)
	)


## Ob sich die Würfe dieses Stücks mit einem Höllenfunken neu würfeln lassen
## (`BossReforge.check_afterglow`: REFORGE_NOT_REFORGEABLE, REFORGE_ITEM_CORRUPTED,
## REFORGE_NO_MATERIAL).
func check_afterglow(instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return BossReforge.check_afterglow(
		_reforge_holdings(), save_data.meta_progression.gear, instance_id, game_content
	)


## Nachglühen (PRD Boss-Ressourcen und Unikate 4.1): würfelt die Würfe aller Plätze in ihrem Tier
## neu, bucht den Höllenfunken ab und speichert. Erfolg: der `ReforgePlan`; sonst wie
## `check_afterglow`.
func afterglow(instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_reforge(
		BossReforge.plan_afterglow(
			_reforge_holdings(),
			save_data.meta_progression.gear,
			instance_id,
			game_content,
			reforge_rng
		)
	)


## Was Festhalten mit dieser Essenz kostet (Essenz, Barren der Herkunft, Frostsiegel); leer ohne
## Spiel oder wenn das Stück sich nicht umschmieden lässt.
func get_hold_cost(instance_id: String, essence_item_id: String) -> Dictionary[String, int]:
	if not has_game():
		return {} as Dictionary[String, int]
	return BossReforge.get_hold_cost(
		save_data.meta_progression.gear, instance_id, essence_item_id, game_content
	)


## Ob sich das Stück mit dieser Essenz neu würfeln lässt, während der Affix auf `held_index`
## bleibt (`BossReforge.check_hold`).
func check_hold(instance_id: String, essence_item_id: String, held_index: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return BossReforge.check_hold(
		_reforge_holdings(),
		save_data.meta_progression.gear,
		instance_id,
		essence_item_id,
		held_index,
		game_content
	)


## Festhalten (PRD Boss-Ressourcen und Unikate 4.1): würfelt neu, der Affix auf `held_index` bleibt;
## bucht Frostsiegel, Essenz und Barren ab und speichert. Erfolg: der `ReforgePlan`; sonst wie
## `check_hold`.
func hold_and_reroll(instance_id: String, essence_item_id: String, held_index: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_reforge(
		BossReforge.plan_hold(
			_reforge_holdings(),
			save_data.meta_progression.gear,
			instance_id,
			essence_item_id,
			held_index,
			game_content,
			reforge_rng
		)
	)


## Ob der Affix auf `source_index` von `source_id` auf den Platz `target_index` von `target_id`
## wandern darf (`BossReforge.check_transfer`).
func check_transfer(
	target_id: String, source_id: String, source_index: int, target_index: int
) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return BossReforge.check_transfer(
		_reforge_holdings(),
		save_data.meta_progression.gear,
		save_data.meta_progression.relics,
		target_id,
		source_id,
		source_index,
		target_index,
		game_content
	)


## Der Affix, wie er nach dem Übertragen auf dem Ziel stünde (Herkunfts-Grenze des Ziels), oder
## `null`, wenn es die Stücke oder den Platz nicht gibt.
func get_transferred_affix(target_id: String, source_id: String, source_index: int) -> RolledAffix:
	if not has_game():
		return null
	var gear := save_data.meta_progression.gear
	var source := gear.get_affixes(source_id)
	if source == null or gear.get_affixes(target_id) == null:
		return null
	if source_index < 0 or source_index >= source.affixes.size():
		return null
	return BossReforge.get_transferred_affix(gear, target_id, source_id, source_index, game_content)


## Übertragen (PRD Boss-Ressourcen und Unikate 4.1): Der Affix wandert, die Quelle zerfällt, die
## Gebundene Seele ist verbraucht; speichert. Erfolg: der `ReforgePlan` (mit
## `removed_instance_id`); sonst wie `check_transfer`, und nichts ändert sich.
func transfer_affix(
	target_id: String, source_id: String, source_index: int, target_index: int
) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_reforge(
		BossReforge.plan_transfer(
			_reforge_holdings(),
			save_data.meta_progression.gear,
			save_data.meta_progression.relics,
			target_id,
			source_id,
			source_index,
			target_index,
			game_content
		)
	)


## Ob sich für diesen Affix-Platz die Auswahl zeigen lässt (`BossReforge.check_choice`).
func check_affix_choice(instance_id: String, place_index: int) -> Outcome:
	var guard := _check_no_pending_choice()
	if not guard.is_ok:
		return guard
	return BossReforge.check_choice(
		_reforge_holdings(), save_data.meta_progression.gear, instance_id, place_index, game_content
	)


## Auswählen, erster Teil (PRD Boss-Ressourcen und Unikate 4.1): würfelt die Optionen, bucht die
## Verbotene Seite sofort ab und speichert. Die Optionen liegen nur im Speicher
## (`get_pending_affix_choice`): Endet das Spiel vor der Wahl, bleibt der alte Affix und die Seite
## ist trotzdem verbraucht. Erfolg: die `AffixChoiceOffer`; sonst wie `check_affix_choice`.
func reveal_affix_choice(instance_id: String, place_index: int) -> Outcome:
	var guard := _check_no_pending_choice()
	if not guard.is_ok:
		return guard
	var offer := BossReforge.plan_choice_offer(
		_reforge_holdings(),
		save_data.meta_progression.gear,
		instance_id,
		place_index,
		game_content,
		reforge_rng
	)
	if not offer.is_ok:
		return offer
	if not debug_free_reforge:
		_commit(save_data.with_holdings((offer as AffixChoiceOffer).holdings_after))
	_pending_affix_choice = offer as AffixChoiceOffer
	affix_choice_changed.emit()
	return offer


## Die gezeigte Auswahl, die noch auf eine Wahl wartet, oder `null`. Hat sich das Stück seitdem
## geändert (oder ist es weg), verfällt sie: der alte Affix bleibt.
func get_pending_affix_choice() -> AffixChoiceOffer:
	if _pending_affix_choice == null or not has_game():
		return null
	var piece := save_data.meta_progression.gear.get_affixes(_pending_affix_choice.instance_id)
	if piece == null or piece.to_dict() != _pending_affix_choice.piece_before.to_dict():
		_pending_affix_choice = null
	return _pending_affix_choice


## Auswählen, zweiter Teil: Die Option `option_index` der gezeigten Auswahl ersetzt den alten Affix;
## kostet nichts mehr, speichert. Erfolg: der `ReforgePlan`; Fehlschlag REFORGE_CHOICE_EXPIRED
## (keine Auswahl, oder das Stück hat sich geändert) oder REFORGE_INVALID_PLACE.
func pick_affix_choice(option_index: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var offer := get_pending_affix_choice()
	if offer == null:
		return Outcome.failure(ErrorCodes.REFORGE_CHOICE_EXPIRED, "Es liegt keine Auswahl bereit.")
	var plan := BossReforge.plan_choice_pick(
		save_data.holdings, save_data.meta_progression.gear, offer, option_index, game_content
	)
	if plan.is_ok:
		_pending_affix_choice = null
		affix_choice_changed.emit()
	return _commit_reforge(plan)


## Ein Spiel läuft und keine gezeigte Auswahl wartet (sonst ginge mit einer neuen Seite die alte
## Auswahl verloren): REFORGE_CHOICE_PENDING.
func _check_no_pending_choice() -> Outcome:
	var guard := _require_game()
	if not guard.is_ok or get_pending_affix_choice() == null:
		return guard
	return Outcome.failure(
		ErrorCodes.REFORGE_CHOICE_PENDING,
		"Wähle zuerst eine der gezeigten Optionen oder behalte den alten Affix."
	)


## Auswählen: den alten Affix behalten. Die gezeigte Auswahl verfällt; die Seite bleibt verbraucht.
func keep_old_affix() -> void:
	if _pending_affix_choice == null:
		return
	_pending_affix_choice = null
	affix_choice_changed.emit()


## Das Gold des Spielers; ohne Spiel 0.
func get_gold_amount() -> int:
	return save_data.meta_progression.economy.gold_amount if has_game() else 0


## Schreibt Gold gut (Truhen eines Laufs) und speichert; ohne Gold ändert sich nichts.
func earn_gold(gold_amount: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	if gold_amount <= 0:
		return Outcome.success()
	var economy := save_data.meta_progression.economy
	economy = economy.with_gold(economy.gold_amount + gold_amount)
	_commit(save_data.with_meta_progression(save_data.meta_progression.with_economy(economy)))
	return Outcome.success()


## Was der Verkauf dieser Stücke brächte (PRD Gold 3.2), ohne etwas zu ändern: der `SalePlan` oder
## der Grund, warum es nicht geht.
func check_sale(instance_ids: Array[String]) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return ItemSale.plan_sale(save_data, instance_ids, game_content)


## Verkauft Ausrüstung aus Lager und Taschen für Gold. Erfolg: der `SalePlan`.
func sell_items(instance_ids: Array[String]) -> Outcome:
	var plan := check_sale(instance_ids)
	if not plan.is_ok:
		return plan
	_commit(ItemSale.apply_sale(save_data, plan as SalePlan))
	return plan


## Ginge der Kauf dieser Ware (PRD Gold 3.3)? Der `ShopPurchasePlan` oder der Grund dagegen.
func check_purchase(offer: ShopOfferDef) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return ShopPurchase.plan_purchase(save_data, offer, game_content)


## Kauft diese Ware im Shop: Das Gold wird abgezogen, die Ware kommt in Taschen und Lager oder in
## den Bestand an Verbrauchsgütern.
func buy_offer(offer: ShopOfferDef) -> Outcome:
	var plan := check_purchase(offer)
	if not plan.is_ok:
		return plan
	_commit(ShopPurchase.apply_purchase(save_data, plan as ShopPurchasePlan))
	if offer.is_consumable():
		consumables_changed.emit()
	return plan


## Ginge die nächste Ausbaustufe des Lagers oder dieser Tasche (PRD Gold 3.4)? Der
## `SpaceUpgradePlan` oder der Grund dagegen.
func check_space_upgrade(container_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return SpaceUpgrade.plan_upgrade(save_data, container_id, game_content)


## Vergrößert das Lager oder diese Tasche um eine Stufe und zieht das Gold ab.
func upgrade_space(container_id: String) -> Outcome:
	var plan := check_space_upgrade(container_id)
	if not plan.is_ok:
		return plan
	_commit(SpaceUpgrade.apply_upgrade(save_data, plan as SpaceUpgradePlan, game_content))
	return plan


## Die Relikte der Items im aktiven Raster und der vergebenen Fassungen des Passivbaums für einen
## Dungeon-Lauf (PRD_Sockel_Praegen 7, PRD Stäbe/Runen/Passivbaum 7.7), wie
## `get_active_artwork_effects`: gleiche nur einmal (bester Wurf), nicht passende wirken nicht. Der
## Bosskampf fragt das nie.
func get_active_relics() -> RelicEffectSet:
	if not has_game():
		return RelicEffectSet.create_empty()
	var candidates: Array[ActiveRelic] = []
	for grid_entry in save_data.active_grid:
		var sockets := ItemSockets.of(
			grid_entry.instance_id,
			game_content.get_item(grid_entry.item_id),
			ItemQuality.get_tier(save_data.item_qualities, grid_entry.instance_id),
			get_relics(),
			game_content,
			save_data.meta_progression.gear
		)
		for index in sockets.minted.size():
			var relic := game_content.relics.get_relic(sockets.minted[index].relic_id)
			if relic != null:
				candidates.append(
					ActiveRelic.create(
						relic,
						sockets.minted[index].rolls_t,
						grid_entry.instance_id,
						sockets.fits[index]
					)
				)
	candidates.append_array(
		TreeSockets.collect_active(get_relics(), get_allocated_passive_nodes(), game_content)
	)
	return RelicEffectSet.build(candidates)


## Die Relikte des Spielstands (Würfe im Lager, Sockel, wartende Funde).
func get_relics() -> RelicHoldings:
	if not has_game():
		return RelicHoldings.create_empty()
	return save_data.meta_progression.relics


## Dev-Werkzeug: legt `quantity` Stück dieser Rune (Item-ID) in Taschen oder Lager. Fehlschlag:
## GRID_UNKNOWN_ITEM (keine Rune) oder GRID_NO_SPACE (nicht alles passt hinein; dann ändert sich
## nichts).
func add_debug_runes(rune_item_id: String, quantity: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var rune_item := game_content.get_item(rune_item_id)
	if not (rune_item is RuneItemDef or rune_item is TriggerRuneItemDef):
		return Outcome.failure(ErrorCodes.GRID_UNKNOWN_ITEM, "Das ist keine Rune.")
	var insertion := save_data.holdings.with_material_added(rune_item_id, quantity, game_content)
	if insertion.leftover_count > 0:
		return Outcome.failure(ErrorCodes.GRID_NO_SPACE, "Im Lager ist kein Platz für die Runen.")
	_commit(save_data.with_holdings(insertion.holdings))
	return Outcome.success()


## Ob sich Runen dieser Art (Item-ID) verschmelzen lassen (`RuneMerge.plan_merge`).
func check_rune_merge(rune_item_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return RuneMerge.plan_merge(
		save_data.holdings, rune_item_id, game_content, get_staff_rune_rules().free_merge
	)


## Verschmilzt einmal gleiche Runen zu einer der nächsten Stufe; kostet Barren. Erfolg: der
## `RuneMergePlan`.
func merge_runes(rune_item_id: String) -> Outcome:
	var plan := check_rune_merge(rune_item_id)
	if not plan.is_ok:
		return plan
	_replace_save_data(save_data.with_holdings((plan as RuneMergePlan).holdings_after))
	_request_save()
	return plan


## Ob sich diese Rune (Item-ID) zu Schwarzglut zerlegen lässt (`RuneDismantle.plan_dismantle`).
func check_rune_dismantle(rune_item_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return RuneDismantle.plan_dismantle(save_data.holdings, rune_item_id, game_content)


## Zerlegt eine Unterstützungs-Rune ab Stufe 3 aus dem Besitz zu Schwarzglut (PRD
## Barriere/Schwarzglut/Verderben 5.1). Erfolg: der `RuneDismantlePlan`.
func dismantle_rune(rune_item_id: String) -> Outcome:
	var plan := check_rune_dismantle(rune_item_id)
	if not plan.is_ok:
		return plan
	_replace_save_data(save_data.with_holdings((plan as RuneDismantlePlan).holdings_after))
	_request_save()
	return plan


## Ob sich diese verderbte Rune (Instanz-ID im Besitz) zu Schwarzglut zerlegen lässt
## (`RuneDismantle.plan_dismantle_corrupted`).
func check_corrupted_rune_dismantle(rune_instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return RuneDismantle.plan_dismantle_corrupted(
		save_data.holdings, get_corrupted_runes(), rune_instance_id, game_content
	)


## Zerlegt eine verderbte Rune aus dem Besitz zu Schwarzglut; ihre Daten verschwinden mit ihr (PRD
## Barriere/Schwarzglut/Verderben 5.1, 6.6). Erfolg: der `RuneDismantlePlan`.
func dismantle_corrupted_rune(rune_instance_id: String) -> Outcome:
	var plan := check_corrupted_rune_dismantle(rune_instance_id)
	if not plan.is_ok:
		return plan
	var dismantle_plan := plan as RuneDismantlePlan
	_replace_save_data(
		save_data.with_holdings(dismantle_plan.holdings_after).with_meta_progression(
			save_data.meta_progression.with_corrupted_runes(dismantle_plan.corrupted_runes_after)
		)
	)
	_request_save()
	return plan


## Ob sich diese Rune (Item-ID) verderben lässt, ohne zu würfeln (`RuneCorruption.check_corrupt`).
func check_rune_corruption(rune_item_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return RuneCorruption.check_corrupt(save_data.holdings, rune_item_id, game_content)


## Verdirbt eine Unterstützungs-Rune aus dem Besitz mit Schwarzglut (PRD Barriere/Schwarzglut/
## Verderben 6.1): genau einer von fünf Ausgängen, nicht rückgängig zu machen. Erfolg: der
## `RuneCorruptionPlan` (Ausgang und Instanz-ID der verderbten Rune, leer wenn sie zerbrach).
func corrupt_rune(rune_item_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var plan := RuneCorruption.plan_corrupt(
		save_data.holdings,
		get_corrupted_runes(),
		rune_item_id,
		game_content,
		corruption_rng,
		get_staff_rune_rules().corruption_never_shatters
	)
	if not plan.is_ok:
		return plan
	var corruption_plan := plan as RuneCorruptionPlan
	_replace_save_data(
		save_data.with_holdings(corruption_plan.holdings_after).with_meta_progression(
			save_data.meta_progression.with_corrupted_runes(corruption_plan.corrupted_runes_after)
		)
	)
	_request_save()
	return plan


## Dev-Geber (nur Debug-Build, PRD Barriere/Schwarzglut/Verderben 7): eine verderbte Rune mit
## gewählter Stufe, Bonus und Element ins Lager (`RuneCorruption.plan_debug_piece`).
func add_debug_corrupted_rune(
	rune_id: StringName, level: int, bonus_id: StringName, element: Element.Kind
) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var plan := RuneCorruption.plan_debug_piece(
		save_data.holdings, get_corrupted_runes(), rune_id, level, bonus_id, element, game_content
	)
	if not plan.is_ok:
		return plan
	var piece_plan := plan as RuneCorruptionPlan
	_replace_save_data(
		save_data.with_holdings(piece_plan.holdings_after).with_meta_progression(
			save_data.meta_progression.with_corrupted_runes(piece_plan.corrupted_runes_after)
		)
	)
	_request_save()
	return plan


## Die verderbten Runen im Lager und in den Stäben (ohne Spiel keine).
func get_corrupted_runes() -> CorruptedRunes:
	if not has_game():
		return CorruptedRunes.create_empty()
	return save_data.meta_progression.corrupted_runes


## Die Runen in den Stäben (ohne Spiel keine).
func get_staff_runes() -> StaffRunes:
	if not has_game():
		return StaffRunes.create_empty()
	return save_data.meta_progression.staff_runes


## Ob sich diese Rune in diesen Platz des Stabs einsetzen lässt (`RuneSocketing.plan_insert`;
## `RuneSocketing.SKILL_SLOT` ist der Platz der Fertigkeits-Rune).
func check_insert_rune(staff_instance_id: String, rune_item_id: String, slot_index: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return RuneSocketing.plan_insert(
		save_data.holdings,
		save_data.meta_progression.staff_runes,
		save_data.item_qualities,
		staff_instance_id,
		rune_item_id,
		slot_index,
		game_content,
		get_corrupted_runes(),
		get_staff_rune_rules()
	)


## Setzt eine Rune aus dem Besitz in den Platz des Stabs.
func insert_rune(staff_instance_id: String, rune_item_id: String, slot_index: int) -> Outcome:
	return _commit_rune_plan(check_insert_rune(staff_instance_id, rune_item_id, slot_index))


## Setzt eine Rune aus dem Besitz in den Platz des Stabs; eine Rune, die dort steckt, kommt im
## selben Schritt zurück (`RuneSocketing.plan_swap`).
func swap_rune(staff_instance_id: String, rune_item_id: String, slot_index: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_rune_plan(
		RuneSocketing.plan_swap(
			save_data.holdings,
			save_data.meta_progression.staff_runes,
			save_data.item_qualities,
			staff_instance_id,
			rune_item_id,
			slot_index,
			game_content,
			get_corrupted_runes(),
			get_staff_rune_rules()
		)
	)


## Ob sich diese verderbte Rune (Instanz-ID im Besitz) in diesen Platz des Stabs einsetzen lässt
## (`RuneSocketing.plan_insert_corrupted`).
func check_insert_corrupted_rune(
	staff_instance_id: String, rune_instance_id: String, slot_index: int
) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return RuneSocketing.plan_insert_corrupted(
		save_data.holdings,
		save_data.meta_progression.staff_runes,
		get_corrupted_runes(),
		save_data.item_qualities,
		staff_instance_id,
		rune_instance_id,
		slot_index,
		game_content,
		get_staff_rune_rules()
	)


## Setzt eine verderbte Rune aus dem Besitz in den Platz des Stabs; sie behält ihre Instanz-ID.
func insert_corrupted_rune(
	staff_instance_id: String, rune_instance_id: String, slot_index: int
) -> Outcome:
	return _commit_rune_plan(
		check_insert_corrupted_rune(staff_instance_id, rune_instance_id, slot_index)
	)


## Wie `swap_rune`, aber mit einer verderbten Rune aus dem Besitz.
func swap_corrupted_rune(
	staff_instance_id: String, rune_instance_id: String, slot_index: int
) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_rune_plan(
		RuneSocketing.plan_swap_corrupted(
			save_data.holdings,
			save_data.meta_progression.staff_runes,
			get_corrupted_runes(),
			save_data.item_qualities,
			staff_instance_id,
			rune_instance_id,
			slot_index,
			game_content,
			get_staff_rune_rules()
		)
	)


## Nimmt die Rune aus dem Platz des Stabs; sie kommt in Taschen oder Lager zurück.
func remove_rune(staff_instance_id: String, slot_index: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_rune_plan(
		RuneSocketing.plan_remove(
			save_data.holdings,
			save_data.meta_progression.staff_runes,
			staff_instance_id,
			slot_index,
			game_content
		)
	)


func _commit_rune_plan(plan: Outcome) -> Outcome:
	if not plan.is_ok:
		return plan
	var socket_plan := plan as RuneSocketPlan
	_commit(
		save_data.with_holdings(socket_plan.holdings).with_meta_progression(
			save_data.meta_progression.with_staff_runes(socket_plan.staff_runes)
		)
	)
	return plan


## Legt die Fertigkeits-Runen der besiegten Bosse ab, die der Spieler noch nicht bekommen hat (PRD
## Kettenblitz/Pulsschlag 5.3; aus einem Dungeon-Abschluss PRD Zauber, Auslöser, Runenwörter 4.7):
## nach dem Laden (alte Spielstände), nach jedem Boss-Kampf und nach jedem Dungeon-Lauf. Ohne
## Platz wartet die Rune bis zum nächsten Versuch. Speichert nur, wenn etwas abgelegt wurde.
func grant_owed_skill_runes() -> SkillRuneGrant:
	if not has_game():
		var no_game := SkillRuneGrant.new()
		no_game.save_data = save_data
		return no_game
	var skill_grant := SkillRuneGrant.grant(save_data, game_content)
	if not skill_grant.granted_names.is_empty():
		_commit(skill_grant.save_data)
	return skill_grant


## Legt die Runentafel des ersten Siegs über den Archivar ab, wenn der Spieler sie noch nicht bekam
## (PRD Zauber, Auslöser, Runenwörter 6.2): nach dem Laden und nach jedem Boss-Kampf. Ohne Platz
## wartet sie bis zum nächsten Versuch. Speichert nur, wenn etwas abgelegt wurde.
func grant_owed_rune_tablets() -> RuneTabletGrant:
	if not has_game():
		var no_game := RuneTabletGrant.new()
		no_game.save_data = save_data
		return no_game
	var tablet_grant := RuneTabletGrant.grant(save_data, game_content)
	if tablet_grant.granted_count > 0:
		_commit(tablet_grant.save_data)
	return tablet_grant


## Die Kennungen der Runenwörter, die der Spieler kennt (leer ohne Spiel).
func get_known_rune_word_ids() -> PackedStringArray:
	if save_data == null:
		return PackedStringArray()
	return save_data.meta_progression.known_rune_word_ids.duplicate()


## Gibt es noch ein Runenwort, das der Spieler nicht kennt? Ohne Spiel nein (dann fallen auch keine
## Runentafeln).
func has_unknown_rune_words() -> bool:
	if not has_game() or game_content.runes == null:
		return false
	return not (
		RuneWordDiscovery
		. find_unknown(save_data.meta_progression.known_rune_word_ids, game_content.runes.words)
		. is_empty()
	)


## Liest eine Runentafel (PRD Zauber, Auslöser, Runenwörter 6.2): Sie verrät ein zufälliges
## unbekanntes Wort und ist danach verbraucht. Ohne Tafel RUNE_NOT_OWNED, ohne unbekanntes Wort
## RUNE_TABLET_NOTHING_TO_REVEAL (nichts ändert sich). Erfolg: `RuneTabletRead` (Wort, Hinweis).
func read_rune_tablet() -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var read := RuneTabletRead.plan(save_data, game_content, tablet_rng)
	if not read.is_ok:
		return read
	var tablet_read := read as RuneTabletRead
	_commit(tablet_read.apply(save_data))
	rune_words_discovered.emit([tablet_read.word.id] as Array[StringName])
	return read


## Dev-Werkzeug (PRD Zauber, Auslöser, Runenwörter 7): Der Spieler kennt alle Runenwörter
## (`reveal_all`) oder keins mehr. Neu bekannte meldet `rune_words_discovered` (mit dem
## Entdeckungs-Effekt im Runen-Fenster). Wörter, die schon im Stab stehen, entdeckt erst die nächste
## Änderung an den Runen wieder.
func set_debug_known_rune_words(reveal_all: bool) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var known := PackedStringArray()
	var new_word_ids: Array[StringName] = []
	if reveal_all:
		for word in game_content.runes.words.words:
			known.append(String(word.id))
			if not save_data.meta_progression.known_rune_word_ids.has(String(word.id)):
				new_word_ids.append(word.id)
	_commit(
		save_data.with_meta_progression(save_data.meta_progression.with_known_rune_words(known))
	)
	if not new_word_ids.is_empty():
		rune_words_discovered.emit(new_word_ids)
	return Outcome.success()


## Legt die wartenden Relikte ins Lager, so weit Platz ist (PRD_Sockel_Praegen 4.5). Erfolg, wenn
## mindestens eins abgelegt wurde; sonst GRID_NO_SPACE.
func place_pending_relics() -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var placement := RelicGrant.grant(
		save_data.holdings, get_relics(), [] as Array[MintedRelic], game_content
	)
	if placement.placed_relic_ids.is_empty():
		return Outcome.failure(ErrorCodes.GRID_NO_SPACE, "Im Lager ist kein Platz.")
	_commit_relic_grant(placement)
	return Outcome.success()


## Dev: legt ein Relikt mit diesem Wurf (0 bis 1, für alle Werte gleich) ins Lager. Ein volles Lager
## ändert nichts (GRID_NO_SPACE), ein unbekanntes Relikt auch nicht (SAVE_UNKNOWN_RELIC).
func add_debug_relic(relic_id: String, roll_t: float) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var relic := game_content.relics.get_relic(relic_id)
	if relic == null:
		return Outcome.failure(ErrorCodes.SAVE_UNKNOWN_RELIC, "Unbekanntes Relikt: %s" % relic_id)
	var rolls_t := PackedFloat32Array()
	for roll_def in relic.rolls:
		rolls_t.append(clampf(roll_t, 0.0, 1.0))
	var placement := RelicGrant.grant(
		save_data.holdings,
		get_relics().with_pending([] as Array[MintedRelic]),
		[MintedRelic.create(relic_id, rolls_t)] as Array[MintedRelic],
		game_content
	)
	if placement.placed_relic_ids.is_empty():
		return Outcome.failure(ErrorCodes.GRID_NO_SPACE, "Das Lager ist voll")
	placement.relics = placement.relics.with_pending(get_relics().pending)
	_commit_relic_grant(placement)
	return Outcome.success()


## Prägt das Relikt `relic_instance_id` (im Lager) auf `item_instance_id`; mit `replaced_index` ab 0
## an die Stelle dieses geprägten Relikts (Überprägen, das alte ist zerstört). `is_free` nur für den
## Dev-Schalter. Fehlschlag: der Code von `RelicImprint.plan_imprint`, nichts ändert sich.
func imprint_relic(
	item_instance_id: String, relic_instance_id: String, replaced_index: int = -1, is_free := false
) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var plan := RelicImprint.plan_imprint(
		save_data, item_instance_id, relic_instance_id, replaced_index, is_free, game_content
	)
	if not plan.is_ok:
		return plan
	return _commit_imprint(RelicImprint.apply(save_data, plan as RelicImprintPlan, game_content))


## Fragt, ob dieses Prägen jetzt ginge (für Knöpfe und Gründe), ohne etwas zu ändern.
func check_imprint_relic(
	item_instance_id: String, relic_instance_id: String, replaced_index: int = -1, is_free := false
) -> Outcome:
	if not has_game():
		return _require_game()
	return RelicImprint.plan_imprint(
		save_data, item_instance_id, relic_instance_id, replaced_index, is_free, game_content
	)


## Zieht das geprägte Relikt `minted_index` von `source_instance_id` mit unverändertem Wurf auf
## `target_instance_id` um.
func remint_relic(
	source_instance_id: String, minted_index: int, target_instance_id: String, is_free := false
) -> Outcome:
	var plan := check_remint_relic(source_instance_id, minted_index, target_instance_id, is_free)
	if not plan.is_ok:
		return plan
	return _commit_imprint(RelicImprint.apply(save_data, plan as RelicImprintPlan, game_content))


## Fragt, ob dieses Umprägen jetzt ginge, ohne etwas zu ändern.
func check_remint_relic(
	source_instance_id: String, minted_index: int, target_instance_id: String, is_free := false
) -> Outcome:
	if not has_game():
		return _require_game()
	return RelicImprint.plan_remint(
		save_data, source_instance_id, minted_index, target_instance_id, is_free, game_content
	)


## Leert den Sockel `minted_index` dieses Items; das Relikt ist zerstört (kostenlos).
func clear_relic_socket(item_instance_id: String, minted_index: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var result := RelicImprint.clear_socket(save_data, item_instance_id, minted_index)
	if not result.is_ok:
		return result
	return _commit_imprint(result as RelicImprintResult)


func _commit_imprint(result: RelicImprintResult) -> Outcome:
	_replace_save_data(result.save_data)
	_add_events(result.events)
	_request_save()
	return Outcome.success()


## Nach dem Laden: Relikte, die nicht mehr in die Sockel ihres Items passen, kommen ins Lager oder
## warten auf Platz (`RelicSocketCleanup`). Passt alles, ändert sich nichts und nichts wird
## gespeichert.
func _release_unfit_relics() -> void:
	var relics := get_relics()
	var released := RelicSocketCleanup.release_unfit(
		save_data.holdings,
		save_data.item_qualities,
		relics,
		game_content,
		save_data.meta_progression.gear
	)
	if released == relics:
		return
	_commit_relic_grant(
		RelicGrant.grant(save_data.holdings, released, [] as Array[MintedRelic], game_content)
	)


func _commit_relic_grant(placement: RelicGrant) -> void:
	_commit(
		save_data.with_holdings(placement.holdings).with_meta_progression(
			save_data.meta_progression.with_relics(placement.relics)
		)
	)


## Fragt, ob dieses Verschieben jetzt gültig wäre: Erfolg, oder der Fehlschlag mit Code und Meldung,
## die `move_grid_item` zurückgäbe (GRID_ITEM_NOT_FOUND, GRID_UNKNOWN_CONTAINER, GRID_UNKNOWN_ITEM,
## GRID_CONTAINER_REJECTS_ITEM, GRID_OUT_OF_BOUNDS, GRID_OVERLAP). Ändert nichts, meldet kein Signal
## und speichert nicht; das Raster fragt bei jeder Mausbewegung über dem Raster, um die Vorschau
## grün oder rot zu zeichnen (in TheIdle ruft
## `InventoryGrids.tsx` dafür `planGridMove` selbst auf).
func check_grid_move(move: GridMove) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := InventoryGrid.plan_grid_move(save_data.holdings, move, game_content)
	if not plan.is_ok:
		return plan
	return Outcome.success()


## Verschiebt ein Item im oder zwischen den Containern (aktives Raster, Lager, Innenraster der
## Taschen). In TheIdle lief das über eine Edge Function.
func move_grid_item(move: GridMove) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := InventoryGrid.plan_grid_move(save_data.holdings, move, game_content)
	if not plan.is_ok:
		return plan

	_commit(save_data.with_holdings((plan as GridMovePlan).resulting_holdings))
	return Outcome.success()


## Fragt, ob dieses Item in den Container `target_container_id` (eine Tasche, das Lager) gelegt
## werden dürfte (PRD Inventar 4.3): Erfolg oder der Fehlschlag, den `transfer_item` zurückgäbe.
## Ändert nichts und speichert nicht; die Vorschau über einer Tasche färbt sich danach blau oder
## rot.
func check_item_transfer(instance_id: String, target_container_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := InventoryTransfer.plan_insert_into_container(
		save_data.holdings, instance_id, target_container_id, game_content
	)
	if not plan.is_ok:
		return plan
	return Outcome.success()


## Legt das Item an die erste freie Stelle des Containers (auf eine Tasche gezogen). Erfolg ist ein
## `TransferPlan` mit Ziel und Menge (bei einem Stapel bleibt der Rest, der nicht mehr hineinpasste,
## am Ursprungsort).
func transfer_item(instance_id: String, target_container_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := InventoryTransfer.plan_insert_into_container(
		save_data.holdings, instance_id, target_container_id, game_content
	)
	return _commit_transfer(plan)


## Fragt, ob sich diese zwei Stapel zusammenlegen ließen (`merge_stacks` gäbe denselben Fehler).
func check_stack_merge(source_id: String, target_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	if EssenceMerge.plan_merge(save_data.holdings, source_id, target_id, game_content).is_ok:
		return Outcome.success()
	var plan := InventoryTransfer.plan_merge_stacks(
		save_data.holdings, source_id, target_id, game_content
	)
	if not plan.is_ok:
		return plan
	return Outcome.success()


## Legt den Stapel `source_id` auf den Stapel `target_id` (bis zur Stapelgröße). Erfolg ist ein
## `TransferPlan`; was nicht mehr hineinpasst, bleibt im Quellstapel. Zwei gleiche Essenzen in der
## Essenz-Tasche werden stattdessen zusammengeführt (PRD Essenzen 3): Erfolg ist dann ein
## `EssenceMergePlan`.
func merge_stacks(source_id: String, target_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var essence_plan := EssenceMerge.plan_merge(
		save_data.holdings, source_id, target_id, game_content
	)
	if essence_plan.is_ok:
		_commit(save_data.with_holdings((essence_plan as EssenceMergePlan).holdings_after))
		return essence_plan

	var plan := InventoryTransfer.plan_merge_stacks(
		save_data.holdings, source_id, target_id, game_content
	)
	return _commit_transfer(plan)


## "Alles zusammenführen" in dieser Essenz-Tasche (PRD Essenzen 3): Erfolg ist ein
## `EssenceMergePlan`, sonst der Fehler von `EssenceMerge.plan_merge_all`.
func merge_all_essences(bag_instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := EssenceMerge.plan_merge_all(save_data.holdings, bag_instance_id, game_content)
	if plan.is_ok:
		_commit(save_data.with_holdings((plan as EssenceMergePlan).holdings_after))
	return plan


## Ist das die Essenz-Tasche (dort gibt es "Alles zusammenführen")?
func is_essence_merge_bag(bag_instance_id: String) -> bool:
	if not has_game() or game_content.essence_config == null:
		return false
	var bag_entry := save_data.holdings.find_entry(bag_instance_id)
	return bag_entry != null and bag_entry.item_id == game_content.essence_config.merge_bag_item_id


## Holt alles, was diese Tasche einsammelt (Erzbeutel: Material), aus Lager und anderen Taschen
## hinein.
## Erfolg ist ein `BulkTransferPlan`, sonst der Fehler von `BagCollect.plan_collect`.
func collect_into_bag(bag_instance_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	return _commit_bulk_transfer(
		BagCollect.plan_collect(save_data.holdings, bag_instance_id, game_content)
	)


## Shift + Klick (PRD Inventar 4.4): schickt das Item in das erste der offenen Fenster
## (`open_bag_ids`, das oberste zuerst), das es annimmt, sonst ins aktive Raster; ein Item
## außerhalb des Lagers geht ins Lager. Erfolg ist ein `TransferPlan`, ein Fehlschlag meldet "kein
## passender Platz".
func quick_move_item(instance_id: String, open_bag_ids: Array[String]) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var plan := InventoryTransfer.plan_quick_move(
		save_data.holdings, instance_id, open_bag_ids, game_content
	)
	return _commit_transfer(plan)


## Legt das nach einem Boss-Sieg gewählte Beuteteil ins Lager (Instanz-ID `boss-loot-<n>`), in der
## Qualität der Boss-Stufe (`quality`, Normal = wie bisher). Mit `gear_drop` (dem gewürfelten
## Stück des Angebots, PRD Item-Affixe 4.7) kommen dessen Qualität, Kunstwerk-Effekt und Werte.
## Ein Fehlschlag (z. B. volles Lager) ändert nichts: Die Auswahl bleibt offen.
func claim_boss_loot(
	boss_id: String,
	item_id: String,
	quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL,
	gear_drop: GearDrop = null
) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var state := BossLootClaimState.create(save_data.holdings, save_data.boss_loot_claim_count)
	var plan := BossLootClaim.plan_boss_loot_claim(state, boss_id, item_id, game_content)
	if not plan.is_ok:
		return plan

	var claim_plan := plan as BossLootClaimPlan
	var claimed := BossLootClaim.apply_boss_loot_claim(state, claim_plan)
	var qualities := save_data.item_qualities.duplicate()
	var effects := save_data.item_artwork_effects.duplicate()
	var gear := save_data.meta_progression.gear
	var claimed_quality := gear_drop.quality if gear_drop != null else quality
	if claimed_quality != ItemQuality.Tier.NORMAL:
		qualities[claim_plan.instance_id] = claimed_quality
	if gear_drop != null and not gear_drop.artwork_effect_id.is_empty():
		effects[claim_plan.instance_id] = gear_drop.artwork_effect_id
	if gear_drop != null and gear_drop.affixes != null:
		gear = gear.with_piece(claim_plan.instance_id, gear_drop.affixes)
	_commit(
		(
			save_data
			. with_holdings(claimed.holdings)
			. with_boss_loot_claim_count(claimed.boss_loot_claim_count)
			. with_quality_data(qualities, effects)
			. with_meta_progression(save_data.meta_progression.with_gear(gear))
		)
	)
	return Outcome.success()


## Schreibt den Beitrag eines beendeten Dungeon-Laufs oder Boss-Kampfs auf die All-Time-Zähler und
## die Talentbäume (Kills je Fähigkeit) und speichert (Lauf- oder Kampfende).
func record_combat_totals(run_totals: CombatRunTotals) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	_commit(
		(
			save_data
			. with_account_stats(
				AccountStats.add_combat_run_totals(save_data.account_stats, run_totals)
			)
			. with_ability_mastery(
				MasteryCalc.add_kills(save_data.ability_mastery, run_totals.kills_by_ability)
			)
			. with_meta_progression(_meta_with_kills(run_totals.get_all_kills()))
		)
	)
	return Outcome.success()


## Die All-Time-Zähler (Kills, Läufe, Schatz-Goblins); ohne Spiel leer.
func get_account_stats() -> AccountStats:
	if not has_game():
		return AccountStats.create_empty()
	return save_data.account_stats


## Gesamt-Kills und vergebene Knoten des Passivbaums; ohne Spiel leer.
func get_meta_progression() -> MetaProgressionState:
	if not has_game():
		return MetaProgressionState.create_empty()
	return save_data.meta_progression


## Nur für die Dev-Werkzeuge des Passivbaums (Debug-Build): schreibt Gesamt-Kills gut (also EP),
## ohne Lauf. Speichert.
func debug_add_total_kills(kills: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	_commit(save_data.with_meta_progression(_meta_with_kills(kills)))
	return Outcome.success()


## Dev: so viele Kills, dass der Charakter das höchste Level und damit alle Passivpunkte hat (PRD
## Stäbe/Runen/Passivbaum 10). Speichert.
func debug_reach_max_character_level() -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var config := game_content.passive_tree
	var xp_needed := 0
	for level in range(1, config.max_level):
		xp_needed += config.xp_per_level[mini(level - 1, config.xp_per_level.size() - 1)]
	var kills_needed := ceili(xp_needed / config.xp_per_kill)
	return debug_add_total_kills(maxi(kills_needed - get_meta_progression().total_kill_count, 0))


## Setzt das Charakter-Level zurück (Knopf im Charakter-Fenster, Wunsch von Daniel vom 15.11.2026):
## 0 Kills, also Level 1, und alle Knoten des Passivbaums sind frei. Ausrüstung, Inventar und
## Statistik bleiben. Speichert.
func reset_character_level() -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	_commit(
		save_data.with_meta_progression(
			save_data.meta_progression.with_kill_count(0).with_passive_nodes(PackedStringArray())
		)
	)
	return Outcome.success()


## Was der eben gebuchte Lauf zum Charakter-Level beigetragen hat (`kills_before`: Gesamt-Kills vor
## dem Buchen), für den Ergebnis-Bildschirm; `null` ohne Spiel.
func build_level_up_report(kills_before: int) -> LevelUpReport:
	if not has_game():
		return null
	return LevelUpReport.create(
		CharacterLevel.from_kills(kills_before, game_content.passive_tree).level,
		get_character_level().level,
		get_available_passive_points()
	)


## Der Passivbaum als Graph (aus dem Inhalt; Wunsch von Daniel vom 15.11.2026).
func get_passive_tree() -> PassiveTree:
	return _passive_tree


## Das Level des Charakters aus den Gesamt-Kills; ohne Spiel Level 1.
func get_character_level() -> CharacterLevel:
	return CharacterLevel.from_kills(
		get_meta_progression().total_kill_count, game_content.passive_tree
	)


## Die vergebenen Knoten des Passivbaums, die es gibt und die mit dem Start verbunden sind (ein
## geänderter Baum lässt Unbekanntes und Abgeschnittenes fallen). Ohne Spiel keine.
func get_allocated_passive_nodes() -> PackedStringArray:
	return PassiveAllocation.keep_connected(_passive_tree, get_meta_progression().passive_node_ids)


## Die vergebenen Knoten des Passivbaums als Knoten (für die Spielerstärke). Ohne Spiel keine.
func get_allocated_passive_node_list() -> Array[PassiveNode]:
	return PassiveAllocation.find_nodes(_passive_tree, get_allocated_passive_nodes())


## Die noch nicht vergebenen Punkte des Passivbaums.
func get_available_passive_points() -> int:
	return PassiveAllocation.get_available_points(
		get_character_level(), get_allocated_passive_nodes()
	)


## Vergibt einen Punkt an diesen Knoten (angrenzend, Punkt frei). Speichert.
func allocate_passive_node(node_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_passive_plan(
		PassiveAllocation.plan_allocate(
			_passive_tree, get_allocated_passive_nodes(), node_id, get_available_passive_points()
		)
	)


## Vergibt den kürzesten Weg zu diesem Knoten, ganz oder gar nicht (ein Nachbar kostet einen Punkt).
## Speichert einmal.
func allocate_passive_path(node_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_passive_plan(
		PassiveAllocation.plan_allocate_path(
			_passive_tree, get_allocated_passive_nodes(), node_id, get_available_passive_points()
		)
	)


## Die Wert-Vorschau: wie sich Stärke, Schaden pro Sekunde und effektives Leben ändern, wenn diese
## Knoten dazukämen. Vergibt nichts.
func preview_passive_nodes(node_ids: PackedStringArray) -> PassivePowerPreview:
	if not has_game():
		return PassivePowerPreview.new()
	var allocated := get_allocated_passive_nodes()
	var with_nodes := allocated.duplicate()
	with_nodes.append_array(node_ids)
	return PassivePowerPreview.compare(_measure_power(allocated), _measure_power(with_nodes))


## Die Spielerstärke mit diesen vergebenen Knoten (sonst alles wie jetzt).
func _measure_power(allocated_ids: PackedStringArray) -> PlayerPowerResult:
	var loadout := get_staff_loadout(false) as StaffLoadout
	var percent := PassiveAllocation.compute_percent_bonus(_passive_tree, allocated_ids)
	var final_stats := _compute_final_stats(
		PassiveAllocation.compute_bonus(_passive_tree, allocated_ids),
		loadout.with_percent_stats(percent) if loadout != null else percent
	)
	return PlayerPower.compute(
		final_stats,
		CharacterStats.compute_final_stats([], game_content),
		game_content.dungeon.abilities.fireball,
		game_content.character_config,
		game_content.dungeon.power,
		get_mastery_nodes(AbilityHit.SOURCE_FIREBALL),
		PassiveAllocation.find_nodes(_passive_tree, allocated_ids),
		loadout
	)


## Nimmt den Punkt aus diesem Knoten zurück, kostenlos, wenn der Rest verbunden bleibt. Speichert.
func refund_passive_node(node_id: String) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_passive_plan(
		PassiveAllocation.plan_refund(_passive_tree, get_allocated_passive_nodes(), node_id)
	)


## Übernimmt die gewählten Optionen (je Rang, `NOT_CHOSEN` = keine) in den Talentbaum der Fähigkeit,
## alle zusammen oder keine: Erste Wahlen sind kostenlos, Umskillen und Abwählen ziehen Gold ab; die
## Kills bleiben. Speichert. Gesperrt ist der Baum während eines Laufs oder Kampfs von selbst: Beide
## sind Vollbild, der Talente-Screen ist dann nicht da.
func confirm_mastery_choices(ability_id: StringName, chosen: Array[int]) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var tree := game_content.mastery.get_tree(ability_id)
	if tree == null:
		return Outcome.failure(
			ErrorCodes.MASTERY_UNKNOWN_TREE,
			'Die Fähigkeit "%s" hat keinen Talentbaum.' % ability_id
		)
	var saved := get_mastery_progress(ability_id)
	var draft := AbilityMasteryProgress.create(ability_id, saved.total_kills, chosen)
	var check := MasteryCalc.check_draft(saved, draft, tree)
	if not check.is_ok:
		return check
	var cost := MasteryCalc.get_draft_cost(
		saved, draft, tree, game_content.mastery.respec_gold_cost
	)
	var gold_check := MasteryCalc.check_respec_gold(cost, get_gold_amount())
	if not gold_check.is_ok:
		return gold_check

	var updated_mastery := save_data.ability_mastery.duplicate()
	updated_mastery[ability_id] = draft
	var meta := save_data.meta_progression
	var economy := meta.economy.with_gold(meta.economy.gold_amount - cost)
	_commit(
		save_data.with_ability_mastery(updated_mastery).with_meta_progression(
			meta.with_economy(economy)
		)
	)
	return Outcome.success()


## Der Fortschritt der Fähigkeit in ihrem Talentbaum; ohne Eintrag (oder ohne Spiel) 0 Kills ohne
## Wahl.
func get_mastery_progress(ability_id: StringName) -> AbilityMasteryProgress:
	if not has_game() or not save_data.ability_mastery.has(ability_id):
		return AbilityMasteryProgress.create_empty(ability_id)
	return save_data.ability_mastery[ability_id]


## Nur für die Dev-Werkzeuge des Talente-Screens (der zeigt sie nur im Debug-Build): schreibt der
## Fähigkeit Kills gut, ohne Lauf. Speichert.
func debug_add_mastery_kills(ability_id: StringName, kills: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var added: Dictionary[StringName, int] = {ability_id: kills}
	_commit(save_data.with_ability_mastery(MasteryCalc.add_kills(save_data.ability_mastery, added)))
	return Outcome.success()


## Nur für die Dev-Werkzeuge (Debug-Build): setzt die Fähigkeit auf 0 Kills ohne Wahl. Speichert.
func debug_reset_mastery(ability_id: StringName) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var remaining := save_data.ability_mastery.duplicate()
	remaining.erase(ability_id)
	_commit(save_data.with_ability_mastery(remaining))
	return Outcome.success()


## Was der eben gebuchte Lauf oder Kampf zum Talentbaum der Fähigkeit beigetragen hat
## (Ergebnis-Bildschirm); `kills_before` ist ihr Stand vor dem Buchen. `null` ohne Baum.
func build_mastery_report(ability_id: StringName, kills_before: int) -> MasteryRunReport:
	var tree := game_content.mastery.get_tree(ability_id) if game_content != null else null
	if tree == null:
		return null
	return MasteryRunReport.create(tree, kills_before, get_mastery_progress(ability_id).total_kills)


## Die Effekte der gewählten Talente dieser Fähigkeit (vor den Upgrades eines Laufs); für den
## Start-Zauber davor die Runen im Stab und die Schlüsselknoten, auch ohne Talentbaum. Leer ohne
## Spiel.
func get_mastery_effects(ability_id: StringName) -> Array[AbilityUpgradeEffect]:
	if game_content == null:
		return [] as Array[AbilityUpgradeEffect]
	var talent_effects := get_talent_effects(ability_id)
	# Runen und Schlüsselknoten gelten für den Start-Zauber, auch ohne Talentbaum (Kettenblitz).
	if ability_id != DungeonAbility.get_source_id(get_start_ability_id()):
		return talent_effects
	# Erst die Runen im Stab, dann die Schlüsselknoten des Passivbaums, dann die Talente (PRD
	# Stäbe/Runen/Passivbaum 5.5).
	var effects := get_boss_ability_effects()
	effects.append_array(talent_effects)
	return effects


## Nur die Effekte der gewählten Talente dieser Fähigkeit aus ihrem eigenen Baum (PRD Talentbäume
## der Zauber 4: auch für den gebundenen Zauber im Dungeon). Leer ohne Baum oder ohne Spiel.
func get_talent_effects(ability_id: StringName) -> Array[AbilityUpgradeEffect]:
	var tree := game_content.mastery.get_tree(ability_id) if game_content != null else null
	if tree == null:
		return [] as Array[AbilityUpgradeEffect]
	return MasteryCalc.active_effects(get_mastery_progress(ability_id), tree)


## Was im Boss-Kampf auf die Fertigkeit des Stabs wirkt: die Effekte der Unikate im aktiven Raster
## (vor den Runen, damit ihre Krit-Regel jeder Rune vorgeht, PRD Boss-Ressourcen und Unikate 5.2),
## die Runen im Stab, dann die Features der Schlüsselknoten. Talente gelten dort nicht.
func get_boss_ability_effects() -> Array[AbilityUpgradeEffect]:
	var loadout := get_staff_loadout() as StaffLoadout
	var gear := _collect_gear_affix_effects()
	var effects := gear.get_unique_effects_for(_get_start_ability_tags(loadout))
	if loadout != null:
		effects.append_array(loadout.effects)
	effects.append_array(_get_start_ability_passive_effects(loadout, gear))
	return effects


## Der Aufbau des Stabs im aktiven Raster (`StaffLoadout`); ohne Stab oder Fertigkeits-Rune ein
## Fehlschlag mit RUN_NO_STAFF oder RUN_NO_SKILL_RUNE. `with_vocation`: mit den Regeln der
## Berufung am Stab (`get_staff_rune_rules`; im Kampf ja, in der gemessenen Stärke nicht, PRD
## Berufungen und Passivbaum 5.7).
func get_staff_loadout(with_vocation: bool = true) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return StaffLoadout.from_active_grid(
		save_data.holdings,
		save_data.meta_progression.staff_runes,
		save_data.item_qualities,
		game_content,
		save_data.meta_progression.corrupted_runes,
		get_staff_rune_rules() if with_vocation else null
	)


## Die Regeln der Figur am Stab und an den Runen aus den vergebenen Knoten der Berufung
## (Runenmeister, Erbe des Seelenrufers; `StaffRuneRules`); ohne Spiel keine.
func get_staff_rune_rules() -> StaffRuneRules:
	if save_data == null or game_content == null:
		return StaffRuneRules.new()
	return StaffRuneRules.from_save(save_data, game_content)


## Die Fähigkeit, mit der Lauf und Boss-Kampf beginnen: die der Fertigkeits-Rune im Stab; ohne
## Aufbau die Start-Fähigkeit.
func get_start_ability_id() -> DungeonAbility.Id:
	var loadout := get_staff_loadout() as StaffLoadout
	return loadout.get_start_ability_id() if loadout != null else DungeonAbility.BASE_ABILITY


## Das Element der Wechsel-Rune im Stab (NONE = keine oder kein Stab), für die wirksamen Tags des
## Start-Zaubers im Lauf (PRD Karten, Builds und Entwicklungen 4.2).
func get_converted_element() -> Element.Kind:
	var loadout := get_staff_loadout() as StaffLoadout
	return loadout.converted_element if loadout != null else Element.Kind.NONE


## Der gebundene Zauber des Stabs im aktiven Raster (PRD Zauber, Auslöser, Runenwörter 5.2), mit den
## Schlüsselknoten und Knoten der Berufung, die zu seinen Tags passen, ohne die Runen des Stabs;
## `null` ohne Fertigkeits-Rune im Bindungsplatz oder ohne Auslöser-Rune.
func get_bound_spell() -> BoundSpell:
	var loadout := get_staff_loadout() as StaffLoadout
	if loadout == null or not loadout.has_bound_spell() or game_content.runes.bound_spell == null:
		return null
	var ability_id := loadout.bound_skill_rune.ability_id
	var tags := _get_ability_tags(ability_id)
	var effects := PassiveAllocation.active_effects_for_tags(
		_passive_tree, get_allocated_passive_nodes(), tags
	)
	effects.append_array(AbilityStats.filter_by_tags(_get_vocation_effects(), tags))
	effects.append_array(_get_gear_effects_for(tags))
	return BoundSpell.create(
		ability_id,
		loadout.trigger_rune,
		loadout.trigger_level,
		effects,
		game_content.runes.bound_spell
	)


## Die Grenzen der Upgrades (kürzeste Abklingzeit, kleinster Schaden); `null` ohne Inhalt.
func get_upgrade_limits() -> UpgradeLimits:
	if game_content == null or game_content.dungeon == null:
		return null
	return game_content.dungeon.dungeon_config.upgrade_limits


## Darf ein Lauf oder Boss-Kampf starten? Nur mit einem Stab samt Fertigkeits-Rune im aktiven
## Raster; der Fehlschlag nennt den Grund für den Start-Knopf.
func check_run_start() -> Outcome:
	if game_content == null or game_content.staff_config == null:
		return Outcome.success()
	return get_staff_loadout()


## Alle Effekte der vergebenen Knoten des Passivbaums und der Berufung, ohne Filter nach Tags; leer
## ohne Spiel.
func get_passive_effects() -> Array[AbilityUpgradeEffect]:
	var effects := PassiveAllocation.active_effects(_passive_tree, get_allocated_passive_nodes())
	effects.append_array(_get_vocation_effects())
	return effects


## Was der Passivbaum einer Fähigkeit des Laufs gibt, die NICHT die Fertigkeit des Stabs ist (vor
## ihren Karten): die Effekte, die zu ihren Tags passen. Für die Fertigkeit des Stabs leer, sie
## bekommt ihre über `get_mastery_effects` und `get_boss_ability_effects`. `run_tags` sind die
## wirksamen Tags im Lauf (Formen mit Blitz, PRD Karten 11); -1 = die der Config.
func get_passive_effects_for(
	ability_id: DungeonAbility.Id, run_tags: int = -1
) -> Array[AbilityUpgradeEffect]:
	if save_data == null or ability_id == get_start_ability_id():
		return [] as Array[AbilityUpgradeEffect]
	var tags := _get_ability_tags(ability_id) if run_tags < 0 else run_tags
	var effects := PassiveAllocation.active_effects_for_tags(
		_passive_tree, get_allocated_passive_nodes(), tags
	)
	effects.append_array(AbilityStats.filter_by_tags(_get_vocation_effects(), tags))
	effects.append_array(_get_gear_effects_for(tags))
	return effects


## Um wie viel Prozent die vergebenen Knoten den Aufsammelradius im Lauf vergrößern.
func get_passive_pickup_radius_percent() -> float:
	if save_data == null:
		return 0.0
	return PassiveAllocation.get_pickup_radius_percent(_passive_tree, get_allocated_passive_nodes())


## Die Regeln der Figur außerhalb von Fähigkeiten (PRD Berufungen und Passivbaum 5.3) aus den
## vergebenen Knoten des Passivbaums, danach die der vergebenen Knoten der Berufung, dann die der
## Meisterschaften und Sektor-Schwellen. Dungeon und
## Boss-Kampf holen sie zu Laufbeginn; leer ohne Spiel.
func get_character_rules() -> CharacterRules:
	if save_data == null:
		return CharacterRules.create_empty()
	var rules := PassiveAllocation.collect_rules(_passive_tree, get_allocated_passive_nodes())
	rules.append_array(
		VocationAllocation.collect_rules(
			get_meta_progression().vocation, _get_vocation_catalog(), save_data.boss_records
		)
	)
	for bonus in _get_tree_combat_bonuses():
		rules.append_array(bonus.rules)
	rules.append_array(_collect_gear_affix_effects().rules)
	# Reine Lehre zählt die leeren Plätze des Stabs im aktiven Raster (ohne Stab: keine), der
	# Runenmeister die wirkenden Runen.
	var loadout := get_staff_loadout() as StaffLoadout
	if loadout == null:
		return CharacterRules.create(rules)
	return CharacterRules.create(
		rules, loadout.get_empty_support_slot_count(), loadout.get_active_runes().size()
	)


# Meisterschaften (PRD Berufungen und Passivbaum 5.4): je Thema eine Wahl, offen mit einem großen
# Knoten des Themas, Regeln in `PassiveSpecializations`.


## Die gespeicherten Meisterschaften (Thema -> Meisterschaft), auch ruhende; leer ohne Spiel.
func get_passive_specialization_choices() -> Dictionary[String, String]:
	return get_meta_progression().passive_specializations.duplicate()


## Die Themen, in denen gerade eine Meisterschaft wählbar ist (ein großer Knoten vergeben).
func get_open_specialization_theme_ids() -> Array[StringName]:
	return PassiveSpecializations.get_open_theme_ids(
		game_content.passive_tree, get_allocated_passive_nodes()
	)


## Wählt eine Meisterschaft eines offenen Themas (`PassiveSpecializations.plan_choose`), kostenlos.
## Speichert.
func choose_passive_specialization(theme_id: StringName, option_id: StringName) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var plan := PassiveSpecializations.plan_choose(
		game_content.passive_tree,
		get_allocated_passive_nodes(),
		get_meta_progression().passive_specializations,
		theme_id,
		option_id
	)
	if not plan.is_ok:
		return plan
	_commit(
		save_data.with_meta_progression(
			save_data.meta_progression.with_passive_specializations(
				(plan as PassiveSpecializationPlan).choices_after
			)
		)
	)
	return plan


# Berufungen (PRD Berufungen und Passivbaum 4.1): Punkte aus den geschafften Boss-Stufen, Regeln in
# `VocationAllocation`. Gelesen wird immer die gekürzte Vergabe (`get_allocated_vocation_nodes`).


## Sind die Berufungen freigeschaltet (erster Sieg über den Deathknight)? false ohne Spiel.
func is_vocation_unlocked() -> bool:
	if save_data == null:
		return false
	return VocationAllocation.is_unlocked(save_data.boss_records, _get_vocation_catalog())


## Die gewählte Berufung, oder null (keine gewählt, ohne Spiel).
func get_vocation() -> VocationDef:
	if save_data == null:
		return null
	return VocationAllocation.find_vocation(
		get_meta_progression().vocation, _get_vocation_catalog()
	)


## Die vergebenen Knoten der Berufung, die zählen (gekürzt auf die Punkte), in der Reihenfolge der
## Vergabe.
func get_allocated_vocation_nodes() -> PackedStringArray:
	if save_data == null:
		return PackedStringArray()
	return VocationAllocation.get_allocated(
		get_meta_progression().vocation, _get_vocation_catalog(), save_data.boss_records
	)


## Freie Berufungspunkte (0 ohne Spiel oder ohne Freischaltung).
func get_available_vocation_points() -> int:
	if save_data == null:
		return 0
	return VocationAllocation.get_available_points(
		get_meta_progression().vocation, _get_vocation_catalog(), save_data.boss_records
	)


## Die erste Wahl einer Berufung (kostenlos, `VocationAllocation.plan_choose`). Speichert.
func choose_vocation(vocation_id: StringName) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_vocation_plan(
		VocationAllocation.plan_choose(
			get_meta_progression().vocation,
			_get_vocation_catalog(),
			save_data.boss_records,
			vocation_id
		)
	)


## Vergibt einen Knoten der Berufung (`VocationAllocation.plan_allocate`). Speichert.
func allocate_vocation_node(node_id: StringName) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_vocation_plan(
		VocationAllocation.plan_allocate(
			get_meta_progression().vocation,
			_get_vocation_catalog(),
			save_data.boss_records,
			node_id
		)
	)


## Nimmt einen Knoten der Berufung kostenlos zurück (`VocationAllocation.plan_refund`). Speichert.
func refund_vocation_node(node_id: StringName) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	return _commit_vocation_plan(
		VocationAllocation.plan_refund(
			get_meta_progression().vocation,
			_get_vocation_catalog(),
			save_data.boss_records,
			node_id
		)
	)


## Wechselt die Berufung gegen Schwarzglut aus Taschen und Lager; die Punkte bleiben, die Vergabe
## ist leer (`VocationAllocation.plan_change`). Speichert.
func change_vocation(vocation_id: StringName) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var ember_id := game_content.runes.black_ember.item_id
	return _commit_vocation_plan(
		VocationAllocation.plan_change(
			get_meta_progression().vocation,
			_get_vocation_catalog(),
			save_data.boss_records,
			vocation_id,
			save_data.holdings.count_of(ember_id)
		)
	)


## Dev (Berufungs-Fenster, Debug-Build): der erste Sieg über den Boss der Freischaltung, als echter
## Sieg ohne Bestzeit in seinem Rekord (`VocationDebug`). Ist schon frei: nichts. Speichert.
func debug_unlock_vocation() -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	if is_vocation_unlocked():
		return Outcome.success()
	var boss_id := _get_vocation_catalog().unlock_boss_id
	_commit(
		save_data.with_boss_records(
			VocationDebug.with_cleared_tier(save_data.boss_records, boss_id, 1)
		)
	)
	return Outcome.success()


## Dev: der Sieg, der den nächsten Berufungspunkt gibt (`VocationNextPoint`, auch bei einem noch
## gesperrten Boss), als echter Sieg ohne Bestzeit. Fehlschlag VOCATION_DEBUG_NO_POINT_LEFT, wenn
## alle vergebbaren Punkte verdient sind. Speichert.
func debug_add_vocation_point() -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var next_point := VocationNextPoint.find(
		save_data.boss_records,
		game_content.boss_encounters,
		_get_vocation_catalog(),
		get_open_boss_ids()
	)
	if next_point == null:
		return Outcome.failure(
			ErrorCodes.VOCATION_DEBUG_NO_POINT_LEFT, "Alle Berufungspunkte sind schon verdient."
		)
	_commit(
		save_data.with_boss_records(
			VocationDebug.with_cleared_tier(
				save_data.boss_records, next_point.boss_id, next_point.tier
			)
		)
	)
	return Outcome.success()


func _get_vocation_catalog() -> VocationCatalog:
	return game_content.meta_progression.vocations


## Übernimmt den Plan: Schwarzglut aus dem Besitz, der neue Stand der Berufung, ein Speichern.
func _commit_vocation_plan(plan: Outcome) -> Outcome:
	if not plan.is_ok:
		return plan
	var vocation_plan := plan as VocationPlan
	var holdings := save_data.holdings
	if vocation_plan.black_ember_cost > 0:
		holdings = holdings.with_taken(
			game_content.runes.black_ember.item_id, vocation_plan.black_ember_cost, game_content
		)
	# Ohne Fünften Platz oder Gebändigte Glut kommen Runen aus Plätzen zurück, die es nicht mehr gibt.
	_commit(
		StaffRuneCleanup.clean(
			save_data.with_holdings(holdings).with_meta_progression(
				save_data.meta_progression.with_vocation(vocation_plan.vocation_after)
			),
			game_content
		)
	)
	return plan


## Die Effekte des Passivbaums, der Berufung und der Affixe der Ausrüstung für die Fertigkeit des
## Stabs (nur was zu ihren Tags passt). Die Unikate stehen schon vor den Runen
## (`get_boss_ability_effects`).
func _get_start_ability_passive_effects(
	loadout: StaffLoadout, gear: GearAffixEffects
) -> Array[AbilityUpgradeEffect]:
	var tags := _get_start_ability_tags(loadout)
	var effects := PassiveAllocation.active_effects_for_tags(
		_passive_tree, get_allocated_passive_nodes(), tags
	)
	effects.append_array(AbilityStats.filter_by_tags(_get_vocation_effects(), tags))
	effects.append_array(gear.get_affix_effects_for(tags))
	return effects


## Die Effekte der Unikate und Effekt-Affixe der Ausrüstung, die auf die Fertigkeit des Stabs wirken
## (für „Schaden pro Treffer“, Daniel 08.12.); leer ohne Spiel.
func get_start_ability_gear_effects() -> Array[AbilityUpgradeEffect]:
	if save_data == null:
		return [] as Array[AbilityUpgradeEffect]
	var tags := _get_start_ability_tags(get_staff_loadout() as StaffLoadout)
	var gear := _collect_gear_affix_effects()
	var effects := gear.get_unique_effects_for(tags)
	effects.append_array(gear.get_affix_effects_for(tags))
	return effects


## Die Effekte von Berufung, Meisterschaften und Sektor-Schwellen, die auf die Fertigkeit des Stabs
## wirken (für „Schaden pro Treffer“); leer ohne Spiel.
func get_start_ability_vocation_effects() -> Array[AbilityUpgradeEffect]:
	if save_data == null:
		return [] as Array[AbilityUpgradeEffect]
	var tags := _get_start_ability_tags(get_staff_loadout() as StaffLoadout)
	return AbilityStats.filter_by_tags(_get_vocation_effects(), tags)


## Die Tags der Fertigkeit des Stabs (eine Wechsel-Rune im `loadout` tauscht ihr Element-Tag); ohne
## Aufbau (`null`) die der Start-Fähigkeit.
func _get_start_ability_tags(loadout: StaffLoadout) -> int:
	if loadout == null:
		return _get_ability_tags(DungeonAbility.BASE_ABILITY)
	return loadout.get_skill_tags(_get_ability_tags(loadout.get_start_ability_id()))


## Die Effekt-Affixe der Ausrüstung im aktiven Raster, die zu einem Zauber mit diesen Tags passen
## (PRD Item-Affixe 4.9: Ein Affix verstärkt nur, was er nennt).
func _get_gear_effects_for(tags: int) -> Array[AbilityUpgradeEffect]:
	return _collect_gear_affix_effects().get_effects_for(tags)


## Die Unikate im aktiven Raster, je eines einmal (PRD Boss-Ressourcen und Unikate 5.1); leer ohne
## Spiel.
func get_active_unique_items() -> Array[GridEquipmentItemDef]:
	return _collect_gear_affix_effects().unique_items


## Die Warnungen vor einem Lauf oder Boss-Kampf, je Unikat im aktiven Raster eine („Unikat: Du
## brennst“, PRD 5.1); leer ohne Spiel oder ohne Unikat.
func get_unique_run_warnings() -> Array[String]:
	var warnings: Array[String] = []
	if (
		not has_game()
		or game_content.gear_affixes == null
		or game_content.gear_affixes.unique == null
	):
		return warnings
	var format := game_content.gear_affixes.unique.run_warning_format
	for equipment in get_active_unique_items():
		warnings.append(format.format({"warning": equipment.unique.run_warning_text}))
	return warnings


## Die Effekt- und Regel-Affixe der Stücke im aktiven Raster als Zeilen, je Affix summiert und mal
## Qualität, wie sie wirken („+12 % Frostschaden“, „+1 Geschoss“). Für „Weitere Boni“ im
## Charakter-Fenster (PRD Item-Affixe 7). Leer ohne Spiel oder ohne solche Affixe.
func get_gear_bonus_lines() -> Array[String]:
	var lines: Array[String] = []
	if not has_game() or game_content.gear_affixes == null:
		return lines
	var config := game_content.gear_affixes
	var totals := _collect_gear_affix_effects().totals
	for affix_id in totals:
		lines.append(
			GearAffixLines.describe_value(config.get_affix(affix_id), totals[affix_id], config)
		)
	return lines


func _collect_gear_affix_effects() -> GearAffixEffects:
	if save_data == null:
		return GearAffixEffects.new()
	return GearAffixEffects.collect(
		save_data.active_grid,
		save_data.meta_progression.gear,
		save_data.item_qualities,
		game_content
	)


func _get_ability_tags(ability_id: DungeonAbility.Id) -> int:
	if game_content == null or game_content.dungeon == null:
		return AbilityStats.ALL_TAGS
	return game_content.dungeon.abilities.get_ability_tags().get(ability_id, AbilityStats.ALL_TAGS)


## Die gewählten Talent-Knoten dieser Fähigkeit (für die Spielerstärke); leer ohne Baum oder ohne
## Spiel.
func get_mastery_nodes(ability_id: StringName) -> Array[MasteryNodeDef]:
	var tree := game_content.mastery.get_tree(ability_id) if game_content != null else null
	if tree == null:
		return [] as Array[MasteryNodeDef]
	return MasteryCalc.chosen_nodes(get_mastery_progress(ability_id), tree)


## Die IDs der gewählten Talent-Knoten aller Bäume (für die Meisterkarten im Level-up-Pool). Ohne
## Spiel leer.
func get_chosen_mastery_node_ids() -> Array[StringName]:
	var node_ids: Array[StringName] = []
	if game_content == null:
		return node_ids
	for tree in game_content.mastery.trees:
		node_ids.append_array(
			MasteryCalc.chosen_node_ids(get_mastery_progress(tree.ability_id), tree)
		)
	return node_ids


## Bucht das Ergebnis eines Dungeon-Laufs auf die Stufe: Sie ist die zuletzt gewählte, und war der
## Lauf geschafft, hebt sie die höchste geschaffte Stufe an (`DungeonProgress.apply_run_result`).
## Speichert (Laufende). Der Aufrufer gibt den Dungeon mit.
func record_dungeon_result(dungeon: DungeonDef, tier: int, is_cleared: bool) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	_commit(
		save_data.with_dungeon_progress(
			DungeonProgress.apply_run_result(save_data.dungeon_progress, dungeon, tier, is_cleared)
		)
	)
	return Outcome.success()


## Bucht das Ergebnis eines beendeten Boss-Kampfes (`reportBossEncounterResult` in TheIdle): einen
## Versuch, bei einem Sieg zusätzlich einen Sieg, in `boss_records` des Bosses, und speichert. Ein
## Boss, der in den Inhalten nicht vorkommt (`GameContent.boss_encounters`), wird abgelehnt. Der
## Schaden und Spielzeit des Kampfes kommen getrennt über `record_combat_totals`. Bei einem Sieg
## gelten Kampfdauer, Zeitpunkt (Unix-Sekunden) und Spielversion als Bestzeit, wenn sie die alte
## unterbieten; der Aufrufer gibt sie mit, `GameState` kennt keine Uhr.
func record_boss_result(
	boss_id: String,
	is_victory: bool,
	fight_time_ms: int,
	finished_at_unix: int,
	game_version: String,
	tier: int = 1
) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var encounter := game_content.get_boss_encounter(boss_id)
	if encounter == null:
		return Outcome.failure(
			ErrorCodes.BOSS_RESULT_UNKNOWN_BOSS,
			"Dieser Boss ist unbekannt, sein Ergebnis wird nicht gebucht."
		)
	if tier < 1 or tier > _get_boss_tier_count(encounter):
		return Outcome.failure(
			ErrorCodes.BOSS_RESULT_INVALID_TIER,
			"Diese Stufe hat der Boss nicht (Stufe %d), das Ergebnis wird nicht gebucht." % tier
		)

	_commit(
		save_data.with_boss_records(
			BossRecord.add_result_to_records(
				save_data.boss_records,
				boss_id,
				is_victory,
				fight_time_ms,
				finished_at_unix,
				game_version,
				tier
			)
		)
	)
	return Outcome.success()


## Die Bosse, die der Spieler betreten darf (für „Nächster Punkt“ der Berufungen). Heute alle der
## Inhalte: Eine Boss-Sperre gibt es noch nicht (PRD Freischaltungen 6.1); kommt sie, gehört ihre
## Prüfung hierher. Leer ohne Inhalte.
func get_open_boss_ids() -> PackedStringArray:
	var boss_ids := PackedStringArray()
	if game_content == null:
		return boss_ids
	for encounter in game_content.boss_encounters:
		if encounter != null:
			boss_ids.append(encounter.boss_id)
	return boss_ids


## Die höchste erreichbare Stufe dieses Bosses (1 + Zahl der Bedingungen): Nach dem ersten Sieg sind
## alle Bedingungen frei und damit die letzte Stufe (PRD Boss-Bedingungen 8); vorher, ohne Spiel
## oder für einen unbekannten Boss 1.
func get_highest_unlocked_boss_tier(boss_id: String) -> int:
	var encounter := game_content.get_boss_encounter(boss_id) if game_content != null else null
	if encounter == null or encounter.tiers == null or save_data == null:
		return 1
	var record: BossRecord = save_data.boss_records.get(boss_id, BossRecord.create_empty())
	return encounter.tiers.get_tier_count() if BossConditionSet.is_unlocked(record) else 1


static func _get_boss_tier_count(encounter: BossEncounterConfig) -> int:
	return 1 if encounter.tiers == null else encounter.tiers.get_tier_count()


## Legt die in einem Dungeon-Lauf eingesammelten Gegner-Drops (und das Material eines Boss-Siegs)
## als Stapel in passende Taschen und ins Lager und speichert (am Laufende). Was keinen Platz mehr
## findet, verfällt und kommt als Signal `dungeon_loot_lost`. Ein Lauf ohne Beute ändert nichts und
## speichert nichts.
func collect_dungeon_loot(loot: Dictionary[String, int]) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	if not DungeonLoot.has_dungeon_loot(loot):
		return Outcome.success()

	var materials: Dictionary[String, int] = {}
	var consumables := ConsumableStock.split_off(loot, game_content.consumables, materials)
	var found_relics := RelicGrant.split_off(materials, game_content.relics, relic_rng)
	if not found_relics.is_empty():
		_commit_relic_grant(
			RelicGrant.grant(save_data.holdings, get_relics(), found_relics, game_content)
		)
	var lost: Dictionary[String, int] = {}
	if not consumables.is_empty():
		var stock := ConsumableStock.add(
			save_data.meta_progression.consumables, consumables, game_content.consumables
		)
		var meta := save_data.meta_progression.with_consumables(stock.stock)
		_commit(save_data.with_meta_progression(meta))
		lost.merge(stock.lost)
		consumables_changed.emit()
	if DungeonLoot.has_dungeon_loot(materials):
		var booking := DungeonLoot.apply_dungeon_loot(save_data.holdings, materials, game_content)
		_commit(save_data.with_holdings(booking.holdings))
		lost.merge(booking.lost_quantities)
	if not lost.is_empty():
		dungeon_loot_lost.emit(lost)
	return Outcome.success()


## Legt die in einem Dungeon-Lauf eingesammelte Ausrüstung ins Lager, mit Qualität,
## Kunstwerk-Effekt und gewürfelten Werten, und speichert (am Laufende; PRD Item-Affixe 4.6). Was
## keinen Platz findet, wartet im Spielstand und wird beim nächsten Mal zuerst abgelegt; nichts geht
## verloren. Ohne Funde und ohne Wartendes ändert sich nichts.
func collect_dungeon_gear(gear: Array[GearDrop]) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	if gear.is_empty() and save_data.meta_progression.gear.pending.is_empty():
		return Outcome.success()
	_commit(GearGrant.grant(save_data, gear, game_content).save_data)
	return Outcome.success()


## Legt die wartende Ausrüstung ins Lager, so weit Platz ist (PRD Item-Affixe 4.6). Erfolg, wenn
## mindestens ein Stück abgelegt wurde; sonst GRID_NO_SPACE.
func place_pending_gear() -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var placement := GearGrant.grant(save_data, [] as Array[GearDrop], game_content)
	if placement.placed.is_empty():
		return Outcome.failure(ErrorCodes.GRID_NO_SPACE, "Im Lager ist kein Platz.")
	_commit(placement.save_data)
	return Outcome.success()


## Wie viele der sicheren Start-Teile die Figur noch bekommt (PRD Item-Affixe 4.6).
func get_owed_starter_piece_count() -> int:
	if not has_game() or game_content.gear_affixes == null:
		return 0
	var granted := save_data.meta_progression.gear.starter_granted
	return maxi(game_content.gear_affixes.starter_pieces.size() - granted, 0)


## Speichert die Zähler des Pech-Ausgleichs nach einem Dungeon-Lauf (PRD_Beute_Fortschrittskette 5):
## nur die der Regeln mit `persistent` (`PityState.get_persistent_misses`).
func record_loot_pity(pity_misses: Dictionary[String, int]) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	_commit(save_data.with_meta_progression(save_data.meta_progression.with_loot_pity(pity_misses)))
	return Outcome.success()


## Dev (PRD Boss-Ressourcen und Unikate 7): setzt den Zähler des Pech-Ausgleichs `rule_key` auf
## `misses` Fehlversuche (mindestens 0) und speichert; die übrigen Zähler bleiben. Ein Schlüssel
## ohne Regel: LOOT_UNKNOWN_PITY_KEY.
func debug_set_loot_pity(rule_key: String, misses: int) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	var rules := game_content.dungeon.pity_rules if game_content.dungeon != null else null
	if rules == null or rules.find_rule(rule_key) == null:
		return Outcome.failure(
			ErrorCodes.LOOT_UNKNOWN_PITY_KEY, "Pech-Ausgleich %s gibt es nicht." % rule_key
		)
	var pity_misses := save_data.meta_progression.loot_pity.duplicate()
	pity_misses[rule_key] = maxi(misses, 0)
	return record_loot_pity(pity_misses)


## Zählt einen gebuchten Dungeon-Lauf, seine Schatz-Goblins und seine Meilenstein-Zähler in die
## Account-Stats und speichert (PRD_Beute_Fortschrittskette 7.5; die Zahl der Läufe braucht „der
## erste Goblin im n-ten Lauf“; die Meilensteine schalten Wegmarken-Optionen frei).
func record_dungeon_run(
	run_goblins: TreasureGoblinStats, run_milestones: MilestoneStats = null
) -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard
	_commit(
		save_data.with_account_stats(
			AccountStats.add_dungeon_run(save_data.account_stats, run_goblins, run_milestones)
		)
	)
	return Outcome.success()


## Das erste Verbrauchsgut (PRD_Verbrauchsgueter_Verbannen 9): Steht eins in der gebuchten Beute und
## wurde noch nie eins gefunden, merkt sich der Spielstand das. Gibt dann den Text des
## Einmal-Hinweises zurück, sonst einen leeren Text (auch ohne Spiel).
func note_first_consumable(loot: Dictionary[String, int]) -> String:
	if not has_game() or save_data.meta_progression.first_consumable_found:
		return ""
	var remaining: Dictionary[String, int] = {}
	if ConsumableStock.split_off(loot, game_content.consumables, remaining).is_empty():
		return ""
	var meta := save_data.meta_progression.with_first_consumable_found()
	_commit(save_data.with_meta_progression(meta))
	return game_content.consumables.first_found_hint_text


## Der Bestand an Verbrauchsgütern (ID -> Anzahl; ohne Spiel leer). Eine Kopie.
func get_consumable_stock() -> Dictionary[String, int]:
	if not has_game():
		return {}
	return save_data.meta_progression.consumables.duplicate()


## Verbraucht die eingesetzten Verbrauchsgüter beim Start eines Laufs (PRD_Verbrauchsgueter_
## Verbannen 7): begrenzt auf Bestand und `max_per_run`, nie unter 0. Gibt die tatsächlich
## verbrauchten zurück (für `RunModifiersBuilder`); ohne Spiel keine.
func consume_for_run(wanted: Dictionary[String, int]) -> Dictionary[String, int]:
	if not has_game():
		return {}
	var meta := save_data.meta_progression
	var used := RunModifiersBuilder.clamp_to_stock(
		wanted, meta.consumables, game_content.consumables
	)
	if used.is_empty():
		return used
	var remaining := ConsumableStock.take(meta.consumables, used)
	_commit(save_data.with_meta_progression(meta.with_consumables(remaining)))
	consumables_changed.emit()
	return used


## Dev-Werkzeug (nur Debug-Build): von jedem Verbrauchsgut `amount` dazu, oder mit 0 alles leeren.
func give_dev_consumables(amount: int) -> void:
	if not has_game() or not OS.is_debug_build():
		return
	var stock: Dictionary[String, int] = {}
	if amount > 0:
		var gains: Dictionary[String, int] = {}
		for consumable in game_content.consumables.consumables:
			gains[consumable.id] = amount
		stock = (
			ConsumableStock
			. add(save_data.meta_progression.consumables, gains, game_content.consumables)
			. stock
		)
	_commit(save_data.with_meta_progression(save_data.meta_progression.with_consumables(stock)))
	consumables_changed.emit()


## Das erste Eisenerz (PRD_Beute_Fortschrittskette 6): Steht das Item der `LootFeedbackConfig` in
## der gebuchten Beute und wurde es noch nie gefunden, merkt sich der Spielstand das. Gibt dann den
## Text des Einmal-Hinweises zurück, sonst einen leeren Text (auch ohne Spiel).
func note_first_iron(loot: Dictionary[String, int]) -> String:
	if not has_game() or save_data.meta_progression.first_iron_found:
		return ""
	var feedback := game_content.loot_feedback
	if loot.get(feedback.first_iron_item_id, 0) <= 0:
		return ""
	_commit(save_data.with_meta_progression(save_data.meta_progression.with_first_iron_found()))
	return feedback.first_iron_hint_text


## Setzt den Spielfortschritt zurück (Profil-Button): ein neuer Charakter mit den Starter-Items,
## ohne Ausnahme (Daniel, 30.11.2026: auch Talentbäume und Statistik); Level und Passivbaum nach
## ihrer Config (`MetaProgressionReset.on_hard_reset`, jetzt ebenfalls leer).
func reset_progress() -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	var reset_save := SaveData.create_new(game_content).with_meta_progression(
		MetaProgressionReset.on_hard_reset(
			save_data.meta_progression, game_content.meta_progression.reset
		)
	)
	_adopt(StaffStarter.ensure(reset_save, game_content))
	_request_save()
	return Outcome.success()


## Neustart von ganz vorne (Profil-Button): alles wie bei einem neuen Charakter, auch Level,
## Passivbaum, Talente, Freischaltungen und Boss-Stufen. Nur die Statistik bleibt: Account-Stats
## (Spielzeit, Schaden, Kills) und je Boss Versuche, Siege und Bestzeit.
func restart_keeping_records() -> Outcome:
	var guard := _require_game()
	if not guard.is_ok:
		return guard

	_adopt(save_data.restarted_keeping_records(game_content))
	_request_save()
	return Outcome.success()


## Meldet jedes Problem des Inhalts laut (`push_error`) und gibt ihre Zahl zurück. Das Gegenstück zu
## den `validate*`-Aufrufen in `main.tsx`, hier beim Start im Debug-Build.
func report_content_problems(content: GameContent) -> int:
	var problems := content.validate()
	for problem in problems:
		push_error("GameContent ungültig: %s" % problem)
	return problems.size()


# Innere Hilfen


func _require_game() -> Outcome:
	if not has_game():
		return Outcome.failure(ErrorCodes.GAME_STATE_NOT_LOADED, "Es ist kein Spielstand geladen.")
	return Outcome.success()


func _crafting_state() -> CraftingState:
	return CraftingState.create(
		save_data.holdings,
		save_data.account_stats,
		save_data.item_qualities,
		save_data.item_artwork_effects,
		save_data.meta_progression.frame_types,
		save_data.dungeon_progress,
		save_data.boss_records
	)


func _with_debug_quality(
	item_qualities: Dictionary[String, int], instance_id: String, quality: ItemQuality.Tier
) -> Dictionary[String, int]:
	var qualities: Dictionary[String, int] = item_qualities.duplicate()
	if quality != ItemQuality.Tier.NORMAL:
		qualities[instance_id] = quality
	return qualities


func _with_debug_effect(
	item_artwork_effects: Dictionary[String, String], instance_id: String, effect_id: String
) -> Dictionary[String, String]:
	var effects: Dictionary[String, String] = item_artwork_effects.duplicate()
	if not effect_id.is_empty():
		effects[instance_id] = effect_id
	return effects


## Der Besitz, mit dem die Werkbank prüft und plant: der echte, mit dem Dev-Werkzeug „Werkbank
## kostenlos“ aufgefüllt (`DebugReforge`).
func _reforge_holdings() -> ItemHoldings:
	if debug_free_reforge:
		return DebugReforge.with_free_resources(save_data.holdings, game_content)
	return save_data.holdings


## Übernimmt einen Schritt der Werkbank (oder gibt den Fehlschlag zurück) und speichert. Die
## Endwerte melden sich immer neu: Das Stück kann im aktiven Raster liegen (PRD A2), und Affixe,
## Qualität und Effekt vergleicht `_final_stats_may_have_changed` nicht.
func _commit_reforge(plan: Outcome) -> Outcome:
	if not plan.is_ok:
		return plan
	var reforge_plan := plan as ReforgePlan
	if debug_free_reforge:
		# Dev-Werkzeug „Werkbank kostenlos“: Der Besitz bleibt, wie er war; nur ein zerfallenes
		# Stück (Übertragen) geht trotzdem, sonst bliebe es ohne seine Werte liegen.
		reforge_plan.holdings_after = save_data.holdings
		if not reforge_plan.removed_instance_id.is_empty():
			reforge_plan.holdings_after = save_data.holdings.without_instance(
				reforge_plan.removed_instance_id
			)
	_commit(ItemReforge.apply(save_data, reforge_plan))
	stats_changed.emit()
	return plan


## Übernimmt den Besitz eines gültigen Plans (oder gibt den Fehlschlag zurück) und speichert.
func _commit_transfer(plan: Outcome) -> Outcome:
	if not plan.is_ok:
		return plan
	_commit(save_data.with_holdings((plan as TransferPlan).holdings))
	return plan


## Wie `_commit_transfer` für eine Übergabe vieler Stapel (`BulkTransferPlan`).
func _commit_bulk_transfer(plan: Outcome) -> Outcome:
	if not plan.is_ok:
		return plan
	_commit(save_data.with_holdings((plan as BulkTransferPlan).holdings))
	return plan


func _commit_crafting(result: CraftResult) -> void:
	var crafted := result.state
	var updated_save_data := (
		save_data
		. with_holdings(crafted.holdings)
		. with_account_stats(crafted.account_stats)
		. with_quality_data(crafted.item_qualities, crafted.item_artwork_effects)
	)
	if crafted.frame_types != save_data.meta_progression.frame_types:
		updated_save_data = updated_save_data.with_meta_progression(
			updated_save_data.meta_progression.with_frame_types(crafted.frame_types)
		)
	_replace_save_data(updated_save_data)
	_add_events(result.events)
	_request_save()


## Die Meta-Progression mit `kills` Kills mehr (`AccountKillTracker`); ohne Kills derselbe Stand.
func _meta_with_kills(kills: int) -> MetaProgressionState:
	if kills <= 0:
		return save_data.meta_progression
	return save_data.meta_progression.with_kill_count(
		AccountKillTracker.add_kills(save_data.meta_progression.total_kill_count, kills)
	)


func _commit_passive_plan(plan: Outcome) -> Outcome:
	if not plan.is_ok:
		return plan
	var allocated := (plan as PassiveAllocationPlan).allocated_ids
	_commit(
		save_data.with_meta_progression(save_data.meta_progression.with_passive_nodes(allocated))
	)
	return Outcome.success()


## Die flachen Boni der vergebenen Knoten des Passivbaums, mit `with_vocation` auch die der
## Berufung (PRD Berufungen und Passivbaum 5.7: im Kampf ja, in der gemessenen Stärke nicht).
func _compute_meta_bonus(with_vocation: bool = true) -> StatBlock:
	var bonus := PassiveAllocation.compute_bonus(_passive_tree, get_allocated_passive_nodes())
	return _add_vocation_stats(bonus, false) if with_vocation else bonus


## Die Prozent-Werte der Endwerte: die Schlüsselknoten des Passivbaums (mit `with_vocation` auch
## die Berufung) und der Lebenspreis des Stabs im aktiven Raster (Stabeigenschaft Blutpakt).
func _compute_percent_bonus(with_vocation: bool = true) -> StatBlock:
	var passive_percent := PassiveAllocation.compute_percent_bonus(
		_passive_tree, get_allocated_passive_nodes()
	)
	if with_vocation:
		passive_percent = _add_vocation_stats(passive_percent, true)
	var loadout := get_staff_loadout(with_vocation) as StaffLoadout
	return loadout.with_percent_stats(passive_percent) if loadout != null else passive_percent


## `block` plus die flachen (`percent` false) oder Prozent-Werte von allem, was nur im Kampf zählt
## (`_get_combat_only_bonuses`).
func _add_vocation_stats(block: StatBlock, percent: bool) -> StatBlock:
	var vocation := VocationAllocation.sum_stats(_get_combat_only_bonuses(), percent)
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		vocation.set_value(stat_key, vocation.get_value(stat_key) + block.get_value(stat_key))
	return vocation


## Was die vergebenen Knoten der Berufung geben (leer ohne Spiel).
func _get_vocation_bonuses() -> Array[PassiveNodeBonus]:
	if save_data == null:
		return [] as Array[PassiveNodeBonus]
	return VocationAllocation.collect_bonuses(
		get_meta_progression().vocation, _get_vocation_catalog(), save_data.boss_records
	)


## Was nur im Kampf zählt, nicht in der gemessenen Stärke (PRD Berufungen und Passivbaum 5.7): die
## vergebenen Knoten der Berufung, die wirkenden Meisterschaften und die erreichten
## Sektor-Schwellen.
func _get_combat_only_bonuses() -> Array[PassiveNodeBonus]:
	var bonuses := _get_vocation_bonuses()
	bonuses.append_array(_get_tree_combat_bonuses())
	return bonuses


## Die wirkenden Meisterschaften und erreichten Sektor-Schwellen (leer ohne Spiel).
func _get_tree_combat_bonuses() -> Array[PassiveNodeBonus]:
	if save_data == null:
		return [] as Array[PassiveNodeBonus]
	var config := game_content.passive_tree
	var bonuses := PassiveSpecializations.collect_bonuses(
		config, get_allocated_passive_nodes(), get_meta_progression().passive_specializations
	)
	bonuses.append_array(
		PassiveZoneThresholds.collect_bonuses(config, get_allocated_passive_node_list())
	)
	return bonuses


## Die Effekte von allem, was nur im Kampf zählt (Berufung, Meisterschaften, Sektor-Schwellen;
## ohne Filter nach Tags).
func _get_vocation_effects() -> Array[AbilityUpgradeEffect]:
	var effects: Array[AbilityUpgradeEffect] = []
	for bonus in _get_combat_only_bonuses():
		effects.append_array(bonus.effects)
	return effects


func _commit(updated_save_data: SaveData) -> void:
	_replace_save_data(updated_save_data)
	_request_save()


## Das Spiel läuft mit diesem Stand (geladen, neu angefangen oder zurückgesetzt): Alles wird
## gemeldet, damit sich eine Ansicht komplett neu füllt.
func _adopt(adopted_save_data: SaveData) -> void:
	save_data = FoundItems.record(adopted_save_data.with_growth(game_content), game_content)
	var discovery := _discover_rune_words(save_data)
	save_data = discovery.save_data
	load_failure = null
	if not events.is_empty():
		events = []
		events_cleared.emit()
	_set_load_state(LoadState.LOADED)
	inventory_changed.emit()
	grid_changed.emit()
	account_stats_changed.emit()
	boss_records_changed.emit()
	dungeon_progress_changed.emit()
	mastery_changed.emit()
	meta_progression_changed.emit()
	gold_changed.emit()
	stats_changed.emit()
	if not discovery.new_word_ids.is_empty():
		rune_words_discovered.emit(discovery.new_word_ids)


func _set_load_state(new_state: LoadState) -> void:
	if load_state == new_state:
		return
	load_state = new_state
	_pending_affix_choice = null
	load_state_changed.emit(new_state)


## Ersetzt den Stand und meldet, was sich geändert hat (Vergleich der Teile). Die Endwerte hängen
## am aktiven Raster, am Passivbaum und an den Runen im Stab.
func _replace_save_data(updated_save_data: SaveData) -> void:
	var previous := save_data
	updated_save_data = updated_save_data.with_growth(game_content)
	# Auch ein Unikat, das im vollen Lager wartet, gilt als gefunden (`gear.pending`).
	var gear_changed := previous.meta_progression.gear != updated_save_data.meta_progression.gear
	if previous.holdings != updated_save_data.holdings or gear_changed:
		updated_save_data = FoundItems.record(updated_save_data, game_content)
	var new_word_ids: Array[StringName] = []
	if _may_form_rune_words(previous, updated_save_data):
		var discovery := _discover_rune_words(updated_save_data)
		updated_save_data = discovery.save_data
		new_word_ids = discovery.new_word_ids
	save_data = updated_save_data

	if previous.holdings != updated_save_data.holdings:
		grid_changed.emit()
		if previous.holdings.get_quantities() != updated_save_data.holdings.get_quantities():
			inventory_changed.emit()
	if previous.account_stats != updated_save_data.account_stats:
		account_stats_changed.emit()
	if previous.boss_records != updated_save_data.boss_records:
		boss_records_changed.emit()
	if previous.dungeon_progress != updated_save_data.dungeon_progress:
		dungeon_progress_changed.emit()
	if previous.ability_mastery != updated_save_data.ability_mastery:
		mastery_changed.emit()
	if previous.meta_progression != updated_save_data.meta_progression:
		meta_progression_changed.emit()
		if previous.meta_progression.relics != updated_save_data.meta_progression.relics:
			relics_changed.emit()
		var gold_before := previous.meta_progression.economy.gold_amount
		if gold_before != updated_save_data.meta_progression.economy.gold_amount:
			gold_changed.emit()
	if _final_stats_may_have_changed(previous, updated_save_data):
		stats_changed.emit()
	if not new_word_ids.is_empty():
		rune_words_discovered.emit(new_word_ids)


## Kann seit `previous` ein Runenwort entstanden sein? Nur, wenn sich Runen in Stäben, die Stäbe
## selbst (Besitz) oder die Berufung (mehr Plätze des Runenmeisters) geändert haben.
func _may_form_rune_words(previous: SaveData, current: SaveData) -> bool:
	return (
		previous.meta_progression.staff_runes != current.meta_progression.staff_runes
		or previous.holdings != current.holdings
		or previous.meta_progression.vocation != current.meta_progression.vocation
	)


## Merkt die Runenwörter, die in einem Stab stehen und noch unbekannt sind (PRD Zauber, Auslöser,
## Runenwörter 6.2), mit den Regeln der Figur am Stab aus diesem Stand.
func _discover_rune_words(data: SaveData) -> RuneWordDiscovery:
	return RuneWordDiscovery.record_formed(
		data, game_content, StaffRuneRules.from_save(data, game_content)
	)


## Die Endwerte hängen am aktiven Raster (das Lager zählt nicht), an Passivbaum und Berufung und
## an den Runen im Stab.
func _final_stats_may_have_changed(previous: SaveData, current: SaveData) -> bool:
	if previous.active_grid != current.active_grid:
		return true
	if previous.holdings.growth.active_rows != current.holdings.growth.active_rows:
		return true
	# Dazu die Knoten der Berufung (PRD Berufungen und Passivbaum 4.2–4.4), gekürzt nach den Stufen.
	if (
		previous.meta_progression.passive_node_ids != current.meta_progression.passive_node_ids
		or _get_vocation_key(previous) != _get_vocation_key(current)
		or (
			previous.meta_progression.passive_specializations
			!= current.meta_progression.passive_specializations
		)
	):
		return true
	# Die Runen im Stab ändern, wie die Fertigkeit wirkt (PRD Stäbe/Runen/Passivbaum 5.6).
	if previous.meta_progression.staff_runes != current.meta_progression.staff_runes:
		return true
	return false


## Die gewählte Berufung und ihre wirksamen Knoten dieses Spielstands als Text (zum Vergleichen).
func _get_vocation_key(data: SaveData) -> String:
	var state := data.meta_progression.vocation
	var nodes := VocationAllocation.get_allocated(state, _get_vocation_catalog(), data.boss_records)
	return "%s:%s" % [state.vocation_id, ",".join(nodes)]


## Hängt neue Ereignisse vorn an (neueste zuerst) und kappt die Liste auf `MAX_KEPT_EVENTS`.
func _add_events(new_events: Array[GameEvent]) -> void:
	if new_events.is_empty():
		return
	var kept_events: Array[GameEvent] = []
	kept_events.append_array(new_events)
	kept_events.append_array(events)
	if kept_events.size() > MAX_KEPT_EVENTS:
		kept_events.resize(MAX_KEPT_EVENTS)
	events = kept_events
	events_added.emit(new_events)


func _request_save() -> void:
	_save_service.request_save(save_data)


## Ein gescheitertes Speichern hält das Spiel nicht an. Geloggt werden Code und Meldung des
## Repositorys (Pfad und Grund), nie Spielstandinhalte.
func _on_save_failed(code: String, message: String) -> void:
	push_error("%s: Speichern fehlgeschlagen. %s" % [code, message])
