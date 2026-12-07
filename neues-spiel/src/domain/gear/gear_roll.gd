class_name GearRoll
extends RefCounted
## Würfelt, was ein Rüstungs- oder Schmuckstück trägt (PRD Item-Affixe 4.1 bis 4.5): einen
## Grundwert und zwei verschiedene Affixe aus dem Pool seiner Item-Art, je Platz ein Tier aus dem
## Fenster der Quelle und einen Wurf im Bereich dieses Tiers. Reine Funktionen (Regel 5): Config und
## Zufall kommen als Parameter; gleicher Seed, gleiches Stück.


## Ein Stück dieser Item-Art aus dieser Quelle auf dieser Stufe (Dungeon- oder Boss-Stufe). `null`
## ohne Pool für die Item-Art (Stäbe, Rahmen). Mit `forced_base_affix_id` steht der Grundwert fest
## (Start-Teile), sonst wird er aus dem Pool gezogen.
static func roll(
	equipment_slot: GridEquipmentItemDef.EquipmentSlot,
	source: GearSourceDef,
	source_tier: int,
	origin_id: String,
	socket_count: int,
	config: GearAffixConfig,
	rng: RandomNumberGenerator,
	forced_base_affix_id: StringName = &""
) -> ItemAffixes:
	var pool := config.get_pool(equipment_slot)
	if pool == null:
		return null
	var window := source.get_window(source_tier)
	var base_affix_id := forced_base_affix_id
	if base_affix_id == &"":
		base_affix_id = _draw(pool.base_values, rng).affix_id
	var factor := config.better_tier_weight_factor
	var rolled_base := _roll_place(base_affix_id, window, factor, 1, config, rng)
	var allowed_count_ids: Array[StringName] = []
	for affix_id in source.get_count_affix_ids():
		if source.allows_count_affix(affix_id, source_tier):
			allowed_count_ids.append(affix_id)
	var rolled_affixes := roll_affixes(
		pool, base_affix_id, allowed_count_ids, window, factor, 1, config, rng
	)
	return ItemAffixes.create(rolled_base, rolled_affixes, socket_count, origin_id)


## Nur ein Grundwert aus dem Pool der Item-Art, im Fenster dieser Stufe, ohne Affixe: ein Unikat
## (PRD Boss-Ressourcen und Unikate 5.1). `null` ohne Pool. Derselbe Zufall wie der Grundwert in
## `roll`.
static func roll_base_only(
	equipment_slot: GridEquipmentItemDef.EquipmentSlot,
	source: GearSourceDef,
	source_tier: int,
	origin_id: String,
	socket_count: int,
	config: GearAffixConfig,
	rng: RandomNumberGenerator
) -> ItemAffixes:
	var pool := config.get_pool(equipment_slot)
	if pool == null:
		return null
	var base_affix_id := _draw(pool.base_values, rng).affix_id
	var rolled_base := _roll_place(
		base_affix_id,
		source.get_window(source_tier),
		config.better_tier_weight_factor,
		1,
		config,
		rng
	)
	return ItemAffixes.create(rolled_base, [] as Array[RolledAffix], socket_count, origin_id)


## Die zwei Affixe neben diesem Grundwert (PRD Item-Affixe 4.1): verschieden, keiner gleich dem
## Grundwert, Stückzahl-Affixe nur aus `allowed_count_affix_ids`. Jeder Platz würfelt sein Tier im
## Fenster (bessere Tiers mal `better_tier_weight_factor` seltener); ein Tier, das besser wäre als
## `best_allowed_tier`, wird auf ihn gesetzt (1 = keine Grenze). Fund und Neu würfeln (PRD
## Item-Umschmieden 4.2) nutzen dasselbe.
static func roll_affixes(
	pool: GearAffixPoolDef,
	base_affix_id: StringName,
	allowed_count_affix_ids: Array[StringName],
	window: GearTierWindowDef,
	better_tier_weight_factor: float,
	best_allowed_tier: int,
	config: GearAffixConfig,
	rng: RandomNumberGenerator
) -> Array[RolledAffix]:
	return roll_affix_places(
		pool,
		[base_affix_id] as Array[StringName],
		allowed_count_affix_ids,
		window,
		better_tier_weight_factor,
		best_allowed_tier,
		GearAffixConfig.AFFIXES_PER_PIECE,
		config,
		rng
	)


## Wie `roll_affixes`, aber `count` Plätze und ohne jeden Affix aus `taken_affix_ids` (Festhalten
## und Auswählen, PRD Boss-Ressourcen und Unikate 4.1). Gibt es weniger Kandidaten, werden es
## weniger Plätze. Gleiche Reihenfolge des Zufalls wie `roll_affixes`.
static func roll_affix_places(
	pool: GearAffixPoolDef,
	taken_affix_ids: Array[StringName],
	allowed_count_affix_ids: Array[StringName],
	window: GearTierWindowDef,
	better_tier_weight_factor: float,
	best_allowed_tier: int,
	count: int,
	config: GearAffixConfig,
	rng: RandomNumberGenerator
) -> Array[RolledAffix]:
	var candidates: Array[GearAffixPoolEntry] = []
	for entry in pool.affixes:
		if taken_affix_ids.has(entry.affix_id):
			continue
		var is_count := config.get_affix(entry.affix_id) is CountGearAffixDef
		if is_count and not allowed_count_affix_ids.has(entry.affix_id):
			continue
		candidates.append(entry)
	var rolled_affixes: Array[RolledAffix] = []
	while rolled_affixes.size() < count and not candidates.is_empty():
		var entry := _draw(candidates, rng)
		candidates.erase(entry)
		rolled_affixes.append(
			_roll_place(
				entry.affix_id, window, better_tier_weight_factor, best_allowed_tier, config, rng
			)
		)
	return rolled_affixes


## Ein Tier aus dem Fenster: Der schlechteste hat das Gewicht 1, jeder bessere das des
## nächstschlechteren mal `better_tier_weight_factor` (mit 0,5 also 4 : 2 : 1).
static func roll_tier(
	window: GearTierWindowDef, better_tier_weight_factor: float, rng: RandomNumberGenerator
) -> int:
	var weights: Array[float] = []
	var total := 0.0
	for tier in range(window.worst_tier, window.best_tier - 1, -1):
		var weight := pow(better_tier_weight_factor, window.worst_tier - tier)
		weights.append(weight)
		total += weight
	var pick := rng.randf() * total
	for weight_index in weights.size():
		pick -= weights[weight_index]
		if pick < 0.0:
			return window.worst_tier - weight_index
	return window.best_tier


## Die Zahl der Sockel eines gefundenen Stücks (PRD 4.7): nach `find_socket_chances`, 0 bei einer
## Item-Art ohne Sockel.
static func roll_socket_count(
	equipment_slot: GridEquipmentItemDef.EquipmentSlot,
	socket_config: SocketConfig,
	rng: RandomNumberGenerator
) -> int:
	if not socket_config.socket_slots.has(equipment_slot):
		return 0
	var pick := rng.randf()
	for socket_count in socket_config.find_socket_chances.size():
		pick -= socket_config.find_socket_chances[socket_count]
		if pick < 0.0:
			return socket_count
	return socket_config.find_socket_chances.size() - 1


## Ein Platz mit diesem Affix: ein Stückzahl-Affix ohne Tier, jeder andere mit Tier (höchstens so
## gut wie `best_allowed_tier`) und Wurf.
static func _roll_place(
	affix_id: StringName,
	window: GearTierWindowDef,
	better_tier_weight_factor: float,
	best_allowed_tier: int,
	config: GearAffixConfig,
	rng: RandomNumberGenerator
) -> RolledAffix:
	var affix := config.get_affix(affix_id)
	if affix == null or not affix.has_tiers():
		return RolledAffix.create(affix_id, RolledAffix.NO_TIER, 0.0)
	var tier := maxi(roll_tier(window, better_tier_weight_factor, rng), best_allowed_tier)
	return RolledAffix.create(affix_id, tier, rng.randf())


## Ein Eintrag nach Gewicht.
static func _draw(
	entries: Array[GearAffixPoolEntry], rng: RandomNumberGenerator
) -> GearAffixPoolEntry:
	var total := 0.0
	for entry in entries:
		total += entry.weight
	var pick := rng.randf() * total
	for entry in entries:
		pick -= entry.weight
		if pick < 0.0:
			return entry
	return entries[entries.size() - 1]
