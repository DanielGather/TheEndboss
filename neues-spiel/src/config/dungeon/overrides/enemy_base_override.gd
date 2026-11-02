class_name EnemyBaseOverride
extends ConfigOverride
## Überschreibt Basiswerte eines Gegners nur in einem Dungeon (`enemyOverrides[id].base`, ein
## `Partial<EnemyDef>` in PRD_Dungeon_Skalierung 6.2), ohne den Gegnertyp global zu ändern. Es sind
## nur Zahlenwerte überschreibbar; Sprites, Drops und Namen bleiben am Gegnertyp. Die Felder sind
## dieselben wie an den Gegnern (`EnemyDef` und Unterklassen); ein Feld, das der Gegner nicht hat
## (ein Pfeilschaden am Nahkämpfer), meldet `DungeonContent.validate()`. Die Überschreibung ist ihre
## eigenen Werte (`get_values` gibt sich selbst zurück). Beispiel: `hp = 25`,
## `overridden_fields = ["hp"]`.

@export_group("Allgemein")
## Leben. Wie `EnemyDef.hp`.
@export var hp: float = 0.0
## Tempo in Einheiten pro Sekunde. Wie `EnemyDef.move_speed_px`.
@export var move_speed_px: float = 0.0
## EXP des Orbs. Wie `EnemyDef.xp_reward`.
@export var xp_reward: int = 0

@export_group("Nahkämpfer")
## Schaden je Kontakt-Treffer. Wie `MeleeEnemyDef.contact_damage`.
@export var contact_damage: float = 0.0
## Zeit zwischen zwei Kontakt-Treffern in Millisekunden. Wie
## `MeleeEnemyDef.contact_damage_cooldown_ms`.
@export var contact_damage_cooldown_ms: float = 0.0

@export_group("Schütze")
## Schaden eines Pfeils. Wie `RangedEnemyDef.arrow_damage`.
@export var arrow_damage: float = 0.0
## Fluggeschwindigkeit des Pfeils in Einheiten pro Sekunde. Wie `RangedEnemyDef.arrow_speed_px`.
@export var arrow_speed_px: float = 0.0
## Zeit zwischen zwei Schüssen in Millisekunden. Wie `RangedEnemyDef.attack_cooldown_ms`.
@export var attack_cooldown_ms: float = 0.0

@export_group("Schütze und Magier")
## Abstand zur Figur in Einheiten. Wie `RangedEnemyDef.preferred_range_px` und
## `MageEnemyDef.preferred_range_px`.
@export var preferred_range_px: float = 0.0

@export_group("Magier")
## Schaden je Treffer des Strahls. Wie `MageEnemyDef.laser_damage`.
@export var laser_damage: float = 0.0
## Wie lange der Strahl aktiv ist, in Sekunden. Wie `MageEnemyDef.laser_duration_sec`.
@export var laser_duration_sec: float = 0.0
## Länge des Strahls in Einheiten. Wie `MageEnemyDef.laser_length_px`.
@export var laser_length_px: float = 0.0
## Breite des Strahls in Einheiten. Wie `MageEnemyDef.laser_width_px`.
@export var laser_width_px: float = 0.0
## Vorwarnzeit vor dem Strahl in Millisekunden. Wie `MageEnemyDef.laser_telegraph_ms`.
@export var laser_telegraph_ms: float = 0.0
## Pause nach dem Strahl in Millisekunden. Wie `MageEnemyDef.laser_cooldown_ms`.
@export var laser_cooldown_ms: float = 0.0
## Zeit zwischen zwei Treffern, während der Strahl aktiv ist, in Millisekunden. Wie
## `MageEnemyDef.laser_hit_interval_ms`.
@export var laser_hit_interval_ms: float = 0.0


func get_values() -> Resource:
	return self
