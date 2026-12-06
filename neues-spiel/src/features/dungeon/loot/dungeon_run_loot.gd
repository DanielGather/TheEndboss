class_name DungeonRunLoot
extends RefCounted
## Die Beute eines Dungeon-Laufs: EXP-Orbs und Item-Drops der Toten, die Magnete und die Ansichten
## dazu. Aus der Welt herausgelöst, damit die Welt Platz behält und weitere Beute (Truhen,
## Schatz-Goblin, PRD_Beute_Fortschrittskette) hier andockt statt in der Welt. Die Welt meldet die
## Toten (`drop_from`) und lässt im laufenden Lauf einsammeln (`collect`); gebucht wird weiter erst
## am Ende des Laufs. Zustand eines Laufs.
##
## Ein Elite würfelt zusätzlich den Elite-Zusatz seines Dungeons (`DungeonLootConfig`, Eisen-Teaser
## der Krypta) mit dem Pech-Ausgleich des Laufs (`get_pity`, am Ende gebucht), der Schatz-Goblin
## seinen Jackpot und seine Spritzer; beide mit ihrer Chance eine Schwarzglut (eigener Zufall, Seed
## + 8). Dafür gibt es einen eigenen Zufall (Seed des Laufs + 3, wie
## Elites + 1 und Magnete + 2), damit diese Beute die Würfe der Gegner-Drops nicht verschiebt.
##
## Truhen (PRD 8): Ein Elite hinterlässt mit seiner Chance eine (höchstens
## `max_elite_chests_per_run` je Lauf), der erlegte Schatz-Goblin immer eine; Stufe und Inhalt
## werden beim Fallen gewürfelt (`ChestRoller`, eigener Zufall: Seed + 5). Sie liegt im Feld, bis
## die Figur hinläuft; erst dann zählt ihr Inhalt zur Beute des Laufs (`ChestRunLog`). Nur in einem
## Dungeon mit Truhen-Tabellen. Eine Gold-Truhe hat mit ihrer Chance eine Runentafel (eigener
## Zufall: Seed + 10, `RuneTabletDrop`).
##
## Gold-Kugeln (Goldader, PRD Barriere/Schwarzglut/Verderben 6.5): Krits eines Zaubers mit Goldader
## merkt der Lauf vor (`DungeonRun.take_gold_rolls`); hier wird mit eigenem Zufall (Seed + 9)
## gewürfelt. Die Kugeln fallen und fliegen wie EXP-Orbs (ein zweites `ExpOrbField` mit der
## `GoldOrbLootConfig`, ihre Ansicht neben der der EXP-Orbs), ein Magnet zieht sie mit. Ihr Gold
## zählt der Lauf (`DungeonRun.add_orb_gold`); was am Ende noch liegt, verfällt wie EXP.

## Abstand des Seeds der Magnet-Spawnpunkte zum Seed des Laufs.
const MAGNET_SEED_OFFSET: int = 2
## Abstand des Seeds des Elite-Zusatzes zum Seed des Laufs.
const BONUS_SEED_OFFSET: int = 3
## Abstand des Seeds der Truhen zum Seed des Laufs.
const CHEST_SEED_OFFSET: int = 5
## Abstand des Seeds des Goldes in Truhen zum Seed des Laufs (eigener Zufall, damit das Gold die
## Würfe der Truhen nicht verschiebt).
const CHEST_GOLD_SEED_OFFSET: int = 6
## Versatz des Seeds für die Runen der Truhen.
const RUNE_SEED_OFFSET: int = 7
## Versatz des Seeds für die Schwarzglut von Elites und Schatz-Goblin (eigener Zufall, damit sie die
## übrigen Würfe nicht verschiebt).
const BLACK_EMBER_SEED_OFFSET: int = 8
## Versatz des Seeds für die Gold-Kugeln der Goldader.
const GOLD_ORB_SEED_OFFSET: int = 9
## Versatz des Seeds für die Runentafeln der Gold-Truhen (eigener Zufall, damit sie die übrigen
## Würfe nicht verschiebt).
const TABLET_SEED_OFFSET: int = 10
## Versatz des Seeds für gefundene Ausrüstung (eigener Zufall, damit sie die übrigen Würfe nicht
## verschiebt; PRD Item-Affixe 4.6).
const GEAR_SEED_OFFSET: int = 11
const PERCENT: float = 100.0

## Was Relikte an der Beute dieses Laufs ändern (PRD_Sockel_Praegen 8, PRD_Relikte_Katalog 5): der
## Aufsammelradius der EXP-Orbs und Item-Drops (nicht der Truhen und Magnete), die Truhen-Chance
## und -Grenze der Elites. Die Welt setzt sie zu Laufbeginn.
var run_modifiers: RunModifiers = RunModifiers.create_neutral()
var _config: DungeonConfig
var _pity_rules: PityRulesConfig
var _goblin_spill_table: LootTableDef
var _chest_config: ChestConfig
var _chests: ChestField = ChestField.new()
var _chests_view: ChestsView
var _chest_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _chest_gold_rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Was die Knoten des Passivbaums auf den Aufsammelradius geben (0,1 = +10 %), für den ganzen Lauf.
var _passive_pickup_bonus: float = 0.0
## Eigener Zufall für die Runen der Truhen, damit sie die übrigen Würfe nicht verschieben.
var _rune_rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Eigener Zufall für die Runentafeln der Gold-Truhen; Tafeln fallen nur, solange beim Start des
## Laufs ein Runenwort unbekannt war (PRD Zauber, Auslöser, Runenwörter 6.2).
var _tablet_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _wants_tablets: bool = false
var _black_ember_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _chest_log: ChestRunLog = ChestRunLog.new()
var _orbs: ExpOrbField = ExpOrbField.new()
var _drops: ItemDropField = ItemDropField.new()
var _orbs_view: ExpOrbsView
var _drops_view: ItemDropsView
var _magnets: DungeonMagnets
var _bonus_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _dungeon_loot: DungeonLootConfig = null
var _tier: int = 1
var _loot_multiplier: float = 1.0
var _drop_boost: DropChanceBoost = DropChanceBoost.none()
var _pity: PityState
var _game_content: GameContent
var _numbers: DungeonDamageNumbers
## Die Gold-Kugeln der Goldader (Wert in `ExpOrb.xp_reward`), ihr Aussehen, ihre Ansicht (`null`
## ohne Config oder ohne Platz im Baum) und ihr eigener Zufall.
var _gold_orbs: ExpOrbField = ExpOrbField.new()
var _gold_orb_config: GoldOrbLootConfig = null
var _gold_view: ExpOrbsView = null
var _gold_rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Items, die in diesem Lauf selten eingesammelt wurden (für die Beuteliste am Ende).
var _rare_item_ids: Dictionary[String, bool] = {}
## Die Ausrüstungs-Funde dieses Laufs (Start-Teile, Gegner, Truhen); vor `set_run` fällt nichts.
var _gear: GearRunDrops = GearRunDrops.new()
var _gear_seed: int = 0
## Eigener Zufall für das Aufpoppen gefundener Ausrüstung im Feld.
var _gear_field_rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Die Felder, Ansichten und eigenen Zufälle eines Laufs, gesät aus `run_seed`.
static func create(
	content: DungeonContent,
	game_content: GameContent,
	orbs_view: ExpOrbsView,
	drops_view: ItemDropsView,
	chests_view: ChestsView,
	magnets: DungeonMagnets,
	numbers: DungeonDamageNumbers,
	run_seed: int
) -> DungeonRunLoot:
	var loot := DungeonRunLoot.new()
	var config := content.dungeon_config
	loot._config = config
	loot._pity_rules = content.pity_rules
	loot._goblin_spill_table = content.treasure_goblin.spill_table
	loot._chest_config = content.chests
	loot._game_content = game_content
	loot._numbers = numbers
	loot._chests_view = chests_view
	loot._chest_rng.seed = run_seed + CHEST_SEED_OFFSET
	loot._chest_gold_rng.seed = run_seed + CHEST_GOLD_SEED_OFFSET
	loot._rune_rng.seed = run_seed + RUNE_SEED_OFFSET
	loot._tablet_rng.seed = run_seed + TABLET_SEED_OFFSET
	loot._wants_tablets = GameState.has_unknown_rune_words()
	loot._black_ember_rng.seed = run_seed + BLACK_EMBER_SEED_OFFSET
	loot._gear_seed = run_seed + GEAR_SEED_OFFSET
	loot._gear_field_rng.seed = loot._gear_seed
	loot._passive_pickup_bonus = GameState.get_passive_pickup_radius_percent() / PERCENT
	chests_view.setup(content.chests.pickup, numbers)
	loot._pity = PityState.create(content.pity_rules)
	loot._orbs_view = orbs_view
	loot._drops_view = drops_view
	loot._magnets = magnets
	loot._bonus_rng.seed = run_seed + BONUS_SEED_OFFSET
	magnets.setup(
		config.magnet,
		config.world_size,
		run_seed + MAGNET_SEED_OFFSET,
		loot._orbs,
		loot._drops,
		numbers
	)
	orbs_view.config = config.exp_orb
	loot._install_gold_orbs(orbs_view, run_seed + GOLD_ORB_SEED_OFFSET)
	drops_view.config = config.item_drop
	drops_view.game_content = game_content
	return loot


## Stellt die Beute auf den Lauf ein: Dungeon (seine Zusatzbeute und der Stufen-Zuschlag der
## Gegner-Drops), Stufe, Mengen-Faktor der Modifikatoren und der gespeicherte Pech-Ausgleich.
func set_run(
	dungeon: DungeonDef,
	tier: int,
	modifiers: ActiveModifiers,
	saved_pity_misses: Dictionary[String, int]
) -> void:
	_dungeon_loot = dungeon.loot
	_tier = tier
	_loot_multiplier = modifiers.get_loot_multiplier()
	_drop_boost = DropChanceBoost.for_tier(dungeon, tier)
	_gear = GearRunDrops.create(
		dungeon, tier, _game_content, GameState.get_owed_starter_piece_count(), _gear_seed
	)
	_pity = PityState.create(_pity_rules, saved_pity_misses)


## Jeder Tote lässt einen EXP-Orb (seine `xp_reward`) und seine ausgewürfelten Drops fallen
## (`EnemyDrops`, zwei Würfe je Eintrag), alles mit dem Zufall des Laufs; ein Elite dazu den
## Elite-Zusatz, der Schatz-Goblin seinen Jackpot. Dazu die Beute-Spritzer des Goblins aus diesem
## Schritt (`HordeStep.spills`).
func drop_from(step: HordeStep, rng: RandomNumberGenerator) -> void:
	for death in step.deaths:
		var xp := roundi(death.enemy_def.xp_reward * run_modifiers.exp_mult)
		_orbs.spawn(death.position, xp, _config.exp_orb, rng)
		for rolled_drop in EnemyDrops.roll(
			death.enemy_def.drops,
			rng,
			_loot_multiplier * run_modifiers.loot_amount_mult,
			_drop_boost
		):
			_drops.spawn(death.position, rolled_drop, _config.item_drop, rng)
		var is_goblin := death.enemy_def is TreasureGoblinDef
		for gear_drop in _gear.roll_for_death(death.is_elite, is_goblin):
			var gear_item := RolledItemDrop.create_gear(gear_drop)
			_drops.spawn(death.position, gear_item, _config.item_drop, _gear_field_rng)
			_announce_rare_drop(gear_item, death.position)
		if death.is_elite:
			_drop_table(_get_elite_bonus_table(), death.position)
			_drop_elite_chest(death.position)
			_drop_black_ember(
				BlackEmberDrop.roll_elite(_game_content.runes, _black_ember_rng), death.position
			)
		if death.enemy_def is TreasureGoblinDef:
			_drop_table(_get_goblin_jackpot_table(), death.position)
			_drop_goblin_chest(death.position)
			_drop_black_ember(
				BlackEmberDrop.roll_goblin(_game_content.runes, _black_ember_rng), death.position
			)
	for spill_position in step.spills:
		_drop_table(_goblin_spill_table, spill_position)


## Der Pech-Ausgleich dieses Laufs (am Ende gebucht: `PityState.get_persistent_misses`).
func get_pity() -> PityState:
	return _pity


func _get_elite_bonus_table() -> LootTableDef:
	return _dungeon_loot.elite_bonus_table if _dungeon_loot != null else null


func _get_goblin_jackpot_table() -> LootTableDef:
	return _dungeon_loot.treasure_goblin_table if _dungeon_loot != null else null


## Eine Beute-Tabelle (Stufen und Pech-Ausgleich in `LootRoller`), fällt wie ein Drop ins Feld;
## ohne Tabelle nichts. Seltenes (PRD 10) blitzt mit Klang auf: „Eisenerz!“ in der Seltenheitsfarbe.
func _drop_table(table: LootTableDef, drop_position: Vector2) -> void:
	if table == null:
		return
	for rolled_drop in LootRoller.roll(
		table,
		_tier,
		_loot_multiplier * run_modifiers.loot_amount_mult,
		_pity,
		_bonus_rng,
		_get_rare_threshold_percent()
	):
		_drops.spawn(drop_position, rolled_drop, _config.item_drop, _bonus_rng)
		if rolled_drop.is_rare:
			_announce_rare_drop(rolled_drop, drop_position)


## Erst die Magnete (ziehen Beute an), dann Orbs, Items und Truhen, die die Figur erreicht hat:
## Items und der Inhalt der Truhen in die Beute des Laufs (gebucht erst am Ende). Ein Magnet mit
## `pulls_chests` sammelt alle Truhen ein. Gibt die eingesammelte EXP zurück.
func collect(
	delta_ms: float,
	elapsed_s: float,
	player_position: Vector2,
	pickup_radius_factor: float,
	run: DungeonRun
) -> int:
	pickup_radius_factor += _passive_pickup_bonus
	var is_magnet_picked := _magnets.advance(
		delta_ms, elapsed_s, player_position, pickup_radius_factor
	)
	if is_magnet_picked and _config.magnet.pulls_chests:
		for field_chest in _chests.take_all():
			_take_chest(field_chest, run)
	var relic_bonus := run_modifiers.pickup_radius_percent
	var relic_factor := pickup_radius_factor + relic_bonus
	var collected_xp := _orbs.advance(delta_ms, player_position, _config.exp_orb, relic_factor)
	_advance_gold_orbs(delta_ms, player_position, relic_factor, is_magnet_picked, run)
	for collected_drop in _drops.advance(
		delta_ms, player_position, _config.item_drop, 1.0 + relic_bonus
	):
		_collect_drop(collected_drop, run)
	var chest_step := _chests.advance(
		delta_ms, player_position, pickup_radius_factor, _chest_config.pickup
	)
	for field_chest in chest_step.collected:
		_take_chest(field_chest, run)
	for field_chest in chest_step.lost:
		_chest_log.lost_count += 1
		_chests_view.show_lost(field_chest)
	return collected_xp


## Das Ende des Laufs für die Truhen (vor dem Buchen): Was noch im Feld liegt, ist verloren, außer
## ein Sieg sammelt es ein (`auto_collect_on_victory`). Nur einmal wirksam.
func finish_chests(run: DungeonRun, is_victory: bool) -> void:
	var is_collected := is_victory and _chest_config.pickup.auto_collect_on_victory
	for field_chest in _chests.take_all():
		if is_collected:
			_take_chest(field_chest, run)
		else:
			_chest_log.lost_count += 1


## Die Ansichten folgen dem Stand der Felder.
func sync_views(player_position: Vector2) -> void:
	_orbs_view.sync(_orbs, player_position)
	if _gold_view != null:
		_gold_view.sync(_gold_orbs, player_position)
	_drops_view.sync(_drops, player_position)
	_chests_view.sync(_chests)


## Die Truhen dieses Laufs: eingesammelt, verloren, von Elites.
func get_chest_log() -> ChestRunLog:
	return _chest_log


func get_chest_field() -> ChestField:
	return _chests


## Dev-Werkzeug (PRD 15): eine Truhe dieser Stufe fällt an dieser Stelle (mit gewürfeltem Inhalt).
## Ohne Truhen-Tabellen im Dungeon nichts.
func drop_dev_chest(tier: ChestTier.Tier, drop_position: Vector2) -> void:
	if _has_chests():
		_drop_chest(tier, drop_position)


## Dev-Werkzeug (PRD 15): diese Items fallen an dieser Stelle ins Feld.
func drop_dev_items(item_quantities: Dictionary[String, int], drop_position: Vector2) -> void:
	for item_id in item_quantities:
		var rolled_drop := RolledItemDrop.create(item_id, item_quantities[item_id])
		_drops.spawn(drop_position, rolled_drop, _config.item_drop, _bonus_rng)


## Dev: ein gewürfeltes Ausrüstungsteil dieses Dungeons und dieser Stufe an diesem Ort. Ohne
## Ausrüstungs-Beute im Dungeon nichts.
func drop_dev_gear(drop_position: Vector2) -> void:
	var gear_drop := _gear.roll_find()
	if gear_drop == null:
		return
	var gear_item := RolledItemDrop.create_gear(gear_drop)
	_drops.spawn(drop_position, gear_item, _config.item_drop, _gear_field_rng)


## Die Items, die in diesem Lauf selten eingesammelt wurden (ID -> wahr).
func get_rare_item_ids() -> Dictionary[String, bool]:
	return _rare_item_ids


## Die Gold-Kugeln der Goldader.
func get_gold_orbs() -> ExpOrbField:
	return _gold_orbs


func get_exp_orbs() -> ExpOrbField:
	return _orbs


func get_item_drops() -> ItemDropField:
	return _drops


## Schwarzglut (PRD Barriere/Schwarzglut/Verderben 5) fällt wie ein Drop ins Feld und blitzt als
## seltener Fund auf; ohne Menge nichts.
func _drop_black_ember(quantity: int, drop_position: Vector2) -> void:
	if quantity < 1:
		return
	var rolled_drop := RolledItemDrop.create(
		_game_content.runes.black_ember.item_id, quantity, true
	)
	_drops.spawn(drop_position, rolled_drop, _config.item_drop, _black_ember_rng)
	_announce_rare_drop(rolled_drop, drop_position)


## Ein Elite hinterlässt mit seiner Chance eine Truhe (höchstens `max_elite_chests_per_run` je
## Lauf).
func _drop_elite_chest(drop_position: Vector2) -> void:
	if not _has_chests():
		return
	if not ChestRoller.rolls_elite_chest(
		_chest_config,
		_chest_log.elite_chest_count,
		_chest_rng,
		run_modifiers.chest_chance_mult,
		run_modifiers.extra_chest_cap
	):
		return
	_chest_log.elite_chest_count += 1
	_drop_chest(ChestRoller.roll_elite_tier(_chest_config, _tier, _pity, _chest_rng), drop_position)


## Der erlegte Schatz-Goblin hinterlässt immer eine Truhe: Silber oder Gold.
func _drop_goblin_chest(drop_position: Vector2) -> void:
	if not _has_chests() or not _chest_config.enabled:
		return
	_drop_chest(ChestRoller.roll_goblin_tier(_chest_config, _pity, _chest_rng), drop_position)


## Eine Truhe dieser Stufe mit gewürfeltem Inhalt fällt ins Feld; über ihr steht „Truhe!“.
func _drop_chest(tier: ChestTier.Tier, drop_position: Vector2) -> void:
	var contents := ChestRoller.roll_contents(
		_dungeon_loot.get_chest_tables(tier),
		_tier,
		_loot_multiplier,
		_pity,
		_chest_rng,
		_get_rare_threshold_percent()
	)
	var relic_id := ChestRoller.roll_relic(tier, _chest_config.relics, _chest_rng)
	if not relic_id.is_empty():
		var relic := _game_content.relics.get_relic(relic_id)
		contents.append(RolledItemDrop.create(relic_id, 1, relic.tier != RelicDef.Tier.RARE))
	var rune_item_id := RuneDrop.roll_chest(tier, _game_content.runes, _rune_rng)
	if not rune_item_id.is_empty():
		contents.append(RolledItemDrop.create(rune_item_id, 1, true))
	var tablet := _game_content.runes.words.tablet if _game_content.runes != null else null
	if RuneTabletDrop.rolls_chest(tier, tablet, _wants_tablets, _tablet_rng):
		contents.append(RolledItemDrop.create(tablet.item_id, 1, true))
	for gear_drop in _gear.roll_for_chest(tier):
		contents.append(RolledItemDrop.create_gear(gear_drop))
	var gold_amount := ChestRoller.roll_gold(tier, _chest_config.gold, _chest_gold_rng)
	var field_chest := _chests.spawn(
		drop_position,
		RolledChest.create(tier, contents, gold_amount),
		_chest_config.pickup.motion,
		_chest_rng
	)
	_chests_view.show_drop(field_chest)


## Eine eingesammelte Truhe: ihr Inhalt zählt zur Beute des Laufs, ihr Bild fliegt zum Zähler.
func _take_chest(field_chest: FieldChest, run: DungeonRun) -> void:
	for content in field_chest.chest.contents:
		_collect_drop(content, run)
	_chest_log.collected.append(field_chest.chest)
	_chests_view.show_collected(field_chest)


## Die Gold-Kugeln: Config aus dem Verderben (ohne keine Kugeln), Ansicht neben der der EXP-Orbs.
func _install_gold_orbs(orbs_view: ExpOrbsView, gold_seed: int) -> void:
	_gold_rng.seed = gold_seed
	var catalog := _game_content.runes if _game_content != null else null
	var corruption := catalog.corruption if catalog != null else null
	_gold_orb_config = corruption.gold_orb if corruption != null else null
	if _gold_orb_config == null or orbs_view.get_parent() == null:
		return
	_gold_view = ExpOrbsView.new()
	_gold_view.name = "GoldOrbs"
	_gold_view.config = _gold_orb_config
	orbs_view.add_sibling(_gold_view)


## Würfelt die vorgemerkten Krits der Goldader (eine Kugel mit dem Wert der Stufe), bewegt die
## Kugeln (ein Magnet zieht sie wie die EXP-Orbs) und schreibt dem Lauf das eingesammelte Gold gut.
func _advance_gold_orbs(
	delta_ms: float,
	player_position: Vector2,
	radius_factor: float,
	is_magnet_picked: bool,
	run: DungeonRun
) -> void:
	var rolls := run.take_gold_rolls()
	if _gold_orb_config == null:
		return
	for roll in rolls:
		if _gold_rng.randf() < roll.chance:
			_gold_orbs.spawn(
				roll.position, _gold_orb_config.get_gold_per_orb(_tier), _gold_orb_config, _gold_rng
			)
	if is_magnet_picked and _config.magnet.pulls_exp_orbs:
		_gold_orbs.pull_all(_config.magnet.pull_speed_factor)
	run.add_orb_gold(_gold_orbs.advance(delta_ms, player_position, _gold_orb_config, radius_factor))


## Ein eingesammelter Drop zählt zur Beute des Laufs: Ausrüstung als eigenes Stück, alles andere
## als Menge je Item.
func _collect_drop(collected_drop: RolledItemDrop, run: DungeonRun) -> void:
	if collected_drop.gear != null:
		run.collect_gear(collected_drop.gear)
		return
	run.collect_loot(collected_drop.item_id, collected_drop.quantity)
	if collected_drop.is_rare:
		_rare_item_ids[collected_drop.item_id] = true


func _has_chests() -> bool:
	return _dungeon_loot != null and _dungeon_loot.has_chests()


## Die Schwelle für Seltenes in Prozent (`LootFeedbackConfig.rare_threshold` ist 0 bis 1).
func _get_rare_threshold_percent() -> float:
	return _game_content.loot_feedback.rare_threshold * 100.0


## Ein seltener Drop im Feld: Klang und „Eisenerz!“ in der Seltenheitsfarbe über dem Drop.
func _announce_rare_drop(rolled_drop: RolledItemDrop, drop_position: Vector2) -> void:
	var feedback := _game_content.loot_feedback
	var item := _game_content.get_item(rolled_drop.item_id)
	var item_name := item.display_name if item != null else rolled_drop.item_id
	AudioService.play(SoundEvent.Id.RARE_DROP)
	_numbers.show_colored_hint(
		drop_position, feedback.rare_drop_format.format({"item": item_name}), feedback.rare_color
	)
