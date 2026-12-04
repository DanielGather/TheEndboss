class_name RuneMineConfig
extends AbilityDef
## Die Runenmine (PRD Zauber, Auslöser, Runenwörter 4.4), ein Start-Zauber der gleichnamigen
## Fertigkeits-Rune: Fallen, die liegen, scharf werden und bei Berührung explodieren. Die Grundwerte
## stehen in `AbilityDef`: `base_damage_factor` ist der Schaden einer Explosion an jedem Gegner
## darin als Vielfaches des Basiswerts von `attack_damage`, `base_cooldown_ms` der Takt des Legens
## (ein Wurf; Abklingzeitverringerung und Pulsieren verkürzen ihn), `base_range_px` die Wurfweite
## im Boss-Kampf; `projectile_speed_px` liest sie nicht (0). Krit und Lebensraub kommen aus den
## Endwerten (Regel 9). Der Umkreis der Explosion wächst mit Wirkungsbereich und Flächen-Runen. Die
## Akzentfarbe (Regel 14) trägt die Fertigkeits-Rune (`SkillRuneDef`).

@export_group("Minen")
## Höchstens so viele Minen liegen zugleich; eine weitere lässt die älteste zünden (mindestens 1).
## Beispiel: 6.
@export var max_mines: int = 6
## So viele Millisekunden nach dem Legen ist eine Mine scharf (ab 0). Beispiel: 400.
@export var arm_ms: float = 400.0
## Umkreis der Explosion vor Wirkungsbereich und Runen (größer als 0). Beispiel: 110.
@export var explosion_radius_px: float = 110.0
## Kontaktkreis einer Mine: Berührt ihn der Trefferkreis eines Gegners, zündet die scharfe Mine
## (größer als 0); unabhängig vom gezeichneten Zeichen. Beispiel: 22.
@export var trigger_radius_px: float = 22.0

@export_group("Boss-Kampf")
## Nach so vielen Millisekunden zündet eine geworfene Mine im Boss-Kampf von selbst (größer als
## `arm_ms`). Beispiel: 4000.
@export var arena_fuse_ms: float = 4000.0

@export_group("Optik (vorläufig)")
## Radius des gezeichneten Runenzeichens (größer als 0).
@export var mine_radius_px: float = 14.0
## Farbe einer Mine, die noch nicht scharf ist.
@export var unarmed_color: Color = Color(0.85, 0.45, 0.25, 0.55)
## Farbe einer scharfen Mine.
@export var armed_color: Color = Color(1.0, 0.42, 0.2, 0.95)
## Farbe der Explosion.
@export var explosion_color: Color = Color(1.0, 0.5, 0.2, 0.75)
## Wie lange eine Explosion zu sehen ist, in Millisekunden (größer als 0).
@export var explosion_ms: float = 220.0


## Prüft sich selbst (Regel 8) samt der Grundwerte. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems := super.validate()
	for positive_name: String in [
		"explosion_radius_px", "trigger_radius_px", "mine_radius_px", "explosion_ms"
	]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	problems.append_array(ConfigChecks.find_non_negative_problems("arm_ms", arm_ms))
	if max_mines < 1:
		problems.append("max_mines muss mindestens 1 sein.")
	if arena_fuse_ms <= arm_ms:
		problems.append("arena_fuse_ms muss größer als arm_ms sein.")
	if traits != null and traits.tags & AbilityTag.Tag.TRAP == 0:
		problems.append("traits.tags braucht das Tag Falle.")
	return problems
