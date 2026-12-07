class_name WorkbenchStep
extends RefCounted
## Ein Schritt der Werkbank (PRD Item-Umschmieden 7, Etappe 4): was er kostet, ob er geht, was er
## vor dem Wurf zeigt, ob er nachfragt, und wie er ausgeführt wird. Die Werkbank (`WorkbenchPanel`)
## kennt nur diese Schnittstelle; jede `ReforgeActionDef` der `ReforgeConfig` bekommt über `create`
## ihren Schritt.
##
## Ein neuer Schritt (z. B. die vier aus Teil 3): ein Eintrag in
## `reforge_config.tres` (`actions`), eine Unterklasse dieser Klasse und eine Zeile in `create`.
## Prüfen und Ausführen macht der `GameState`; der Schritt rechnet nichts selbst.

## Die Wahl im Schritt hat sich geändert (z. B. eine andere Essenz); die Werkbank liest neu.
signal options_changed

## Name, Beschreibung und Akzentfarbe aus der `ReforgeConfig`.
var action: ReforgeActionDef
## Texte der Werkbank.
var ui_config: WorkbenchUiConfig


## Der Schritt zu dieser Aktion, oder `null`, wenn es für ihre ID keinen gibt.
static func create(action_def: ReforgeActionDef, config: WorkbenchUiConfig) -> WorkbenchStep:
	var step: WorkbenchStep = null
	match action_def.id:
		&"reroll":
			step = WorkbenchRerollStep.new()
		&"add_socket":
			step = WorkbenchSocketStep.new()
		&"reroll_quality":
			step = WorkbenchQualityStep.new()
		&"corrupt":
			step = WorkbenchCorruptStep.new()
		&"afterglow":
			step = WorkbenchAfterglowStep.new()
		&"hold":
			step = WorkbenchHoldStep.new()
		&"transfer":
			step = WorkbenchTransferStep.new()
		&"choose":
			step = WorkbenchChoiceStep.new()
	if step != null:
		step.action = action_def
		step.ui_config = config
	return step


## Baut die Bedienelemente des Schritts (z. B. die Wahl der Essenz) einmal in `box`.
func build_options(_box: Container) -> void:
	pass


## Bringt die Bedienelemente auf den Stand dieses Stücks ("" = keins gewählt).
func refresh_options(_piece_id: String) -> void:
	pass


## Zeilen vor dem Wurf (Fenster, Chancen, jetzige Qualität); leer = keine.
func describe(_piece_id: String) -> Array[String]:
	return [] as Array[String]


## Was der Schritt an diesem Stück kostet (Item-ID → Menge).
func get_cost(_piece_id: String) -> Dictionary[String, int]:
	return {} as Dictionary[String, int]


## Ob der Schritt an diesem Stück geht, ohne etwas zu ändern (die Meldung ist der Grund).
func check(_piece_id: String) -> Outcome:
	return Outcome.success()


## Führt den Schritt aus: Erfolg ist ein `ReforgePlan` (oder bei Auswählen zuerst die gezeigte
## Auswahl, die das Stück noch nicht ändert), sonst der Grund.
func run(_piece_id: String) -> Outcome:
	return Outcome.success()


## Der Text der Hauptaktion.
func get_action_text(_piece_id: String) -> String:
	return action.display_name


## Nimmt dieses Stück als zweites an (Übertragen: die Quelle), statt es zum Stück der Werkbank zu
## machen; `piece_id` ist das Stück der Werkbank. Nein bei allen anderen Schritten.
func take_piece(_piece_id: String, _instance_id: String) -> bool:
	return false


## Wie das Schauspiel nach diesem Plan aussieht; `null` (die gezeigte Auswahl) = das Aufleuchten.
func get_show_style(_plan: ReforgePlan) -> WorkbenchShowStyle:
	return WorkbenchShowStyle.new()


## Soll die Werkbank vorher nachfragen?
func needs_confirmation(_piece_id: String) -> bool:
	return false


## Die Frage vor dem Schritt (nur mit `needs_confirmation`).
func get_confirmation_text(_piece_id: String) -> String:
	return ""


## Der Knopf, der den Schritt nach der Frage auslöst.
func get_confirm_button_text() -> String:
	return ui_config.confirm_button_text


## Das Ergebnis als Text unter dem Knopf.
func describe_result(_plan: ReforgePlan) -> String:
	return ""


## Ein Fenster als Text: "T6–T5" oder "T4".
func describe_window(window: GearTierWindowDef) -> String:
	if window.best_tier == window.worst_tier:
		return ui_config.single_tier_format.format({"tier": str(window.best_tier)})
	return ui_config.tier_range_format.format(
		{"best": str(window.best_tier), "worst": str(window.worst_tier)}
	)


## Eine Chance (0 bis 1) als Prozentzahl ohne Zeichen: ganz ab 1 %, darunter mit einer Stelle.
static func format_percent(share: float) -> String:
	var percent := share * 100.0
	if percent >= 1.0 or is_zero_approx(percent):
		return str(roundi(percent))
	return String.num(percent, 1).replace(".", ",")
