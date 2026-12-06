class_name DeathknightBoss
extends BossCharacter
## Der Deathknight als Szene, der zweite Boss (PRD Boss2_Deathknight): Sie besitzt den
## Domain-Zustand (`DeathknightState`: Leben, Phase, Bewegung, Fähigkeiten, Schild und
## Kollisionskreis), zeigt ihn als Ritter (`DeathknightBody`, Black Knight_C) mit Lebensleiste und,
## darüber, Schildleiste und meldet seinen Tod. Er läuft der Figur nach und fügt Kontaktschaden zu
## (den wendet die Arena an, wie beim Warlock). Ist er besiegt, stirbt der Ritter, die Leisten
## verschwinden, und er tut nichts mehr.

## Alle Zahlen: Leben, Phasen, Bewegung, Fähigkeiten, Schild, Heilung, Hitbox, Körper, Leisten,
## Debug.
@export var config: DeathknightConfig
## Die Texte des Boss-Regeln-Fensters und die Ansagen der Phasen.
@export var info_ui: DeathknightInfoUiConfig

var _state: DeathknightState = null
var _has_announced_defeat: bool = false
var _announced_phase: BossPhase.Phase = BossPhase.Phase.ONE
## Volles Leben der Figur beim Kampfstart (die Arena gibt es vor `begin`); die Frostnova nimmt einen
## Anteil davon.
var _player_max_hp: float = 100.0
## Der Warnstreifen des Sturmangriffs; er liegt unter dem Körper. Die drei Ansichten entstehen erst
## in `_ready()`: Das Detailfenster der Boss-Auswahl baut den Boss nur für seine Regeln und gibt
## ihn frei, ohne dass er in den Baum kommt; sonst blieben sie verwaist liegen.
var _charge_view: DeathknightChargeView = null
## Ziellinie, Kette, Fessel und Todesstoß des Todesgriffs; unter dem Körper.
var _grip_view: DeathGripView = null
## Der Kreis der Frostnova; unter dem Körper.
var _nova_view: FrostNovaView = null

@onready var _body: DeathknightBody = %Body
@onready var _health_bar: EntityHealthBar = %HealthBar
@onready var _shield_bar: EntityHealthBar = %ShieldBar
@onready var _cast_bar: EntityHealthBar = %CastBar
@onready var _telegraph: AreaTelegraph = %AreaTelegraph


func _ready() -> void:
	rng.randomize()
	_body.setup(config)
	_health_bar.setup(config.health_bar)
	_shield_bar.setup(config.shield_bar)
	_cast_bar.setup(config.cast_bar)
	_telegraph.setup(config.telegraph_color)
	_charge_view = DeathknightChargeView.new()
	_grip_view = DeathGripView.new()
	_nova_view = FrostNovaView.new()
	_charge_view.name = "ChargeView"
	_charge_view.setup(config.charge)
	_grip_view.name = "GripView"
	_grip_view.setup(config.death_grip)
	_nova_view.name = "NovaView"
	_nova_view.setup(config.frost_nova)
	for view: Node2D in [_nova_view, _charge_view, _grip_view]:
		add_child(view)
		move_child(view, _body.get_index())


## Beginnt den Kampf: Der Boss steht mit vollem Leben auf dieser Position (Mitte des Körpers).
func begin(start_position: Vector2) -> void:
	_state = DeathknightState.create(
		config,
		start_position,
		tier_modifiers.target_hp_multiplier,
		tier_modifiers.miss_heal_multiplier,
		_player_max_hp
	)
	_sync_body_and_bar()


## Das Profil der Figur beim Kampfstart: Ihr volles Leben bestimmt den Schaden der Frostnova.
func set_player_profile(profile: PlayerCombatProfile) -> void:
	_player_max_hp = profile.max_hp


func has_begun() -> bool:
	return _state != null


## Ein Frame: Der Deathknight läuft der Figur nach und greift an, die Zeit läuft für die Erneuerung
## des Schilds und für den Flächenzauber; die Arena färbt sich mit dem Zauber ein (`arena_size` ist
## die Fläche). Beginnt eine neue Phase, sagt er sie an. Gibt den Schaden an der Figur zurück:
## tödlich, wenn der Zauber in diesem Frame fertig wird. Ein Boss, der nicht begonnen hat oder
## besiegt ist, tut nichts.
func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	if _state == null or _state.is_defeated():
		return 0.0
	var damage_to_player := _state.advance(delta_ms, player, arena_size, rng)
	_announce_phase()
	_sync_body_and_bar()
	_telegraph.show_progress(_state.get_area_cast().get_progress(), arena_size)
	_charge_view.show_charge(_state.get_charge(), config.hitbox_radius)
	_grip_view.show_grip(_state.get_death_grip(), _state.get_position(), player.center)
	_nova_view.show_nova(_state.get_frost_nova(), arena_size)
	_body.show_state(
		DeathknightAnimation.choose(_state, config.look.stationary_speed_threshold),
		DeathknightAnimation.is_facing_right(_state, player.center)
	)
	return damage_to_player


## Schaden am Boss (der Feuerball der Spielfigur, Regel 9): Er trifft erst das Schild, der Rest das
## Leben; der Ritter zuckt (`hurt`). Bei 0 Leben ist er besiegt: Er stirbt (`death`, er bleibt
## liegen), die Leisten verschwinden, und `defeated` wird gemeldet (einmal).
func take_damage(amount: float) -> void:
	if _state == null:
		return
	_state.take_damage(amount)
	_sync_bars()
	if amount > 0.0:
		_body.play_hurt()
	if _state.is_defeated() and not _has_announced_defeat:
		_announce_defeat()


## Heilung bei Fehlschuss: `miss_count` Feuerbälle haben die Arena verlassen, ohne zu treffen.
func heal_on_player_miss(miss_count: int) -> void:
	if _state == null:
		return
	_state.heal_on_player_miss(miss_count)
	_sync_bars()


## Das Boss-Regeln-Fenster: Fähigkeiten, Phasen, Schild und Heilung mit den Zahlen der Config.
func build_rules_info() -> DungeonInfoData:
	return DeathknightInfoBuilder.build(config, info_ui)


## Die Ausweich-Prüfung mit den Werten der Config: Sturm, Todesstoß und Frostnova müssen für die
## Figur ohne Ausrüstung auszuweichen sein.
func find_feasibility_problems(baseline: PlayerBaseline) -> Array[String]:
	return DeathknightFeasibility.find_problems(config, baseline)


## Der Kollisionskreis des Boss: Er gilt für Kontaktschaden und Treffer des Feuerballs.
func get_hitbox() -> CircleHitbox:
	return _state.get_hitbox()


## Der Boss und, solange die Kette des Todesgriffs hängt, ihr Glied (leer nach dem Sieg).
func get_targets() -> Array[CombatTarget]:
	if _state == null:
		return []
	return _state.get_targets(BOSS_TARGET_ID)


## Schaden am Boss (seine Nummer) oder am Kettenglied.
func take_damage_on(target_id: int, amount: float) -> void:
	if _state == null:
		return
	if target_id == BOSS_TARGET_ID:
		take_damage(amount)
		return
	_state.take_damage_on(target_id, amount, BOSS_TARGET_ID)


func is_defeated() -> bool:
	return _state != null and _state.is_defeated()


## Ein Blink in der Fessel der Wut zerreißt nur die schwächste Kette, solange noch eine andere hält
## (`DeathGripAbility.holds_on_blink`): Die Figur bleibt dann stehen.
func _catch_blink() -> bool:
	if _state == null or _state.is_defeated():
		return false
	var grip := _state.get_death_grip()
	if not grip.holds_on_blink():
		return false
	_state.take_damage_on(grip.get_weakest_chain_id(), INF, BOSS_TARGET_ID)
	return true


## Das Leben des Boss oder eines Kettenglieds (0, wenn es gerissen ist).
func _get_target_life(target_id: int) -> float:
	if _state == null:
		return 0.0
	if target_id == BOSS_TARGET_ID:
		return _state.get_hp()
	for chain in _state.get_death_grip().get_chains():
		if chain.target_id == target_id:
			return chain.hp
	return 0.0


## Das Schild hat nur der Boss selbst.
func _get_shield_absorbed_total(target_id: int) -> float:
	if _state == null or target_id != BOSS_TARGET_ID:
		return 0.0
	return _state.get_shield().get_absorbed_total()


## Die Fessel des Todesgriffs hält die Figur fest (`null`: frei, auch vor dem Kampf und nach dem
## Sieg).
func get_player_constraint() -> PlayerConstraint:
	if _state == null or _state.is_defeated():
		return null
	return _state.get_player_constraint()


func get_hp_fraction() -> float:
	return _state.get_hp_fraction()


func get_max_hp() -> float:
	return _state.get_max_hp()


## Das Schild als Bruchteil des größten (0 bis 1; ohne Schild 0).
func get_shield_fraction() -> float:
	return _state.get_shield().get_fraction()


## Der Domain-Zustand (nur lesen; ändern darf ihn allein die Szene über `take_damage` und
## `heal_on_player_miss`).
func get_state() -> DeathknightState:
	return _state


## Der Körper des Boss.
func get_body() -> DeathknightBody:
	return _body


## Zeigt den Hitbox-Kreis (Action `debug_toggle`, nur im Debug-Build).
func set_debug_visible(should_show: bool) -> void:
	_body.set_hitbox_visible(should_show)


func is_debug_visible() -> bool:
	return _body.is_hitbox_visible()


## Körper und Leisten auf die Position des Boss.
func _sync_body_and_bar() -> void:
	_body.position = _state.get_position()
	_health_bar.position = _state.get_position()
	_shield_bar.position = _state.get_position()
	_cast_bar.position = _state.get_position()
	_sync_bars()


## Die Leisten zeigen Leben, Schild und Zauber; die Schildleiste steht nur da, wenn der Boss ein
## Schild hat (und, je nach Config, solange es nicht zerstört ist), die Zauberleiste, solange ein
## Zauber läuft oder fertig ist.
func _sync_bars() -> void:
	_health_bar.show_health(_state.get_hp(), _state.get_max_hp())
	var shield := _state.get_shield()
	_shield_bar.show_fraction(shield.get_fraction())
	_shield_bar.visible = (
		not _has_announced_defeat
		and shield.has_shield()
		and not (config.hides_shield_bar_when_broken and shield.is_broken())
	)
	var area_cast := _state.get_area_cast()
	_cast_bar.show_fraction(area_cast.get_progress())
	_cast_bar.visible = not _has_announced_defeat and area_cast.get_state() != AreaCast.State.IDLE


## Sagt jede neue Phase einmal an (die Arena zeigt den Text oben in der Mitte); übersprungene
## Phasen sagt er nicht an, nur die erreichte.
func _announce_phase() -> void:
	var phase := _state.get_phase()
	if phase == _announced_phase:
		return
	_announced_phase = phase
	if phase == BossPhase.Phase.TWO:
		announced.emit(info_ui.phase_two_announcement)
	elif phase == BossPhase.Phase.THREE:
		announced.emit(info_ui.phase_three_announcement)


func _announce_defeat() -> void:
	_has_announced_defeat = true
	_body.play_death()
	_health_bar.visible = false
	_shield_bar.visible = false
	_cast_bar.visible = false
	_telegraph.visible = false
	_charge_view.visible = false
	_grip_view.visible = false
	_nova_view.visible = false
	defeated.emit()
