class_name BossEntry
extends Resource
## Ein Eintrag der Boss-Auswahl: welcher Boss (die ID aus `GameContent.boss_encounters`, dort stehen
## auch sein Name und sein Ergebnis) und welche Arena-Szene seinen Kampf zeigt. Neu, ohne Vorbild in
## TheIdle.

@export_group("Boss")
## Die ID des Boss, dieselbe wie `BossEncounterConfig.boss_id` seiner Arena.
@export var boss_id: String = ""
## Die Arena dieses Boss: eine Szene mit der Wurzel `BossArena`.
@export var arena_scene: PackedScene = null
