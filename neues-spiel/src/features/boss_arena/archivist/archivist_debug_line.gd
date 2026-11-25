class_name ArchivistDebugLine
extends RefCounted
## Die Debug-Zeile des Archivars (PRD Boss4_Archivar, Abschnitt 13.1): Abschnitt, Kampfzeit in
## Boss-Zeit, Leben in Prozent und die nächste Mechanik. Nur für Entwickler im Debug-Build; die
## Wörter stehen deshalb hier.


static func build(state: ArchivistState, texts: ArchivistUiConfig) -> String:
	var next_text := "Runengeschoss in " + _seconds(state.get_ms_until_next_bolt())
	if state.get_ms_until_next_bolt() < 0.0:
		next_text = "Phasenende in " + _seconds(state.get_phase_remaining_ms())
	if state.get_seals() != null:
		next_text += " · Zeitlimit in " + _seconds(state.get_phase_remaining_ms())
	if state.get_rune_timer() != null and state.get_rune_timer().get_remaining_ms() >= 0.0:
		next_text += " · Runenfolge in " + _seconds(state.get_rune_timer().get_remaining_ms())
	if state.get_mirror_timer() != null:
		next_text += " · Spiegelschild in " + _seconds(state.get_mirror_timer().get_remaining_ms())
	if state.get_sigil_timer() != null:
		next_text += " · Zeichen in " + _seconds(state.get_sigil_timer().get_remaining_ms())
	if state.get_strike_timer() != null:
		next_text += " · Schlag in " + _seconds(state.get_strike_timer().get_remaining_ms())
	return (
		" · "
		. join(
			[
				texts.get_section_name(state.get_section()),
				ElapsedTimeFormat.format_elapsed(state.get_fight_ms() / 1000.0),
				"%d %%" % roundi(state.get_hp() / state.get_max_hp() * 100.0),
				next_text,
			]
		)
	)


static func _seconds(ms: float) -> String:
	return ("%.1f s" % (ms / 1000.0)).replace(".", ",")
