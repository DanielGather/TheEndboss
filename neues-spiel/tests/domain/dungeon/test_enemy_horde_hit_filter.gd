extends GutTest

# Neu (PRD Balancing-Simulation, Etappe 5): Die Gegner im Dungeon melden jeden Treffer mit seiner
# Mechanik an den `PlayerHitFilter` der Horde (Schlag, Pfeil, Strahl); ein ausgewichener Treffer
# kommt nicht an, ein ausgewichener Strahl bringt keinen Geisterbrand. Ohne Filter (im Spiel) kommt
# alles an wie bisher. Gegner aus `EnemyFixture`, Config aus `DungeonConfigFixture`.

var _config: DungeonConfig
var _rng: RandomNumberGenerator


func before_each() -> void:
	_config = DungeonConfigFixture.build_config()
	_rng = RandomNumberGenerator.new()
	_rng.seed = 5


func _player(position: Vector2 = Vector2(1500.0, 800.0)) -> CircleHitbox:
	return CircleHitbox.create(position, 18.0)


func test_every_attack_names_its_mechanic() -> void:
	var melee := MeleeDungeonEnemy.create(1, EnemyFixture.build_melee(), Vector2.ZERO, 0.0)
	var ranged := RangedDungeonEnemy.create(2, EnemyFixture.build_ranged(), Vector2.ZERO, 0.0)
	var mage := MageDungeonEnemy.create(3, EnemyFixture.build_mage(), Vector2.ZERO, 0.0)

	assert_eq(melee.attack(16.0, _player()).mechanic, CombatMechanic.Kind.ENEMY_MELEE)
	assert_eq(ranged.attack(16.0, _player()).mechanic, CombatMechanic.Kind.ENEMY_ARROW)
	assert_eq(mage.attack(16.0, _player()).mechanic, CombatMechanic.Kind.ENEMY_LASER)


func test_a_dodged_strike_deals_no_damage() -> void:
	var dodging := _strike(RecordingFilter.dodging())
	var hitting := _strike(RecordingFilter.passing())

	assert_eq(dodging.damage, 0.0)
	assert_gt(hitting.damage, 0.0, "ohne Ausweichen trifft der Schlag")
	assert_eq(dodging.seen, [CombatMechanic.Kind.ENEMY_MELEE] as Array[CombatMechanic.Kind])


func test_a_dodged_arrow_is_gone_without_damage() -> void:
	var horde := EnemyHorde.new()
	var filter := RecordingFilter.dodging()
	horde.hit_filter = filter
	horde.add_arrow(EnemyArrow.launch(Vector2(1500.0, 800.0), Vector2.LEFT, 100.0, 6.0, 12.0))

	var step := horde.update(16.0, _player(), _config, _rng)

	assert_eq(step.damage_to_player, 0.0)
	assert_eq(horde.get_arrows().size(), 0)
	assert_eq(filter.seen, [CombatMechanic.Kind.ENEMY_ARROW] as Array[CombatMechanic.Kind])


func test_a_dodged_beam_brings_no_ghostfire() -> void:
	var dodging := _beam(RecordingFilter.dodging())
	var hitting := _beam(RecordingFilter.passing())

	assert_eq(hitting.debuff_count, 1, "ohne Ausweichen bringt der Strahl Geisterbrand")
	assert_eq(dodging.debuff_count, 0)
	assert_eq(dodging.damage, 0.0)
	assert_true(dodging.seen.has(CombatMechanic.Kind.ENEMY_LASER))


## Ein Nahkämpfer auf der Figur holt aus und schlägt zu.
func _strike(filter: RecordingFilter) -> AttackOutcome:
	var horde := EnemyHorde.new()
	horde.hit_filter = filter
	horde.spawn(EnemyFixture.build_melee(), Vector2(1500.0, 800.0), _rng)
	var damage := horde.update(16.0, _player(), _config, _rng).damage_to_player
	damage += horde.update(300.0, _player(), _config, _rng).damage_to_player
	return AttackOutcome.create(damage, 0, filter.seen)


## Ein Magier mit Geisterbrand zielt, lädt und trifft mit seinem Strahl.
func _beam(filter: RecordingFilter) -> AttackOutcome:
	var mage_def := EnemyFixture.build_mage()
	mage_def.on_hit_debuff = HealingReductionDef.new()
	var horde := EnemyHorde.new()
	horde.hit_filter = filter
	var mage := horde.spawn(mage_def, Vector2(1200.0, 800.0), _rng)
	mage.has_entered_world = true
	var damage := 0.0
	var debuff_count := 0
	for delta_ms: float in [1500.0, 500.0, 16.0, 16.0, 16.0]:
		var step := horde.update(delta_ms, _player(), _config, _rng)
		damage += step.damage_to_player
		debuff_count += step.debuffs.size()
	return AttackOutcome.create(damage, debuff_count, filter.seen)


## Was ein Ablauf an der Figur angerichtet hat.
class AttackOutcome:
	var damage: float
	var debuff_count: int
	var seen: Array[CombatMechanic.Kind]

	static func create(
		total_damage: float, debuffs: int, mechanics: Array[CombatMechanic.Kind]
	) -> AttackOutcome:
		var outcome := AttackOutcome.new()
		outcome.damage = total_damage
		outcome.debuff_count = debuffs
		outcome.seen = mechanics
		return outcome


## Ein Filter, der sich jede gemeldete Mechanik merkt und jeden Treffer durchlässt oder abfängt.
class RecordingFilter:
	extends PlayerHitFilter
	var seen: Array[CombatMechanic.Kind] = []
	var _lets_through: bool = true

	static func passing() -> RecordingFilter:
		return RecordingFilter.new()

	static func dodging() -> RecordingFilter:
		var dodge_all := RecordingFilter.new()
		dodge_all._lets_through = false
		return dodge_all

	func filter(mechanic: CombatMechanic.Kind, damage: float) -> float:
		seen.append(mechanic)
		return damage if _lets_through else 0.0
