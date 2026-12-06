class_name DamageMeterColors
extends RefCounted
## Die Farbe einer Zeile im Damage-Meter (PRD Damage-Meter A5, Regel 14): die vorhandene
## Akzentfarbe ihrer Quelle, wo es eine gibt (`DamageMeterConfig.OWNERS_WITH_OWN_ACCENT`): Start-
## Zauber aus ihrer Fertigkeits-Rune, Glutbeben und Weltenbrand aus ihrer Config, Todesfunke aus der
## Unterstützungs-Rune, Gewitterzelle aus dem Runenwort. Alle anderen aus `owner_colors` der
## Meter-Config. Fehlt eine Quelle in den Inhalten, gilt die Farbe von „Sonstiges“.


static func for_owner(
	owner_id: StringName, config: DamageMeterConfig, content: GameContent
) -> Color:
	var fallback: Color = config.owner_colors.get(DamageMeterSource.OWNER_OTHER, Color.GRAY)
	if not DamageMeterConfig.OWNERS_WITH_OWN_ACCENT.has(owner_id):
		return config.owner_colors.get(owner_id, fallback)
	if content == null:
		return fallback
	match owner_id:
		DamageMeterSource.OWNER_EMBER_QUAKE:
			return content.dungeon.abilities.ember_quake.accent_color
		DamageMeterSource.OWNER_WORLD_BLAZE:
			return content.dungeon.abilities.world_blaze.accent_color
		DamageMeterSource.OWNER_DEATH_SPARK:
			var rune := content.runes.get_support_rune(owner_id)
			return rune.accent_color if rune != null else fallback
		DamageMeterSource.OWNER_STORM_CELL:
			var word := content.runes.words.get_word(owner_id)
			return word.accent_color if word != null else fallback
	for skill_rune in content.runes.skill_runes:
		if DamageMeterSource.owner_of_ability(skill_rune.ability_id) == owner_id:
			return skill_rune.accent_color
	return fallback
