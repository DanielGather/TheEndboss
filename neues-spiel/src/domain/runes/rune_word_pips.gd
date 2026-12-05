class_name RuneWordPips
extends RefCounted
## Die Punkte eines Stabs im Raster (`SocketPips`, PRD Stäbe/Runen/Passivbaum 8.3) mit den
## Runenwörtern (PRD Zauber, Auslöser, Runenwörter 6.4, Etappe 15): je Platz eine Farbe (Punkt 0 =
## Fertigkeits-Rune, Punkt n + 1 = Unterstützungs-Platz n) und die Punkte eines Worts verbunden, die
## Linie in seiner Farbe. Reine Rechnung (Regel 5). Nach `build` nie verändert.

## Je Punkt seine Farbe (`RuneTexts.build_pip_colors`).
var colors: PackedColorArray = PackedColorArray()
## Die Punkte, die mit dem nächsten verbunden sind.
var links: PackedInt32Array = PackedInt32Array()
## Je Eintrag in `links` die Farbe der Linie (die des Worts).
var link_colors: PackedColorArray = PackedColorArray()


static func build(
	staff: StaffItemDef,
	quality: ItemQuality.Tier,
	rune_set: StaffRuneSet,
	game_content: GameContent,
	instance_id: String = "",
	corrupted_runes: CorruptedRunes = null,
	staff_rune_rules: StaffRuneRules = null
) -> RuneWordPips:
	var pips := RuneWordPips.new()
	pips.colors = RuneTexts.build_pip_colors(
		staff,
		quality,
		rune_set,
		game_content,
		instance_id,
		StaffRuneRules.get_extra_slots(staff_rune_rules)
	)
	var loadout := (
		StaffLoadout.build(
			staff, quality, rune_set, game_content, instance_id, corrupted_runes, staff_rune_rules
		)
		as StaffLoadout
	)
	if loadout == null:
		return pips
	for loadout_word in loadout.rune_words:
		var first_slot: int = loadout_word.slot_indices.front()
		var last_slot: int = loadout_word.slot_indices.back()
		# Hinter einer gefräßigen Rune liegt ein mitbelegter Platz im Wort; er wird mit verbunden.
		for slot_index in range(first_slot, last_slot):
			if slot_index + 2 < pips.colors.size():
				pips.links.append(slot_index + 1)
				pips.link_colors.append(loadout_word.word.accent_color)
	return pips
