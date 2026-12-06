# gdlint: disable=max-public-methods
# Die Schnittstelle aller Bosse zur Arena: jede Methode ein Haken, den die Arena aufruft.
@abstract class_name BossCharacter
extends Node2D
## Was die Boss-Arena von jedem Boss braucht (Warlock, Deathknight): Er beginnt den Kampf auf einer
## Position, bekommt jeden Frame das gedeckelte Delta und gibt den Schaden an der Figur zurück,
## nimmt Schaden und Heilung an, hat einen Kollisionskreis und meldet seinen Tod. Die Arena kennt
## nur diese Schnittstelle (Regel 3 gilt sinngemäß: Ein neuer Boss ändert die Arena nicht); was ein
## Boss sonst kann (Fähigkeiten, Phasen, Optik), steht in seiner eigenen Klasse. Die Wurzel sitzt im
## Ursprung der Arena, ihre Kinder haben Arena-Koordinaten.
##
## Ein Boss mit mehreren Zielen, einer Bewegungsgrenze für die Figur, eigenen Kontaktkreisen oder
## gebremster Heilung (PRD Seelenhirte, Abschnitt 6) überschreibt die Funktionen unter
## `get_targets`; ihr Standard ist das Verhalten von Warlock und Deathknight.

## Der Boss hat 0 Leben (einmal je Kampf). Die Arena meldet daraufhin den Sieg.
signal defeated
## Der Boss möchte die Kamera wackeln lassen (Stärke in Pixeln, Dauer in Millisekunden); die Arena
## verbindet es für jeden Boss mit ihrer Kamera.
signal shake_requested(shake_px: float, shake_ms: float)
## Der Boss sagt eine Mechanik an (kurzer Text); die Arena zeigt ihn oben in der Mitte.
signal announced(text: String)

## Die Nummer des Boss selbst in `get_targets` (Standard: sein einziges Ziel).
const BOSS_TARGET_ID: int = 0

## Die Zufallsquelle des Boss (Regel 5: als Parameter der Domain, nicht `randf()`). Ein Boss, der
## würfelt, sät sie in `_ready()` aus dem Zufall; ein Test setzt einen mit festem Seed (vor
## `begin`).
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Was die Stufe des Kampfs ändert (PRD Balancing-Leiter 7); die Arena setzt sie vor `begin`. Der
## Boss liest daraus das Leben seiner Ziele und die Heilung bei Fehlschuss; Tempo, Schaden und
## Heilung der Figur wendet die Arena selbst an.
var tier_modifiers: BossTierModifiers = BossTierModifiers.neutral()

## Beginnt den Kampf: Der Boss steht mit vollem Leben auf dieser Position (Mitte des Körpers).
@abstract func begin(start_position: Vector2) -> void

## Ein Frame des Boss. `delta_ms` ist das auf `max_frame_delta_ms` gedeckelte Delta, `player` die
## Hitbox der Figur, `arena_size` die Größe der Arena. Gibt den gesamten Schaden an der Figur in
## diesem Frame zurück; ihn wendet die Arena an. Ein Boss, der nicht begonnen hat oder besiegt ist,
## tut nichts (Schaden 0).
@abstract func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float

## Schaden am Boss (der Feuerball der Spielfigur, Regel 9). Bei 0 Leben ist er besiegt und meldet
## `defeated` (einmal).
@abstract func take_damage(amount: float) -> void

## Heilung bei Fehlschuss: `miss_count` Feuerbälle haben die Arena verlassen, ohne zu treffen.
@abstract func heal_on_player_miss(miss_count: int) -> void

## Der Kollisionskreis des Boss: Er gilt für Kontaktschaden und Treffer des Feuerballs.
@abstract func get_hitbox() -> CircleHitbox

@abstract func is_defeated() -> bool


## Wie viele Ziele in diesem Kampf besiegt wurden (der Boss und seine Nebenziele). Im Boss-Kampf
## richtet nur der Feuerball Schaden an, also zählen sie als Feuerball-Kills (PRD
## Feuerball-Talentbaum, Entscheidung „Boss-Kampf“). Ohne Nebenziele: 1 nach dem Sieg, sonst 0.
func get_kill_count() -> int:
	return 1 if is_defeated() else 0


## Kann der Boss gerade getroffen werden? Ein Boss, der ausgeblendet ist (das Strahlenkreuz des
## Warlock), ist kein Ziel des Feuerballs und macht keinen Kontaktschaden.
func is_targetable() -> bool:
	return true


## Das Leben als Bruchteil des vollen Lebens (0 bis 1).
@abstract func get_hp_fraction() -> float

@abstract func get_max_hp() -> float

## Zeigt die Hitboxen des Boss (Action `debug_toggle`, nur im Debug-Build).
@abstract func set_debug_visible(should_show: bool) -> void


## Alle Ziele, die der Feuerball gerade treffen kann. Standard: nur der Boss selbst (leer, wenn er
## besiegt oder nicht treffbar ist).
func get_targets() -> Array[CombatTarget]:
	if is_defeated() or not is_targetable():
		return []
	return [CombatTarget.create(BOSS_TARGET_ID, get_hitbox(), CombatTarget.Kind.BOSS)]


## Schaden an einem bestimmten Ziel aus `get_targets`. Standard: leitet an `take_damage` weiter.
func take_damage_on(_target_id: int, amount: float) -> void:
	take_damage(amount)


## Was das Ziel `target_id` gerade aushält (PRD Damage-Meter A2): sein Leben, was sein Schild bisher
## geschluckt hat, und die besiegten Ziele des Kampfs (`get_kill_count`). Die Arena misst es vor und
## nach jedem Treffer. Ein Boss mit Nebenzielen oder Schild überschreibt `_get_target_life` und
## `_get_shield_absorbed_total`.
func get_target_health(target_id: int) -> TargetHealth:
	return TargetHealth.create(
		_get_target_life(target_id), _get_shield_absorbed_total(target_id), get_kill_count()
	)


## Das Leben des Ziels; 0, wenn es das Ziel nicht (mehr) gibt. Standard: das Leben des Boss, denn
## `take_damage_on` gibt jeden Treffer an `take_damage`.
func _get_target_life(_target_id: int) -> float:
	return get_hp_fraction() * get_max_hp()


## Was das Schild des Ziels in diesem Kampf insgesamt geschluckt hat (zählt im Damage-Meter mit,
## E12). Standard: kein Schild.
func _get_shield_absorbed_total(_target_id: int) -> float:
	return 0.0


## Schränkt die Bewegung der Spielfigur ein (Knochengefängnis). Standard: `null` = frei.
func get_player_constraint() -> PlayerConstraint:
	return null


## Der begehbare Boden (Abgrund und Wände). Standard: `null` = das ganze Rechteck ist Boden.
func get_floor() -> ArenaFloor:
	return null


## Wo sich die Figur gerade bewegen darf (Weltkoordinaten). Standard: die Arena.
func get_play_rect(arena_size: Vector2) -> Rect2:
	return Rect2(Vector2.ZERO, arena_size)


## Was die Kamera zeigt. Standard: die Arena. Die Arena setzt jeden Frame Position (Mitte) und Zoom
## (Einpassen) danach.
func get_camera_rect(arena_size: Vector2) -> Rect2:
	return Rect2(Vector2.ZERO, arena_size)


## Treffer mit Prozent-Schaden oder tödlich seit dem letzten Abholen. Standard: keine.
func pull_mechanic_hits() -> Array[MechanicHit]:
	return []


## Der Boss setzt die Figur an einen anderen Ort (Sturz, Fall in den Korridor). Standard:
## `Vector2.INF` = nicht versetzen. Der Ort ist die Körpermitte (`position`).
func pull_player_relocation() -> Vector2:
	return Vector2.INF


## Die Figur blinkt: Hält der Boss sie dabei fest, bleibt sie stehen (`true`), und der Blink wirkt
## nur auf ihn (die Fessel des Deathknight verliert eine Kette, Wunsch von Daniel vom 21.11.2026).
## Ein Boss überschreibt dafür `_catch_blink`; Standard: Der Blink springt wie immer.
func catch_blink() -> bool:
	return _catch_blink()


func _catch_blink() -> bool:
	return false


## Kreise, die Kontaktschaden machen. Standard: der Boss selbst (keiner, wenn er besiegt oder nicht
## treffbar ist).
func get_contact_hitboxes() -> Array[CircleHitbox]:
	if is_defeated() or not is_targetable():
		return []
	return [get_hitbox()]


## Heilt dieser Boss bei einem Fehlschuss (`heal_on_player_miss`)? Standard: ja (Warlock,
## Deathknight).
func heals_on_player_miss() -> bool:
	return true


## Die Arena übergibt vor `begin` das Profil der Spielfigur (Skalierung mit der Ausrüstung).
## Standard: tut nichts.
func set_player_profile(_profile: PlayerCombatProfile) -> void:
	pass


## Wehrt dieses Ziel den Treffer ab (es ist gerade immun)? Dann gibt der Boss den Text zurück, den
## die Arena statt einer Schadenszahl zeigt (sie zählt weder Schaden noch Lebensraub), und zeigt
## seine Abwehr selbst. Standard: "" (kein Abwehren).
func deflect_hit(_target_id: int, _hit_position: Vector2) -> String:
	return ""


## Ein Feuerball der Figur hat dieses Ziel getroffen (kein Kunstwerk-Effekt), vor `deflect_hit`.
## Standard: tut nichts.
func register_fireball_hit(_target_id: int) -> void:
	pass


## Mit welchem Faktor ein Treffer dieses Ziel gerade trifft (z. B. der erschöpfte Seelenhirte 1,5,
## der Warlock im Strahlenkreuz der Wut weniger). Der Boss wendet ihn in `take_damage_on` selbst an;
## die Arena braucht ihn für Schadenszahl, verursachten Schaden und Lebensraub. Standard: 1.
func get_damage_taken_multiplier(_target_id: int) -> float:
	return 1.0


## Die Lebensleiste des Bosses (die Frostleiste hängt darunter, PRD Elemente und Zustände 6.6):
## der eindeutige Knoten `%HealthBar` seiner Szene (alle Bosse haben ihn), sonst `null`.
func get_health_bar() -> EntityHealthBar:
	return get_node_or_null(^"%HealthBar") as EntityHealthBar


## Das Sprite des Körpers, auf dem die Zustände zu sehen sind (PRD Elemente und Zustände 6.5): der
## erste Knoten „Sprite“ unter dem Boss (alle Körper haben einen), sonst `null`.
func get_body_sprite() -> CanvasItem:
	return find_child("Sprite", true, false) as CanvasItem


## Faktor auf Regeneration und Lebensraub der Spielfigur in diesem Frame. Standard: 1 (voll).
func get_player_healing_multiplier() -> float:
	return 1.0


## Der Inhalt seines Regeln-Fensters (Regel 12), das der Knopf im Pausenmenü öffnet. Standard:
## `null` = kein Fenster, kein Knopf (Deathknight).
func build_rules_info() -> DungeonInfoData:
	return null


## Welcher Mechanik dieses Bosses die Figur ohne Ausrüstung nicht ausweichen kann (PRD Seelenhirte,
## Abschnitt 12); die Arena meldet es beim Kampfstart als Fehler. Standard: nichts.
func find_feasibility_problems(_baseline: PlayerBaseline) -> Array[String]:
	return []
