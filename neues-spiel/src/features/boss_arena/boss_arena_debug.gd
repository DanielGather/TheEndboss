class_name BossArenaDebug
extends RefCounted
## Die Debug-Knöpfe der Bosse und der Sprung im Kampf gegen den Archivar, aus `BossArena`
## ausgelagert, damit die Arena Platz behält. Nur im Debug-Build.

## Die Debug-Tasten des Warlock (Actions der InputMap) und was sie auslösen.
const WARLOCK_DEBUG_ACTIONS: Dictionary[StringName, WarlockBoss.DebugTrigger] = {
	&"debug_warlock_orb": WarlockBoss.DebugTrigger.ORB,
	&"debug_warlock_wall": WarlockBoss.DebugTrigger.WALL,
	&"debug_warlock_beams": WarlockBoss.DebugTrigger.BEAMS,
	&"debug_warlock_enrage": WarlockBoss.DebugTrigger.ENRAGE,
}


## Die Debug-Tasten des Warlock (7 Kugel, 8 Feuerwand, 9 Strahlenkreuz, 0 Wut): Sie lösen im
## Debug-Build den jeweiligen Angriff aus (`BossArena.trigger_warlock_debug` prüft Build und Kampf).
static func handle_warlock_input(arena: BossArena, event: InputEvent) -> void:
	for action in WARLOCK_DEBUG_ACTIONS:
		if event.is_action_pressed(action):
			arena.get_viewport().set_input_as_handled()
			arena.trigger_warlock_debug(WARLOCK_DEBUG_ACTIONS[action])
			return


## Gegen den Warlock Knöpfe unten rechts, gegen den Seelenhirten und den Archivar Tasten und Knöpfe
## für ihre Mechaniken und „Spieler unverwundbar“.
static func install(arena: BossArena, boss: BossCharacter, hud: CanvasLayer) -> void:
	if not arena.is_debug_build:
		return
	var toggle_invulnerable := func() -> void:
		arena.player_debug_invulnerable = not arena.player_debug_invulnerable
	if boss is WarlockBoss:
		var buttons := WarlockDebugButtons.new()
		buttons.trigger_requested.connect(arena.trigger_warlock_debug)
		hud.add_child(buttons)
	elif boss is SoulShepherdBoss:
		var controls := SoulShepherdDebugControls.new()
		controls.trigger_requested.connect(arena.trigger_soul_shepherd_debug)
		controls.invulnerability_toggle_requested.connect(toggle_invulnerable)
		hud.add_child(controls)
	elif boss is ArchivistBoss:
		var archivist := boss as ArchivistBoss
		var controls := ArchivistDebugControls.new()
		controls.setup(archivist.ui_config)
		controls.trigger_requested.connect(trigger_archivist.bind(arena))
		controls.invulnerability_toggle_requested.connect(toggle_invulnerable)
		archivist.debug_jumped.connect(controls.show_debug_run)
		hud.add_child(controls)


## Springt im Kampf gegen den Archivar oder zeigt die Lösung (nur im Debug-Build und im laufenden
## Kampf gegen ihn). Ein Kampf mit Sprung wird nicht gebucht; die Figur hat danach volles Leben und
## einen bereiten Blink, ist kurz unverwundbar und steht (außer beim Wut-Test) am Startpunkt.
static func trigger_archivist(
	trigger: ArchivistBoss.DebugTrigger, section: ArchivistSection.Section, arena: BossArena
) -> void:
	var boss := arena.get_boss() as ArchivistBoss
	var encounter := arena.get_encounter()
	var vitals := arena.get_player_vitals()
	if not arena.is_debug_build or boss == null:
		return
	if encounter.get_phase() != BossEncounter.Phase.RUNNING or not vitals.is_alive():
		return
	if not boss.trigger_debug(trigger, section):
		return
	encounter.used_debug_jump = true
	vitals.revive(1.0)
	vitals.grant_invulnerability(boss.ui_config.debug_jump_invulnerability_s * 1000.0)
	arena.get_blink().cooldown.start_ms(0.0)
	arena.player_hp_changed.emit(vitals.hp, vitals.max_hp)
	if ArchivistSection.moves_player(boss.get_state().get_section()):
		boss.request_player_relocation(arena.arena_config.get_player_start_position())


## Das Ergebnis eines Kampfs mit Sprung: nur der Bildschirm, nichts gebucht, keine Beute.
static func show_unbooked_result(
	screen: BossResultScreen, boss_id: String, is_victory: bool
) -> void:
	if is_victory:
		screen.show_victory(boss_id, null)
		return
	screen.show_defeat()
