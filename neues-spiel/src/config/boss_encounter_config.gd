class_name BossEncounterConfig
extends Resource
## Die Werte eines Boss-Kampfes, die weder zum Boss noch zur Spielfigur gehören: gegen wen er
## läuft (ID und Name; eine Datei je Boss, alle in `GameContent.boss_encounters`) und wann der
## Ergebnis-Bildschirm erscheint (`BOSS_ID` in BossMinigamePanel.tsx in
## TheIdle). Die Wartezeit nach dem Tod der Spielfigur steht in der `WizardSpriteConfig`
## (`death_result_delay_ms`, Referenz: `death.delayResultScreenMs`), die Spielzahlen des Boss in
## `WarlockGameplayConfig`. Die Texte des Kampfablaufs stehen in `BossEncounterUiConfig`.

@export_group("Boss")
## Gegen wen der Kampf läuft: dieselbe ID wie die der Beutetabelle (`BossLootTable.boss_id`), unter
## der das Ergebnis gebucht (`GameState.record_boss_result`) und die Beute abgeholt wird.
## Referenzwert (`BOSS_ID`): "warlock".
@export var boss_id: String = "warlock"
## Der Name des Boss für die Oberfläche (Boss-Auswahl, Siegtext). Die Referenz schreibt ihn fest in
## den Siegtext (`boss_name` der `BossEncounterUiConfig`).
@export var display_name: String = "Warlock"

@export_group("Ergebnis")
## So lange vergeht (Millisekunden) zwischen dem Tod des Boss und dem Ergebnis-Bildschirm, damit
## sein `death`-Clip (875 ms) zu sehen ist. Die Referenz zeigt den Bildschirm sofort (der Boss hat
## dort keine Todesanimation).
@export var victory_result_delay_ms: int = 1200

@export_group("Stufen")
## Die Stufen des Bosses mit Affixen, Kurven und Zielstärke (PRD Balancing-Leiter 7). Leer = nur
## eine Stufe, der Kampf wie bisher.
@export var tiers: BossTierConfig

@export_group("Beute")
## Material bei einem Sieg, zusätzlich zur Item-Auswahl (PRD_Beute_Fortschrittskette 4.5): wird
## gewürfelt und sofort gutgeschrieben. Leer = kein Material.
@export var material_loot: LootTableDef
## Gibt der Boss auf jeder Stufe dieselbe Schwarzglut (`BlackEmberConfig.untiered_boss_quantity`)
## statt der nach Stufe? Beispiel: an beim Archivar.
@export var has_fixed_black_ember: bool = false

@export_group("Infos vor dem Kampf")
## Nur beim Seelenhirten: Mit seinen Spielwerten und Texten zeigt das „i“ der Boss-Auswahl die Seite
## „Ausrüstung“ (Skalierung, Heilbremse, Faktoren mit der aktuellen Ausrüstung; Wunsch von Daniel,
## 20.11.2026: nicht in den Regeln im Kampf). Leer = keine solche Seite.
@export var soul_shepherd_gameplay: SoulShepherdGameplayConfig
## Die Texte dieser Seite (nur zusammen mit `soul_shepherd_gameplay`).
@export var soul_shepherd_texts: SoulShepherdUiConfig


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Dass die ID eine Beutetabelle hat, prüft der
## Config-Test (die Config kennt die Inhalte nicht).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if boss_id.strip_edges().is_empty():
		problems.append("boss_id fehlt.")
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	if tiers != null:
		for tier_problem in tiers.validate():
			problems.append("tiers: %s" % tier_problem)
	if material_loot != null:
		for loot_problem in material_loot.validate():
			problems.append("material_loot: %s" % loot_problem)
	if (soul_shepherd_gameplay == null) != (soul_shepherd_texts == null):
		problems.append("soul_shepherd_gameplay und soul_shepherd_texts gehören zusammen.")
	if victory_result_delay_ms < 0:
		problems.append(
			"victory_result_delay_ms muss mindestens 0 sein (ist %d)." % victory_result_delay_ms
		)
	return problems
