extends RefCounted
## Dauerlast für die Optik der vier Zauber aus PRD Zauber, Auslöser, Runenwörter (Etappe 5) im
## Bildzeit-Werkzeug `benchmark_condition_render.gd` (Argument `Zauber`): `lance`, `beam`,
## `spirits` oder `mines`. Treibt die echten Ansichten über ihre öffentlichen Aufrufe, je mit den
## stärksten Runen als Ersatz:
##
##   lance    12 Frostlanzen in der Luft (Durchschlag, Kälte, Zersplittern), alle `SHATTER_EVERY_MS`
##            zersplittert ein eingefrorener Gegner (danach friert er wieder ein).
##   beam     Glutstrahl voll aufgeheizt zum nächsten Gegner, dazu zwei Nebenstrahlen (Streulicht).
##   spirits  8 Glutgeister (Rudel), Lebensdauer 6 s (Opferglut), Angriffstakt 600 ms, jeder Stoß
##            auf einen eigenen Gegner, Explosion beim Erlöschen.
##   mines    6 Minen liegen (Höchstzahl), alle `MINE_EVERY_MS` eine neue; alle `CHAIN_EVERY_MS`
##            zünden alle zusammen (Kettenzündung).
##
## Seit PRD Talentbäume der Zauber Etappe 13b auch `form:<zauber>:<talent>` (z. B.
## `form:rune_mine:mine_zeitbombe`, ohne Form `form:rune_mine:none`): der echte Zauber mit diesem
## Talent über die Klassen der Vorschau im Talente-Screen (`TalentPreviewSpell`), stumm, Figur in
## der Mitte, die ganze Horde als Ziele (sie nimmt keinen Schaden), alle `FORM_CAST_EVERY_MS` ein
## Wurf. Für Frostlanze, Glutstrahl, Glutgeister und Runenmine; Vergleich Form gegen `none`.

const FRAME_MS: float = 16.0
const LANCE_COUNT: int = 12
const LANCE_SPEED: float = 420.0
const SHATTER_EVERY_MS: float = 300.0
const SPIRIT_COUNT: int = 8
const SPIRIT_LIFETIME_MS: float = 6000.0
const SPIRIT_REFORM_MS: float = 3000.0
const SPIRIT_ATTACK_MS: float = 600.0
const MINE_EVERY_MS: float = 400.0
const CHAIN_EVERY_MS: float = 2400.0
const MINE_SPREAD_PX: float = 260.0
const NAMES: Array[String] = ["lance", "beam", "spirits", "mines"]
const FORM_PREFIX: String = "form:"
const FORM_CAST_EVERY_MS: float = 400.0

var _name: String = ""
var _area: Vector2 = Vector2.ZERO
var _horde: EnemyHorde = null
var _fireball: DungeonFireball = null
var _beam_view: EmberBeamView = null
var _spirits_view: EmberSpiritsView = null
var _mines_view: RuneMineView = null
var _pack: EmberSpiritPack = EmberSpiritPack.new()
var _mines: Array[RuneMine] = []
var _clock_ms: float = 0.0
var _next_shatter_ms: float = 0.0
var _next_mine_ms: float = 0.0
var _next_chain_ms: float = CHAIN_EVERY_MS
var _form_spell: TalentPreviewSpell = null
var _next_form_cast_ms: float = 0.0


## Die Last mit diesem Namen, oder `null` (dann gilt der alte Zauber-Schalter).
static func create_for(
	spell_name: String, parent: Node, horde: EnemyHorde, fireball: DungeonFireball, area: Vector2
) -> RefCounted:
	if not NAMES.has(spell_name) and not spell_name.begins_with(FORM_PREFIX):
		return null
	var load_script: GDScript = load("res://tools/benchmark_spell_load.gd")
	var spell_load: RefCounted = load_script.new()
	spell_load.call("_setup", spell_name, parent, horde, fireball, area)
	return spell_load


func _setup(
	spell_name: String, parent: Node, horde: EnemyHorde, fireball: DungeonFireball, area: Vector2
) -> void:
	_name = spell_name
	_area = area
	_horde = horde
	_fireball = fireball
	if spell_name.begins_with(FORM_PREFIX):
		_setup_form(spell_name.substr(FORM_PREFIX.length()).split(":"), parent)
		return
	var abilities := GameState.game_content.dungeon.abilities
	match spell_name:
		"beam":
			_beam_view = EmberBeamView.create(abilities.ember_beam)
			_beam_view.z_index = 4000
			parent.add_child(_beam_view)
		"spirits":
			_spirits_view = EmberSpiritsView.create(abilities.ember_spirits)
			_spirits_view.z_index = 4000
			parent.add_child(_spirits_view)
		"mines":
			_mines_view = RuneMineView.create(abilities.rune_mine)
			_mines_view.z_index = 4000
			parent.add_child(_mines_view)
			_mines_view.put_ground_at(_mines_view.get_look().dungeon_ground_z_index)


## Ein Bild der Last.
func step(rng: RandomNumberGenerator) -> void:
	_clock_ms += FRAME_MS
	if _form_spell != null:
		_step_form()
		return
	match _name:
		"lance":
			_step_lances(rng)
		"beam":
			_step_beam()
		"spirits":
			_step_spirits(rng)
		"mines":
			_step_mines(rng)


## Der Zauber `parts[0]` mit dem Talent `parts[1]` des vierten Rangs (`none` = ohne).
func _setup_form(parts: PackedStringArray, parent: Node) -> void:
	var content := GameState.game_content
	var ability: AbilityDef = content.dungeon.abilities.get(parts[0])
	var effects: Array[AbilityUpgradeEffect] = []
	var node := content.mastery.find_node(StringName(parts[1])) if parts.size() > 1 else null
	if node != null:
		effects = node.effects
	var stats := AbilityStats.compute(
		ability,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		null,
		effects
	)
	var stage := Node2D.new()
	stage.z_index = 4000
	parent.add_child(stage)
	if ability is FrostLanceConfig:
		_form_spell = TalentPreviewLance.create(stage, ability as FrostLanceConfig, stats, _area)
	elif ability is EmberBeamConfig:
		_form_spell = TalentPreviewBeam.create(stage, ability as EmberBeamConfig, stats)
	elif ability is EmberSpiritsConfig:
		_form_spell = TalentPreviewSpirits.create(stage, ability as EmberSpiritsConfig, stats, 0.0)
	else:
		var offsets := PackedVector2Array([Vector2.ZERO, Vector2(-80, 60), Vector2(80, -60)])
		_form_spell = TalentPreviewMine.create(
			stage, ability as RuneMineConfig, stats, offsets, FORM_CAST_EVERY_MS, 0.0
		)


func _step_form() -> void:
	var targets := _horde.get_targets()
	if _clock_ms >= _next_form_cast_ms:
		_next_form_cast_ms = _clock_ms + FORM_CAST_EVERY_MS
		_form_spell.cast(_center(), targets)
	_form_spell.advance(FRAME_MS, _center(), targets)


func _center() -> Vector2:
	return _area / 2.0


func _step_lances(rng: RandomNumberGenerator) -> void:
	var flights: Array[FireballFlight] = []
	for _index in LANCE_COUNT - _fireball.get_projectiles().size():
		var start := Vector2(0.0, rng.randf() * _area.y)
		var flight := FireballFlight.launch(start, 0.0, LANCE_SPEED, DamageRoll.create(1.0, false))
		flight.element = Element.Kind.FROST
		flight.chill_factor = 2.0
		flight.shatter_share = 0.6
		flight.shatter_radius_px = 120.0
		# Seit Etappe 5 zeigt das Geschoss die Lanze (vorher gibt es das Feld nicht: nichts passiert).
		flight.set("is_lance", true)
		flights.append(flight)
	if not flights.is_empty():
		_fireball.launch_volley(flights)
	if _clock_ms < _next_shatter_ms:
		return
	_next_shatter_ms = _clock_ms + SHATTER_EVERY_MS
	var enemies := _horde.get_enemies()
	var enemy := enemies[rng.randi() % enemies.size()]
	var chill := enemy.conditions.chill
	chill.immunity_remaining_ms = 0.0
	var freeze := StatusParams.for_element(
		GameState.game_content.dungeon.status_effects, Element.Kind.FROST, 0.0
	)
	enemy.conditions.apply(freeze, enemy.get_def().hp, &"benchmark", enemy.get_def().hp, false)
	chill.shatter()


func _step_beam() -> void:
	var targets := _horde.get_targets()
	var center := _center()
	var ends := PackedVector2Array()
	var sorted := targets.duplicate()
	sorted.sort_custom(
		func(a: TargetCandidate, b: TargetCandidate) -> bool:
			return a.position.distance_squared_to(center) < b.position.distance_squared_to(center)
	)
	for index in 3:
		ends.append(sorted[index].position)
	_beam_view.show_beam(center, ends, 1.0)


func _step_spirits(rng: RandomNumberGenerator) -> void:
	var step_result := _pack.advance(
		FRAME_MS, SPIRIT_COUNT, SPIRIT_LIFETIME_MS, SPIRIT_REFORM_MS, SPIRIT_ATTACK_MS, true
	)
	var targets := _horde.get_targets()
	var strikes := PackedVector2Array()
	for _index in step_result.striking:
		strikes.append(targets[rng.randi() % targets.size()].position)
	var bursts := PackedVector2Array()
	for _index in step_result.burned_out:
		bursts.append(targets[rng.randi() % targets.size()].position)
	_spirits_view.show_spirits(FRAME_MS, _center(), _pack, strikes, bursts)


func _step_mines(rng: RandomNumberGenerator) -> void:
	for mine in _mines:
		mine.age_ms += FRAME_MS
	var explosions: Array[AreaPulse] = []
	if _clock_ms >= _next_mine_ms and _mines.size() < 6:
		_next_mine_ms = _clock_ms + MINE_EVERY_MS
		var at := _center() + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * MINE_SPREAD_PX
		_mines.append(RuneMine.create(at, 110.0, DamageRoll.create(1.0, false)))
	if _clock_ms >= _next_chain_ms:
		_next_chain_ms = _clock_ms + CHAIN_EVERY_MS
		for mine in _mines:
			explosions.append(
				AreaPulse.create(mine.position, mine.radius_px, [] as Array[AbilityHit])
			)
		_mines.clear()
	_mines_view.show_mines(FRAME_MS, _mines, explosions)
