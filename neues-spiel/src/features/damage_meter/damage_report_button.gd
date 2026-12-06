class_name DamageReportButton
extends Button
## Der Knopf „Schaden anzeigen“ (PRD Damage-Meter A7, E9) im Ergebnis-Bildschirm von Dungeon und
## Boss-Kampf und im Pausenmenü: Er öffnet die Auswertung (`DamageReportWindow` derselben Szene)
## mit dem Zählwerk und der Laufzeit des Live-Meters dieses Laufs. Ohne Meter oder ohne Zählwerk
## bleibt er versteckt. Schließt sich die Auswertung (Esc, ✕, „Schließen“), bekommt er den Fokus
## zurück. Der Text steht in der `DamageMeterConfig` (`open_report_text`).

## Das Fenster, das der Knopf öffnet.
@export var report_window: DamageReportWindow

var _meter: DamageMeterPanel = null


func _ready() -> void:
	text = report_window.meter_config.open_report_text
	pressed.connect(_open_report)
	report_window.closed.connect(grab_focus)
	show_for(null)


## Zeigt den Knopf für das Zählwerk dieses Live-Meters (null = keines: versteckt).
func show_for(meter: DamageMeterPanel) -> void:
	_meter = meter
	visible = meter != null and meter.get_tally() != null


func _open_report() -> void:
	if _meter == null or _meter.get_tally() == null:
		return
	report_window.open_report(_meter.get_tally(), _meter.get_run_ms())
