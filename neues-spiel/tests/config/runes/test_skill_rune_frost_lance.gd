extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.1, Etappe 1): die Fertigkeits-Rune Frostlanze im
# Runen-Katalog, mit eigener Akzentfarbe (Regel 14: Gletscherweiß). Alle Projektil-Runen passen zu
# ihr.

const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"

var _content: GameContent
var _catalog: RuneCatalog


func before_all() -> void:
	_content = load(SaveFixture.GAME_CONTENT_PATH) as GameContent
	_catalog = load(CATALOG_PATH) as RuneCatalog


func test_the_frost_lance_rune_casts_the_frost_lance() -> void:
	var skill_rune := _catalog.get_skill_rune(&"frost_lance")
	assert_not_null(skill_rune)
	assert_eq(skill_rune.ability_id, DungeonAbility.Id.FROST_LANCE)
	assert_eq(skill_rune.display_name, "Frostlanze")
	assert_eq(skill_rune.id, AbilityHit.SOURCE_FROST_LANCE)
	assert_eq(skill_rune.first_victory_boss_id, "soul_shepherd")
	for other: StringName in [&"fireball", &"chain_lightning", &"pulse"]:
		assert_ne(skill_rune.accent_color, _catalog.get_skill_rune(other).accent_color)
	var lance_tags := _content.dungeon.abilities.frost_lance.traits.tags
	for rune in _catalog.support_runes:
		if rune.required_tags & AbilityTag.Tag.PROJECTILE != 0:
			assert_true(rune.fits_tags(lance_tags), String(rune.id))
