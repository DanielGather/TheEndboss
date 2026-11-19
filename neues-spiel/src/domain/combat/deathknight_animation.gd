class_name DeathknightAnimation
extends RefCounted
## Welchen Clip der Deathknight zeigt und wohin er schaut (PRD Boss2_Deathknight, Sprite von Daniel
## 19.11.2026), aus dem Zustand des Kampfes: Tod vor allem, dann die laufende Fähigkeit (Frostnova,
## Todesgriff, Sturmangriff), sonst Laufen oder Stehen. Treffer (`hurt`) spielt der Körper selbst,
## weil sie kein Zustand sind. Reine Funktionen (Regel 5); die Namen der Clips stehen in der
## `DeathknightLook`.

## Was der Körper gerade zeigt.
enum State {
	IDLE,
	WALK,
	CHARGE_WINDUP,
	CHARGE_DASH,
	CHARGE_RECOVERY,
	GRIP_AIM,
	GRIP_THROW,
	NOVA,
	DEATH,
}


## Der Zustand für diesen Boss; unter `stationary_speed_threshold` steht er.
static func choose(boss: DeathknightState, stationary_speed_threshold: float) -> State:
	if boss.is_defeated():
		return State.DEATH
	if boss.get_frost_nova().is_busy():
		return State.NOVA
	# Gefesselt hält er die Kette und steht.
	var grip_states: Dictionary[DeathGripAbility.State, State] = {
		DeathGripAbility.State.AIMING: State.GRIP_AIM,
		DeathGripAbility.State.FLYING: State.GRIP_THROW,
		DeathGripAbility.State.BOUND: State.IDLE,
	}
	var grip_state := boss.get_death_grip().get_state()
	if grip_states.has(grip_state):
		return grip_states[grip_state]
	var charge_states: Dictionary[DeathknightCharge.State, State] = {
		DeathknightCharge.State.WINDUP: State.CHARGE_WINDUP,
		DeathknightCharge.State.DASHING: State.CHARGE_DASH,
		DeathknightCharge.State.RECOVERY: State.CHARGE_RECOVERY,
	}
	var charge_state := boss.get_charge().get_state()
	if charge_states.has(charge_state):
		return charge_states[charge_state]
	return State.WALK if boss.get_velocity().length() > stationary_speed_threshold else State.IDLE


## Schaut er nach rechts? Im Sturm und in der Warnung davor in Sturmrichtung, sonst zur Figur.
static func is_facing_right(boss: DeathknightState, player_center: Vector2) -> bool:
	var charge := boss.get_charge()
	if charge.get_state() != DeathknightCharge.State.IDLE:
		return charge.get_end().x >= charge.get_origin().x
	return player_center.x >= boss.get_position().x


## Der Name des Clips in der `DeathknightLook`.
static func get_clip_name(state: State) -> StringName:
	var names: Dictionary[State, StringName] = {
		State.IDLE: DeathknightLook.CLIP_IDLE,
		State.WALK: DeathknightLook.CLIP_WALK,
		State.CHARGE_WINDUP: DeathknightLook.CLIP_CHARGE_WINDUP,
		State.CHARGE_DASH: DeathknightLook.CLIP_CHARGE_DASH,
		State.CHARGE_RECOVERY: DeathknightLook.CLIP_CHARGE_RECOVERY,
		State.GRIP_AIM: DeathknightLook.CLIP_GRIP_AIM,
		State.GRIP_THROW: DeathknightLook.CLIP_GRIP_THROW,
		State.NOVA: DeathknightLook.CLIP_NOVA,
		State.DEATH: DeathknightLook.CLIP_DEATH,
	}
	return names[state]
