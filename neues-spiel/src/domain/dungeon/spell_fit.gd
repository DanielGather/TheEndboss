class_name SpellFit
extends RefCounted
## Was von einer Reihe Effekte (Schlüsselknoten, Stabeigenschaft, Kunstwerk) mit dem Start-Zauber
## wirkt (PRD Kettenblitz/Pulsschlag 4.4): Nichts darf stillschweigend nicht wirken, die Oberfläche
## sagt „wirkt nicht mit …“. Ein Effekt wirkt, wenn seine Tags passen (`applies_to_tags`, wie im
## Kampf), sein Element das des Zaubers ist und der Zauber hat, was der Effekt braucht
## (`get_needed_tags`, z. B. Geschosse). Bonus und Preis (`is_price`) stehen getrennt: Scharfschütze
## gibt dem Pulsschlag keinen Bonus, kostet ihn aber. Reine Funktionen (Regel 5).

enum Kind {
	## Alles wirkt (oder es gibt nichts zu prüfen).
	ALL,
	## Nichts wirkt.
	NONE,
	## Nur der Preis wirkt, der Bonus nicht.
	PRICE_ONLY,
	## Nur der Bonus wirkt, der Preis nicht.
	BONUS_ONLY,
	## Ein Teil wirkt.
	PART,
}


## Wirkt dieser Effekt mit einem Zauber dieser Tags (schon mit Wechsel-Rune,
## `StaffLoadout.get_skill_tags`)?
static func works_with(effect: AbilityUpgradeEffect, spell_tags: int) -> bool:
	if not effect.applies_to_tags(spell_tags):
		return false
	var element := effect.get_required_element()
	if element != Element.Kind.NONE and spell_tags & Element.get_tag(element) == 0:
		return false
	return AbilityTag.matches_any(spell_tags, effect.get_needed_tags())


static func judge(effects: Array[AbilityUpgradeEffect], spell_tags: int) -> Kind:
	var bonus_count := 0
	var bonus_working := 0
	var price_count := 0
	var price_working := 0
	for effect in effects:
		var works := works_with(effect, spell_tags)
		if effect.is_price():
			price_count += 1
			price_working += 1 if works else 0
		else:
			bonus_count += 1
			bonus_working += 1 if works else 0
	if bonus_working == bonus_count and price_working == price_count:
		return Kind.ALL
	if bonus_working == 0 and price_working == 0:
		return Kind.NONE
	if price_count > 0 and bonus_working == 0 and price_working == price_count:
		return Kind.PRICE_ONLY
	if price_count > 0 and price_working == 0 and bonus_working == bonus_count:
		return Kind.BONUS_ONLY
	return Kind.PART


## Der Hinweis für den Spieler; leer, wenn alles wirkt.
static func describe(
	effects: Array[AbilityUpgradeEffect], spell_tags: int, skill_name: String, ui: RuneUiConfig
) -> String:
	var templates: Dictionary[Kind, String] = {
		Kind.ALL: "",
		Kind.NONE: ui.fit_none_format,
		Kind.PRICE_ONLY: ui.fit_price_only_format,
		Kind.BONUS_ONLY: ui.fit_bonus_only_format,
		Kind.PART: ui.fit_part_format,
	}
	return templates[judge(effects, spell_tags)].format({"skill": skill_name})


## Derselbe Hinweis für den Start-Zauber dieses Aufbaus (Tags mit Wechsel-Rune).
static func describe_for_loadout(
	effects: Array[AbilityUpgradeEffect], loadout: StaffLoadout, game_content: GameContent
) -> String:
	var base_tags: int = game_content.dungeon.abilities.get_ability_tags().get(
		loadout.get_start_ability_id(), 0
	)
	return describe(
		effects,
		loadout.get_skill_tags(base_tags),
		loadout.skill_rune.display_name,
		game_content.runes.ui
	)


## Der Hinweis an einem Kunstwerk, das am Geschoss hängt (Zwillingsfeuer, Glutkern, Spiegelbild):
## „Wirkt nicht mit …“ mit allen Zaubern der Fertigkeits-Runen ohne Geschoss. Leer, wenn es mit
## jedem Zauber wirkt.
static func describe_artwork_limit(effect: ArtworkEffectDef, game_content: GameContent) -> String:
	if not effect.needs_projectile() or game_content.runes == null:
		return ""
	var tags_by_ability := game_content.dungeon.abilities.get_ability_tags()
	var names: PackedStringArray = []
	for skill_rune in game_content.runes.skill_runes:
		if tags_by_ability.get(skill_rune.ability_id, 0) & AbilityTag.Tag.PROJECTILE == 0:
			names.append(skill_rune.display_name)
	if names.is_empty():
		return ""
	var ui := game_content.runes.ui
	return ui.fit_none_format.format({"skill": ui.info_name_separator.join(names)})
