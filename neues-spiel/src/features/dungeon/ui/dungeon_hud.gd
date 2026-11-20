class_name DungeonHud
extends Control
## Das HUD eines laufenden Dungeons (DungeonHud.tsx in TheIdle): links oben das Leben als Leiste
## ("HP: 87 / 100"), darunter groß die Laufzeit, die Welle, die Kills, (neu) die lebenden Gegner und
## die eingesammelten Truhen (sobald es eine gibt); daneben die EXP-Leiste mit Level ("Level 2 · 3 /
## 15 EXP"); unten ein Hinweis auf die Pause. Es fängt keine Klicks.
##
## Ein Baustein: Er kennt weder den `GameState` noch die Welt. Die Welt sagt ihm, was zu zeigen ist
## (`show_hp`, `show_run`); der Lauf (`DungeonRun`) wird nur gelesen. Der Nachlauf der Lebensleiste
## und der Puls der EXP-Leiste der Referenz kommen mit Phase 9 (Effekte).

## Die Texte des HUD.
@export var ui_config: DungeonUiConfig

var _banner_serial: int = 0

@onready var _hp_bar: LabeledProgressBar = %HpBar
@onready var _xp_bar: LabeledProgressBar = %XpBar
@onready var _debuff_indicator: DebuffIndicator = %DebuffIndicator
@onready var _banner_label: Label = %BannerLabel
@onready var _tier_label: Label = %TierLabel
@onready var _time_label: Label = %TimeLabel
@onready var _kills_label: Label = %KillsLabel
@onready var _enemies_label: Label = %EnemiesLabel
@onready var _chests_label: Label = %ChestsLabel


## Das Leben: aufgerundet (wie `Math.ceil` der Referenz: 0,4 Leben sind noch "1"), das Maximum
## gerundet; die Leiste ist leer, solange es kein Maximum gibt.
func show_hp(hp: float, max_hp: float) -> void:
	var fraction := hp / max_hp if max_hp > 0.0 else 0.0
	_hp_bar.show_progress(
		fraction, ui_config.hp_format.format({"hp": str(ceili(hp)), "max_hp": str(roundi(max_hp))})
	)


## Zeigt die Heilungsreduktion neben dem Lebensbalken (Zeichen, ablaufender Ring, Stärke) und gibt
## dem Lebensbalken einen Rand in ihrer Farbe; `null` blendet beides aus.
func show_debuff(debuff: ActiveDebuff) -> void:
	if debuff == null:
		_debuff_indicator.hide_debuff()
		_hp_bar.clear_border()
		return
	_debuff_indicator.show_debuff(debuff)
	_hp_bar.show_border(debuff.def.tint_color, ui_config.debuff_hp_border_px)


## Zeigt einen Hinweis (Welle, Druckphase) für `banner_duration_ms`; ein neuer ersetzt den alten.
func show_banner(text: String) -> void:
	_banner_label.text = text
	_banner_label.visible = true
	_banner_serial += 1
	var shown_serial := _banner_serial
	await get_tree().create_timer(ui_config.banner_duration_ms / 1000.0).timeout
	if shown_serial == _banner_serial:
		_banner_label.visible = false


## Der Text des Hinweises, solange er zu sehen ist; sonst leer.
func get_banner_text() -> String:
	return _banner_label.text if _banner_label.visible else ""


## Dungeon und Stufe des Laufs (PRD_Dungeon_Skalierung 14.3).
func show_tier(dungeon_name: String, tier: int) -> void:
	_tier_label.text = ui_config.tier_format.format({"dungeon": dungeon_name, "tier": str(tier)})


## Zeit, Welle, Kills, lebende Gegner und EXP des Laufs.
func show_run(run: DungeonRun, alive_enemy_count: int) -> void:
	var leveling := run.get_leveling()
	var threshold := leveling.get_xp_threshold()
	var xp_values: Dictionary[String, String] = {
		"level": str(leveling.get_level()),
		"xp": str(leveling.get_xp()),
		"threshold": str(threshold),
	}
	var xp_fraction := float(leveling.get_xp()) / threshold if threshold > 0 else 0.0
	_xp_bar.show_progress(xp_fraction, ui_config.xp_format.format(xp_values))
	_time_label.text = ui_config.time_format.format(
		{"time": ElapsedTimeFormat.format_elapsed(run.get_elapsed_seconds())}
	)
	_kills_label.text = ui_config.kills_format.format({"kills": str(run.get_kills())})
	_enemies_label.text = ui_config.enemies_format.format({"enemies": str(alive_enemy_count)})


## Die eingesammelten Truhen; ohne eine bleibt die Zeile weg.
func show_chests(collected_count: int) -> void:
	_chests_label.visible = collected_count > 0
	_chests_label.text = ui_config.chests_format.format({"chests": str(collected_count)})


## Der Truhen-Zähler (Ziel der eingesammelten Truhe, die zu ihm fliegt).
func get_chest_counter() -> Label:
	return _chests_label
