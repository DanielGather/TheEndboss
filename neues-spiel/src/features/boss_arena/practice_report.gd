class_name PracticeReport
extends RefCounted
## Die Textzeilen der Anzeige des Übungsziels (Debug-Hilfe der Phase 7b, es gibt keine Entsprechung
## in TheIdle): was sich am Übungsziel ablesen lässt, damit sich die Angriffe ohne Boss prüfen
## lassen: Leben des Ziels, Treffer und Krit, letzter und gesamter Schaden, die Abklingzeiten und
## das Leben der Spielfigur. Reine Formatierung (kein Knoten, kein Autoload), deshalb ohne Szene
## testbar. Zahlen laufen über `Stats.format_stat_value` (zwei Nachkommastellen, Nullen am Ende
## fallen weg), die Texte sind Debug-Texte und stehen hier im Code.


## Die Zeile zum Ziel: Leben, Maximum und wie oft es besiegt wurde.
static func format_target(target: PracticeTargetState) -> String:
	return (
		"Übungsziel: Leben %s / %s, besiegt %dx"
		% [_number(target.hp), _number(target.max_hp), target.defeat_count]
	)


## Die Zeile zu den Treffern: Zahl der Treffer, davon Krit, und wie viele Feuerbälle verfehlten.
static func format_hits(target: PracticeTargetState) -> String:
	return (
		"Treffer: %d (Krit: %d), verfehlt: %d"
		% [target.hit_count, target.crit_count, target.miss_count]
	)


## Die Zeile zum letzten Schaden (ein Krit ist markiert); vor dem ersten Treffer ein Strich.
static func format_last_hit(target: PracticeTargetState) -> String:
	if not target.has_been_hit():
		return "Letzter Schaden: –"
	var crit_mark := " (Krit)" if target.last_was_crit else ""
	return "Letzter Schaden: %s%s" % [_number(target.last_damage), crit_mark]


## Die Zeile zur Summe des verursachten Schadens, vor dem Überlauf (die Zahl, aus der der
## Lebensraub rechnet und die später in `account_stats.total_damage_dealt` landet).
static func format_total_damage(target: PracticeTargetState) -> String:
	return "Gesamtschaden: %s" % _number(target.total_damage)


## Die Zeile zu einer Fähigkeit: bereit oder die Restzeit, dazu die Abklingzeit mit der
## Verringerung aus den Endwerten (`duration_ms`).
static func format_cooldown(
	ability_name: String, cooldown: AbilityCooldown, duration_ms: float
) -> String:
	var duration_text := _seconds(duration_ms)
	if cooldown.is_ready():
		return "%s: bereit (Abklingzeit %s s)" % [ability_name, duration_text]
	return (
		"%s: %s s (Abklingzeit %s s)"
		% [ability_name, _seconds(cooldown.get_remaining_ms()), duration_text]
	)


## Die Zeile zur Spielfigur: Leben und Maximum.
static func format_player(vitals: PlayerVitals) -> String:
	return "Spieler: Leben %s / %s" % [_number(vitals.hp), _number(vitals.max_hp)]


## Alle Zeilen in fester Reihenfolge.
static func build_lines(
	target: PracticeTargetState,
	vitals: PlayerVitals,
	fireball_cooldown: AbilityCooldown,
	fireball_duration_ms: float,
	blink_cooldown: AbilityCooldown,
	blink_duration_ms: float
) -> Array[String]:
	var lines: Array[String] = [
		format_target(target),
		format_hits(target),
		format_last_hit(target),
		format_total_damage(target),
		format_cooldown("Feuerball", fireball_cooldown, fireball_duration_ms),
		format_cooldown("Blink", blink_cooldown, blink_duration_ms),
		format_player(vitals),
	]
	return lines


static func _number(value: float) -> String:
	return Stats.format_stat_value(Stats.StatFormat.NUMBER, value)


static func _seconds(milliseconds: float) -> String:
	return _number(milliseconds / 1000.0)
