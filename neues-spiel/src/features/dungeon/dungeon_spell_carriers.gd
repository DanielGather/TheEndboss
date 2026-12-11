class_name DungeonSpellCarriers
extends RefCounted
## Die Träger der Entwicklungen im Dungeon (PRD Karten, Builds und Entwicklungen 9.4): verbindet
## `FireballCarriers` und `ChainCarriers` mit dem `DungeonSpellcaster` und zeigt die Kugeln.
## Träger-Würfe laufen über dieselben Wege wie die eigenen Würfe (Salven des Feuerballs,
## `PendingStrike` des Kettenblitzes); sie zählen nicht als eigener Wurf.

var fireball: FireballCarriers = FireballCarriers.new()
var chain: ChainCarriers = ChainCarriers.new()
var pulse: PulseCarriers = PulseCarriers.new()
var mine: RuneMineCarriers = RuneMineCarriers.new()
var beam: BeamCarriers = BeamCarriers.new()
var spirits: SpiritCarriers = SpiritCarriers.new()
## Schrittpuls: wie oft die Figur in diesem Bild die Schrittweite voll gelaufen ist.
var pulse_steps: int = 0
var _view: SpellCarriersView = null
var _look: SpellCarriersLook = null
var _parent: Node = null
## Die Strahlen der Gluttürme, je Turm einer (werden bei Bedarf angelegt).
var _tower_views: Array[EmberBeamView] = []
## Die Geister der Horte und Bindungen, je Träger eine Ansicht (werden bei Bedarf angelegt).
var _spirit_views: Array[EmberSpiritsView] = []


## Die Träger mit ihrer Optik unter `parent` (ohne Look keine Optik).
static func create(parent: Node, look: SpellCarriersLook) -> DungeonSpellCarriers:
	var carriers := DungeonSpellCarriers.new()
	carriers._look = look
	carriers._parent = parent
	if look != null:
		carriers._view = SpellCarriersView.create(look)
		parent.add_child(carriers._view)
	return carriers


## Ein Bild: Glutkugeln drehen sich, Blitzkugeln wandern; die Optik folgt.
func advance(
	delta_ms: float,
	player_position: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats
) -> void:
	var evolution := stats.spell_evolution
	fireball.advance(delta_ms, evolution)
	chain.advance(delta_ms, player_position, enemies, evolution)
	pulse_steps = pulse.advance(delta_ms, player_position, evolution)
	mine.advance(delta_ms, player_position, enemies, evolution)
	if _view == null:
		return
	var orbs: Array[Vector2] = []
	if evolution != null and evolution.carrier == SpellEvolutionEffect.Carrier.FIRE_RING:
		orbs = fireball.get_orb_positions(player_position, evolution)
	var markers := fireball.get_markers(
		player_position, evolution, _look.stored_lance_distance_px, _look.stored_lance_spread_deg
	)
	markers.append_array(pulse.get_markers())
	markers.append_array(mine.get_markers())
	markers.append_array(beam.get_markers())
	markers.append_array(spirits.get_markers())
	_view.show_carriers(delta_ms, orbs, chain.get_ball_positions(), markers)


## Zeigt die Strahlen der Gluttürme (ohne Optik nichts); übrige Ansichten zeigen nichts.
func show_tower_beams(config: EmberBeamConfig) -> void:
	if _view == null:
		return
	var towers := beam.get_towers()
	while _tower_views.size() < towers.size():
		var view := EmberBeamView.create(config)
		view.is_muted = true
		_parent.add_child(view)
		_tower_views.append(view)
	var none := PackedVector2Array()
	for index in _tower_views.size():
		if index >= towers.size():
			_tower_views[index].show_beam(Vector2.ZERO, none, 0.0, null)
			continue
		var tower_beam := towers[index].beam
		_tower_views[index].show_beam(
			towers[index].position,
			tower_beam.get_beam_ends(),
			tower_beam.get_heat_fraction(),
			tower_beam.get_picture()
		)


## Zeigt die Geister der Horte und Bindungen (ohne Optik nichts); übrige Ansichten sind leer.
func show_spirit_carriers(
	delta_ms: float, stats: EffectiveAbilityStats, config: EmberSpiritsConfig
) -> void:
	var leaders: Array[EmberSpiritsStartSpell] = []
	var centers: Array[Vector2] = []
	for hort in spirits.get_horts():
		leaders.append(hort.spell)
		centers.append(hort.position)
	for bond in spirits.get_bonds():
		leaders.append(bond.spell)
		centers.append(bond.position)
	if _view == null:
		for leader in leaders:
			leader.take_strike_points()
			leader.take_burst_points()
		return
	while _spirit_views.size() < leaders.size():
		var view := EmberSpiritsView.create(config)
		_parent.add_child(view)
		_spirit_views.append(view)
	for index in _spirit_views.size():
		_spirit_views[index].visible = index < leaders.size()
		if index >= leaders.size():
			continue
		var leader := leaders[index]
		_spirit_views[index].show_spirits(
			delta_ms,
			centers[index],
			leader.get_pack(),
			leader.take_strike_points(),
			leader.take_burst_points(),
			EmberSpiritsPicture.create(leader, stats)
		)


## Trommelfeuer: Jeder Wurf der Salve macht `ramp_percent` mehr als der davor (`pattern` hat den
## Wurf eben geplant). Ohne Anstieg dieselben Werte.
static func with_ramp(stats: EffectiveAbilityStats, pattern: CastPattern) -> EffectiveAbilityStats:
	var evolution := stats.spell_evolution
	if evolution == null or evolution.ramp_percent <= 0.0:
		return stats
	var factor := pow(1.0 + evolution.ramp_percent / 100.0, pattern.get_last_shot_index())
	return stats.with_damage_factor(factor)


## Die Würfe des Kettenblitzes neben dem eigenen: weitere Startziele (Zweig, voller Schaden) und je
## Blitzkugel einer.
func chain_strikes_on_throw(
	stats: EffectiveAbilityStats,
	planned: TargetCandidate,
	origin: Vector2,
	enemies: Array[TargetCandidate]
) -> Array[ChainCarriers.CarrierStrike]:
	var strikes: Array[ChainCarriers.CarrierStrike] = []
	for extra in ChainCarriers.find_extra_start_targets(planned, origin, enemies, stats):
		strikes.append(ChainCarriers.CarrierStrike.create(origin, extra.id, 1.0))
	strikes.append_array(chain.on_throw(stats, enemies))
	return strikes


## Die IDs der Getroffenen (Leiterbahn merkt sie sich).
static func ids_of(hits: Array[AbilityHit]) -> Array[String]:
	var ids: Array[String] = []
	for hit in hits:
		if not ids.has(hit.target_id):
			ids.append(hit.target_id)
	return ids
