class_name AccountSummary
extends RefCounted
## Die sechs Zahlen des Profils (AccountStatsPanel.tsx in TheIdle), aus dem Spielstand berechnet.
## In der Referenz kommen Gesamtlevel, gefertigte Ausrüstung, Boss-Versuche und -Siege aus einer
## Server-View (`AccountStatsViewRow`), die Kampf-Zähler aus `accountStats`. Lokal gibt es keine
## View: Das Gesamtlevel ist die Summe der Level von Schmelzen und Schmieden (Beschluss 37), die
## Boss-Zahlen sind die Summen über `boss_records` (Beschluss 9). Nach `from_save_data` wird das
## Objekt nie verändert.

## Summe der Skill-Level.
var total_level: int
## Gefertigte Ausrüstungsstücke.
var equipment_crafted_count: int
## Boss-Kämpfe, über alle Bosse.
var boss_attempts: int
## Gewonnene Boss-Kämpfe, über alle Bosse.
var boss_wins: int
## Verursachter Gesamtschaden aus Dungeon-Läufen und Boss-Kämpfen.
var total_damage_dealt: float
## Besiegte Dungeon-Gegner.
var dungeon_kill_count: int


static func from_save_data(save_data: SaveData) -> AccountSummary:
	var summary := AccountSummary.new()
	summary.total_level = save_data.skills.get_total_level()
	summary.equipment_crafted_count = save_data.account_stats.equipment_crafted_count
	summary.total_damage_dealt = save_data.account_stats.total_damage_dealt
	summary.dungeon_kill_count = save_data.account_stats.dungeon_kill_count
	for boss_record: BossRecord in save_data.boss_records.values():
		summary.boss_attempts += boss_record.attempts
		summary.boss_wins += boss_record.wins
	return summary
