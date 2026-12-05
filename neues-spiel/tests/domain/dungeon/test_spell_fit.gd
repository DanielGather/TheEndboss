extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 4.4, Etappe 5): Was von Schlüsselknoten und Stabeigenschaften mit
# welchem Start-Zauber wirkt, gegen die Tabelle der Etappe 0 (NOTES), mit den echten Configs:
# Scharfschütze (+16 % Geschosse, −16 % Flächen/Auren), Aschenmeer (+25 % und +15 % Radius mit
# Flächen/Auren, −20 % Geschosse), Windglut (+30 % Geschosstempo), Brennglas, Salve.

var _content: GameContent
var _tree: PassiveTree
var _tags: Dictionary[DungeonAbility.Id, int]


func before_all() -> void:
	_content = SaveFixture.load_content()
	_tree = PassiveTree.build(_content.passive_tree)
	_tags = _content.dungeon.abilities.get_ability_tags()


func _keystone(node_id: String) -> Array[AbilityUpgradeEffect]:
	var node := _tree.find_node("keystone:" + node_id)
	assert_not_null(node, node_id)
	return node.effects


func _judge(effects: Array[AbilityUpgradeEffect], ability_id: DungeonAbility.Id) -> SpellFit.Kind:
	return SpellFit.judge(effects, _tags[ability_id])


func test_the_keystones_split_bonus_and_price_by_spell() -> void:
	var table := [
		["scharfschuetze", DungeonAbility.Id.FIREBALL, SpellFit.Kind.BONUS_ONLY],
		["scharfschuetze", DungeonAbility.Id.CHAIN_LIGHTNING, SpellFit.Kind.NONE],
		["scharfschuetze", DungeonAbility.Id.PULSE, SpellFit.Kind.PRICE_ONLY],
		["aschenmeer", DungeonAbility.Id.FIREBALL, SpellFit.Kind.PRICE_ONLY],
		["aschenmeer", DungeonAbility.Id.CHAIN_LIGHTNING, SpellFit.Kind.NONE],
		["aschenmeer", DungeonAbility.Id.PULSE, SpellFit.Kind.BONUS_ONLY],
		["windglut", DungeonAbility.Id.FIREBALL, SpellFit.Kind.ALL],
		["windglut", DungeonAbility.Id.CHAIN_LIGHTNING, SpellFit.Kind.NONE],
		["windglut", DungeonAbility.Id.PULSE, SpellFit.Kind.NONE],
		["schnellzauber", DungeonAbility.Id.PULSE, SpellFit.Kind.ALL],
	]
	for row: Array in table:
		assert_eq(
			_judge(_keystone(row[0]), row[1]),
			row[2],
			"%s mit %s" % [row[0], DungeonAbility.Id.keys()[row[1]]]
		)


func test_the_focusing_staff_does_not_work_without_projectiles_but_the_volley_does() -> void:
	var focusing := _staff_with_trait(StaffTraitFocusedProjectiles)
	var volley := _staff_with_trait(StaffTraitVolley)

	assert_eq(
		_judge(StaffLoadout.build_trait_effects(focusing), DungeonAbility.Id.CHAIN_LIGHTNING),
		SpellFit.Kind.NONE
	)
	assert_eq(
		_judge(StaffLoadout.build_trait_effects(focusing), DungeonAbility.Id.FIREBALL),
		SpellFit.Kind.ALL
	)
	assert_eq(
		_judge(StaffLoadout.build_trait_effects(volley), DungeonAbility.Id.PULSE), SpellFit.Kind.ALL
	)


func test_the_hint_names_the_spell() -> void:
	var ui := _content.runes.ui

	assert_eq(
		SpellFit.describe(
			_keystone("scharfschuetze"), _tags[DungeonAbility.Id.PULSE], "Pulsschlag", ui
		),
		"Mit Pulsschlag wirkt nur der Preis, nicht der Bonus"
	)
	assert_eq(
		SpellFit.describe(
			_keystone("windglut"), _tags[DungeonAbility.Id.FIREBALL], "Feuerball", ui
		),
		""
	)


func _staff_with_trait(trait_class: GDScript) -> StaffItemDef:
	for item in _content.items:
		var staff := item as StaffItemDef
		if (
			staff != null
			and staff.staff_trait != null
			and is_instance_of(staff.staff_trait, trait_class)
		):
			return staff
	fail_test("Kein Stab mit dieser Eigenschaft im Inhalt")
	return null


# Etappe 10: Kunstwerke, die am Geschoss hängen, sagen, mit welchen Zaubern sie nicht wirken (alle
# Fertigkeits-Runen ohne Tag Projektil); die anderen sagen nichts.
func test_artworks_on_the_projectile_name_the_spells_they_do_not_work_with() -> void:
	for effect_id: String in ["twin_fire", "ember_core", "mirror_image"]:
		var effect := _content.find_artwork_effect(effect_id)
		assert_not_null(effect, effect_id)
		assert_eq(
			SpellFit.describe_artwork_limit(effect, _content),
			"Wirkt nicht mit Kettenblitz, Pulsschlag, Glutstrahl, Glutgeister, Runenmine",
			effect_id
		)
	var limited := 0
	var total := 0
	var pools: Array[ArtworkEffectPool] = [
		_content.artwork_effect_pool, _content.forge_artwork_effect_pool
	]
	for pool in pools:
		for entry in pool.entries:
			total += 1
			if not SpellFit.describe_artwork_limit(entry.effect, _content).is_empty():
				limited += 1
	assert_eq(limited, 3, "nur die drei Geschoss-Kunstwerke (von %d)" % total)
