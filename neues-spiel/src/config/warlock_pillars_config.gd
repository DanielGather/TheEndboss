class_name WarlockPillarsConfig
extends Resource
## Die Feuersäulen des Warlock, seine dritte Fähigkeit ab Phase 3 (`phase3.blizzard` in
## warlock.gameplay.config.ts in TheIdle; der Name stammt aus einem früheren Entwurf): Säulen
## erscheinen an Zufallsorten, warnen eine Sekunde lang ohne Schaden und machen dann Schaden. Bild,
## Skalierung und Hitbox-Ellipse einer Säule stehen in der `WarlockVisualConfig`.

@export_group("Schaden")
## Schaden an der Figur bei einem Treffer (höchstens einer je Säule). Referenzwert (damage): 8.
@export var damage: float = 8.0

@export_group("Takt")
## Wie viele Säulen gleichzeitig stehen dürfen. Referenzwert (zoneCount): 10.
@export var zone_count: int = 10
## Abstand zwischen zwei neuen Säulen in Sekunden (nur, wenn weniger als `zone_count` stehen; sind
## alle belegt, kommt die nächste sofort, sobald eine frei wird). Referenzwert
## (spawnIntervalSeconds): 0.25.
@export var spawn_interval_s: float = 0.25

@export_group("Zeiten einer Säule")
## So lange warnt eine Säule ohne Schaden (Sekunden). Referenzwert (warningDurationSeconds): 1.
@export var warning_duration_s: float = 1.0
## So lange macht eine Säule Schaden (Sekunden). Referenzwert (activeDurationSeconds): 2.5.
@export var active_duration_s: float = 2.5

@export_group("Platzieren")
## Radius der Zone; er zählt nur für den Abstand zum Rand beim Platzieren, nicht für den Treffer
## (der prüft die Ellipse der `WarlockVisualConfig`). Referenzwert (zoneRadius): 50.
@export var zone_radius: float = 50.0
## Zusatzrand beim Platzieren, zum `zone_radius` dazu (Einheiten). In warlock.behavior.ts stand der
## Wert fest im Code (`zoneRadius + 10`): 10.
@export var spawn_margin_px: float = 10.0


## Der Abstand zu jeder Kante der Arena, innerhalb dessen keine Säule beginnt.
func get_placement_margin() -> float:
	return zone_radius + spawn_margin_px


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(damage) or damage < 0.0:
		problems.append("damage muss endlich und mindestens 0 sein (ist %s)." % damage)
	if zone_count < 1:
		problems.append("zone_count muss mindestens 1 sein (ist %d)." % zone_count)
	if not is_finite(spawn_interval_s) or spawn_interval_s <= 0.0:
		problems.append(
			"spawn_interval_s muss endlich und größer als 0 sein (ist %s)." % spawn_interval_s
		)
	if not is_finite(warning_duration_s) or warning_duration_s <= 0.0:
		problems.append(
			"warning_duration_s muss endlich und größer als 0 sein (ist %s)." % warning_duration_s
		)
	if not is_finite(active_duration_s) or active_duration_s <= 0.0:
		problems.append(
			"active_duration_s muss endlich und größer als 0 sein (ist %s)." % active_duration_s
		)
	if not is_finite(zone_radius) or zone_radius <= 0.0:
		problems.append("zone_radius muss endlich und größer als 0 sein (ist %s)." % zone_radius)
	if not is_finite(spawn_margin_px) or spawn_margin_px < 0.0:
		problems.append(
			"spawn_margin_px muss endlich und mindestens 0 sein (ist %s)." % spawn_margin_px
		)
	return problems
