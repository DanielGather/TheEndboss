class_name FakeMultiTargetBoss
extends MinimalTestBoss
## Ein Test-Boss, der alle erweiterbaren Funktionen von `BossCharacter` mit Werten des Tests
## beantwortet: mehrere Ziele, Bewegungsgrenze, Kontaktkreise, Heilung bei Fehlschuss, Heilfaktor.
## Er merkt sich Schaden je Ziel und das Profil der Spielfigur.

var targets: Array[CombatTarget] = []
var damage_by_target: Dictionary[int, float] = {}
var constraint: PlayerConstraint = null
var contact_hitboxes: Array[CircleHitbox] = []
var heals_on_miss: bool = true
var healing_multiplier: float = 1.0
var profile: PlayerCombatProfile = null
## Hatte er das Profil schon, als der Kampf begann?
var had_profile_at_begin: bool = false
## Der Text, mit dem er Treffer abwehrt ("" = er wehrt nicht ab), und die abgewehrten Nummern.
var deflection_text: String = ""
var deflected_ids: Array[int] = []
## Mit welchem Faktor ein Treffer ihn trifft (der erschöpfte Seelenhirte: 1,5).
var damage_taken_multiplier: float = 1.0
## Das Delta des letzten Frames, das die Arena ihm gab (Zustände verlangsamen ihn nicht).
var last_delta_ms: float = 0.0
## Leben je Ziel für das Damage-Meter (ein Treffer senkt es; fehlt ein Ziel, hat es kein Leben).
var life_by_target: Dictionary[int, float] = {}


func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	last_delta_ms = delta_ms
	return super.advance(delta_ms, player, arena_size)


func begin(start_position: Vector2) -> void:
	had_profile_at_begin = profile != null
	super.begin(start_position)


func get_targets() -> Array[CombatTarget]:
	return targets


func take_damage_on(target_id: int, amount: float) -> void:
	damage_by_target[target_id] = damage_by_target.get(target_id, 0.0) + amount
	if life_by_target.has(target_id):
		life_by_target[target_id] = maxf(0.0, life_by_target[target_id] - amount)


func _get_target_life(target_id: int) -> float:
	return life_by_target.get(target_id, 0.0)


func get_damage_taken_multiplier(_target_id: int) -> float:
	return damage_taken_multiplier


func get_player_constraint() -> PlayerConstraint:
	return constraint


func get_contact_hitboxes() -> Array[CircleHitbox]:
	return contact_hitboxes


func heals_on_player_miss() -> bool:
	return heals_on_miss


func set_player_profile(player_profile: PlayerCombatProfile) -> void:
	profile = player_profile


func get_player_healing_multiplier() -> float:
	return healing_multiplier


func deflect_hit(target_id: int, _hit_position: Vector2) -> String:
	if deflection_text != "":
		deflected_ids.append(target_id)
	return deflection_text
