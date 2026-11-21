class_name BossEntry
extends Resource
## Ein Eintrag der Boss-Auswahl: welcher Boss (die ID aus `GameContent.boss_encounters`, dort stehen
## auch sein Name und sein Ergebnis), welche Arena-Szene seinen Kampf zeigt und wie seine Kachel
## aussieht (PRD UI-Überarbeitung, Etappe 5). Neu, ohne Vorbild in TheIdle.

@export_group("Boss")
## Die ID des Boss, dieselbe wie `BossEncounterConfig.boss_id` seiner Arena.
@export var boss_id: String = ""
## Die Arena dieses Boss: eine Szene mit der Wurzel `BossArena`.
@export var arena_scene: PackedScene = null
## Steht der Boss in der Auswahl? Aus: Er erscheint nicht, die anderen Bosse bleiben
## (Feature-Schalter).
@export var enabled: bool = true

@export_group("Kachel")
## Die Akzentfarbe des Bosses (Regel 14): Schein hinter seinem Bild. Deckend, passend zum Bild und
## klar verschieden von den anderen Bossen.
@export var accent_color: Color = Color.WHITE
## Das Bild auf der Kachel: ein Clip der Figur; es ruht auf dem ersten Bild und spielt bei Hover.
@export var portrait: SpriteClipDef = null
## Bildgröße des Sheets in Pixeln (quadratisch, wie in der Aussehen-Config des Bosses).
@export var portrait_frame_size: int = 100
## Vergrößerung des Bildes auf der Kachel: ganzzahlig bleibt es scharf. Die Sheets haben viel
## leeren Rand; was über den Bildbereich hinausragt, wird abgeschnitten. Mindestens 1.
@export var portrait_scale: float = 3.0


## Die Regeln des Kampfes (Angriffe, Phasen, Adds) für das Detailfenster der Boss-Auswahl, ohne die
## Arena zu starten: Arena und Boss werden nur gebaut, nicht in den Baum gehängt, und gleich wieder
## freigegeben. Die Werte stehen so nur an einer Stelle (in der Szene des Bosses). null = der Boss
## hat keine Regeln.
func build_rules_info() -> DungeonInfoData:
	var arena := arena_scene.instantiate() as BossArena
	var boss := arena.boss_scene.instantiate() as BossCharacter
	var rules := boss.build_rules_info()
	boss.free()
	arena.free()
	return rules
