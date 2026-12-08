class_name DungeonDevConfig
extends Resource
## Schalter nur zum lokalen Testen (`DUNGEON_DEV_CONFIG` in dungeon-dev.config.ts in TheIdle): Statt
## jedes Mal einen ganzen Lauf durchzuspielen, lässt sich so gezielt eine einzelne Fähigkeit testen.
## **Wirkt nur im Debug-Build**, nie im Export: Die Referenz mahnt "NICHT für den Release befüllt
## lassen"; hier sorgt dafür die Abfrage mit `is_debug_build` (der Aufrufer gibt
## `OS.is_debug_build()` mit, die Domain ruft `OS` nicht selbst, Regel 5 und 10).

@export_group("Testen")
## Fähigkeiten, die in JEDEM Dungeon-Lauf deaktiviert werden. Der Feuerball feuert dann nicht mehr
## automatisch und macht keinen Schaden. Feuerwelle, Flammenmantel und Meteorschauer lassen sich
## nicht mehr freischalten: Ihre Freischalt-Option (und beim Flammenmantel "größerer Radius")
## verschwindet aus der Level-up-Auswahl, damit beim Testen keine andere Fähigkeit die raren Slots
## wegnimmt. Leer = normales Spiel.
@export var disabled_ability_ids: Array[DungeonAbility.Id] = []
## EXP, die direkt bei Laufstart vergeben werden, über dieselbe Logik wie echte EXP-Orbs: Es lösen
## also ein oder mehrere Level-ups mit Pause und Auswahl aus, ohne einen Gegner zu töten. Praktisch
## mit `disabled_ability_ids`: Sind z. B. nur "Flammenmantel" testbar, bekommst du sofort die
## Freischalt-Option angezeigt, statt in einer Sackgasse zu stecken (kein Schaden, keine Kills,
## keine EXP). 0 = normales Spiel.
@export var starting_xp: int = 0

@export_group("Dummy-Dungeon")
## An: Im Debug-Build steht in der Dungeon-Auswahl zusätzlich ein Dummy-Dungeon (Kopie des ersten
## Dungeons), den ein besiegter Boss freischaltet (PRD_Beute_Fortschrittskette 13). Im
## Release-Build erscheint er nie.
@export var show_dummy_dungeon: bool = false
## ID des Dummy-Dungeons (sein Fortschritt steht unter dieser ID im Spielstand).
@export var dummy_dungeon_id: String = "debug_dummy"
## Name des Dummy-Dungeons in der Auswahl.
@export var dummy_dungeon_name: String = "Dummy-Dungeon (Debug)"
## Welcher Boss ihn freischaltet (`boss_roster.tres`).
@export var dummy_unlock_boss_id: String = "warlock"

@export_group("Dev-Panel (F7)")
## Überschrift des Dev-Panels.
@export var panel_title: String = "Dev: Upgrades"
## Knopf: das gewählte Upgrade geben (ohne Ziehung, mit Maximalstufe).
@export var give_button_text: String = "Geben"
## Knopf: ein Level-up auslösen.
@export var level_up_button_text: String = "Level-up auslösen"
## Schalter: nur legendäre Karten ziehen.
@export var only_legendary_text: String = "Nur Legendär ziehen"
## Knopf: Geisterbrand auslösen.
@export var ghostfire_button_text: String = "Geisterbrand auslösen"
## Knopf: sofort einen Magnet spawnen (PRD_Magnet_Pickup 5).
@export var magnet_spawn_button_text: String = "Magnet jetzt spawnen"
## Knopf: sofort die Wirkung eines Magneten auslösen (alle Beute zieht zur Figur).
@export var magnet_pull_button_text: String = "Magnet-Wirkung sofort auslösen"
## Zeile mit Pity-Zähler und Heilbudget; Platzhalter `{pity}` und `{budget}`.
@export var state_format: String = "Pity: {pity} · Heilbudget: {budget}"

@export_group("Dev-Panel: Zustände")
## Knopf: den gewählten Zustand auf alle lebenden Gegner legen (PRD Elemente und Zustände 9).
@export var condition_button_text: String = "Zustand auf alle Gegner"
## Die Zustände zur Wahl, in der Reihenfolge von `EnemyConditionDevTool.Condition` (Brand,
## Unterkühlung, Einfrieren, Schock).
@export var condition_names: Array[String] = ["Brand", "Unterkühlung", "Einfrieren", "Schock"]
## Der Brand rechnet wie nach einem Treffer über so viel Prozent des Lebens des Gegners (größer als
## 0). Beispiel: 20 = mit 5 % je Sekunde 1 % seines Lebens je Sekunde.
@export var dev_condition_burn_hit_percent: float = 20.0
## So viel Kälte bekommt jeder Gegner bei „Unterkühlung“ (größer als 0, unter 100 = noch nicht
## eingefroren).
@export var dev_condition_chill: float = 50.0

@export_group("Dev-Panel: Start-Zauber")
## Knopf: mitten im Lauf zum gewählten Start-Zauber wechseln (PRD Kettenblitz/Pulsschlag 8); die
## Auswahl nennt die Fertigkeits-Runen.
@export var start_spell_button_text: String = "Start-Zauber wechseln"
## Knopf: den gebundenen Zauber eines Boss-Stabs von Hand auslösen, an der Figur (PRD Zauber,
## Auslöser, Runenwörter 7); nur mit gebundenem Zauber und Auslöser-Rune zu sehen.
@export var bound_spell_button_text: String = "Zweitzauber auslösen"
## Knopf: alle Optionen der Wegmarken gelten als freigeschaltet (PRD Karten, Builds und
## Entwicklungen 13, Etappe A7).
@export var waypoints_unlock_button_text: String = "Alle Wegmarken freischalten"
## Knopf: springt auf das Level im Feld daneben (ohne Wahl je Level); fällige Wegmarken und ein
## Level-up folgen.
@export var set_level_button_text: String = "Level setzen"
## Knopf: Zauberrang des Start-Zaubers +1 (Entwicklung ab Rang 5, Vollendung ab Rang 10).
@export var spell_rank_button_text: String = "Zauberrang +1"
## Höchstes Level im Feld von „Level setzen“ (ab 2). Beispiel: 60.
@export var max_dev_level: int = 60

@export_group("Dev-Panel: Beute")
## Knopf: ein Schatz-Goblin sofort, an der Ecke am weitesten von der Figur.
@export var goblin_button_text: String = "Schatz-Goblin jetzt"
## Knöpfe: eine Truhe dieser Stufe neben der Figur (Reihenfolge Bronze, Silber, Gold).
@export var chest_button_texts: Array[String] = ["Truhe Bronze", "Truhe Silber", "Truhe Gold"]
## Knopf: ein gewürfeltes Ausrüstungsteil dieses Dungeons und dieser Stufe neben die Figur.
@export var gear_button_text: String = "Ausrüstung geben"
## Knopf: Eisen neben die Figur (Mengen darunter).
@export var iron_button_text: String = "Eisen geben"
## So viel Eisenerz legt „Eisen geben“ neben die Figur.
@export var dev_iron_ore: int = 20
## So viele Eisenbarren legt „Eisen geben“ neben die Figur.
@export var dev_iron_ingots: int = 10
## Knopf: alle Zähler des Pech-Ausgleichs auf 0 (wird am Laufende so gebucht).
@export var pity_reset_text: String = "Pech-Ausgleich zurücksetzen"
## Zeile mit den Zählern; Platzhalter `{counters}` (Schlüssel und Fehlversuche).
@export var loot_pity_format: String = "Pech-Ausgleich: {counters}"
## Knopf: von jedem Verbrauchsgut so viele dazu (Menge darunter).
@export var consumables_give_text: String = "Verbrauchsgüter +10"
## So viele gibt der Knopf je Verbrauchsgut.
@export var dev_consumable_amount: int = 10
## Knopf: Bestand an Verbrauchsgütern leeren.
@export var consumables_clear_text: String = "Verbrauchsgüter leeren"
## Knopf: eine Verbannung mehr in diesem Lauf.
@export var banish_give_text: String = "Verbannung +1"
## Haken: Dummy-Dungeon in der Auswahl zeigen (wirkt beim nächsten Öffnen der Auswahl).
@export var dummy_toggle_text: String = "Dummy-Dungeon zeigen"
## Knopf: Beute-Simulation, Ergebnis als Tabelle in der Konsole.
@export var simulation_button_text: String = "Beute-Simulation (Konsole)"
## So viele Kills würfelt die Simulation.
@export var simulation_kills: int = 1000
## Anteil davon, der Elites ist (0 bis 1).
@export_range(0.0, 1.0, 0.01) var simulation_elite_share: float = 0.05


## Die abgeschalteten Fähigkeiten dieses Laufs: leer außerhalb des Debug-Builds. Gibt eine Kopie
## zurück.
func get_disabled_ability_ids(is_debug_build: bool) -> Array[DungeonAbility.Id]:
	var ability_ids: Array[DungeonAbility.Id] = []
	if is_debug_build:
		ability_ids.assign(disabled_ability_ids)
	return ability_ids


## Die EXP zum Start dieses Laufs: 0 außerhalb des Debug-Builds.
func get_starting_xp(is_debug_build: bool) -> int:
	return starting_xp if is_debug_build else 0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if max_dev_level < 2:
		problems.append("max_dev_level muss mindestens 2 sein (ist %d)." % max_dev_level)
	if starting_xp < 0:
		problems.append("starting_xp muss mindestens 0 sein (ist %d)." % starting_xp)
	if chest_button_texts.size() != ChestTier.Tier.size():
		problems.append(
			(
				"chest_button_texts braucht %d Texte (hat %d)."
				% [ChestTier.Tier.size(), chest_button_texts.size()]
			)
		)
	for count_name: String in [
		"dev_iron_ore", "dev_iron_ingots", "simulation_kills", "dev_consumable_amount"
	]:
		if int(get(count_name)) < 1:
			problems.append(
				"%s muss mindestens 1 sein (ist %d)." % [count_name, int(get(count_name))]
			)
	problems.append_array(_find_condition_problems())
	for dummy_name: String in ["dummy_dungeon_id", "dummy_dungeon_name", "dummy_unlock_boss_id"]:
		if String(get(dummy_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % dummy_name)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"state_format", state_format, PackedStringArray(["pity", "budget"])
		)
	)
	for text_name: String in [
		"panel_title",
		"give_button_text",
		"level_up_button_text",
		"only_legendary_text",
		"ghostfire_button_text",
		"magnet_spawn_button_text",
		"magnet_pull_button_text",
		"start_spell_button_text",
		"waypoints_unlock_button_text",
		"set_level_button_text",
		"spell_rank_button_text",
	]:
		if str(get(text_name)).strip_edges().is_empty():
			problems.append("%s darf nicht leer sein." % text_name)
	return problems


## Die Werte des Zustands-Schalters.
func _find_condition_problems() -> Array[String]:
	var problems: Array[String] = []
	if condition_names.size() != EnemyConditionDevTool.Condition.size():
		problems.append(
			(
				"condition_names braucht %d Namen (hat %d)."
				% [EnemyConditionDevTool.Condition.size(), condition_names.size()]
			)
		)
	if condition_button_text.strip_edges().is_empty():
		problems.append("condition_button_text darf nicht leer sein.")
	problems.append_array(
		ConfigChecks.find_positive_problems(
			"dev_condition_burn_hit_percent", dev_condition_burn_hit_percent
		)
	)
	if dev_condition_chill <= 0.0 or dev_condition_chill >= EnemyChill.MAX_CHILL:
		problems.append(
			(
				"dev_condition_chill muss größer als 0 und kleiner als 100 sein (ist %s)."
				% dev_condition_chill
			)
		)
	return problems
