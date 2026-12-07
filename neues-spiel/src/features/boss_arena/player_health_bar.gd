class_name PlayerHealthBar
extends EntityHealthBar
## Die Lebensleiste über der Spielfigur, im Dungeon und in der Arena (PRD Barriere, Schwarzglut und
## Verderben 4.3): folgt der Figur, zeigt das Leben und darüber die Barriere (`BarrierStrip`); die
## Hülle um die Figur (`BarrierShell` der `PlayerCharacter`) bekommt dieselbe Lesart
## (`BarrierDisplay`). Ändert sich die gezeigte Barriere, meldet sie es (`barrier_changed`, das HUD
## des Dungeons hört zu). Ohne Barriere bleibt alles davon unsichtbar. Mit Am Abgrund zeigt sie die
## Grenze des Lebens als Marke (PRD Berufungen und Passivbaum F4). Brennt die Figur (Selbstbrand des
## Glutträgers, PRD Boss-Ressourcen und Unikate 5.4), brennt die Kante der Leiste (`SelfBurnEdge`)
## und die Figur trägt Glut (`SelfBurnEmbers`); beginnt oder endet der Brand, meldet sie es
## (`self_burn_changed`, die Lebensleiste im HUD des Dungeons hört zu).

## Die gezeigte Barriere (aufgerundet) oder ihr Maximum (gerundet) hat sich geändert.
signal barrier_changed(barrier: float, max_barrier: float)
## Die Figur beginnt zu brennen oder hört auf (Selbstbrand).
signal self_burn_changed(is_burning: bool)

## Farbe und Aussehen der Barriere (dieselbe .tres wie `PlayerCombatConfig.barrier`).
@export var barrier_config: BarrierConfig

var _display: BarrierDisplay = BarrierDisplay.new()
var _reported: Vector2 = Vector2(-1.0, -1.0)
## Für welches Leben `_has_self_burn` gilt (die Regeln stehen für einen Lauf fest).
var _burn_source: PlayerVitals = null
var _has_self_burn: bool = false
var _reported_burn: bool = false

@onready var _strip: BarrierStrip = %BarrierStrip
@onready var _burn_edge: SelfBurnEdge = %SelfBurnEdge
@onready var _burn_embers: SelfBurnEmbers = %SelfBurnEmbers


## Ein Bild: Lage auf der Körpermitte der Figur, Leben, Barriere-Balken und Hülle.
func follow(player: PlayerCharacter, vitals: PlayerVitals) -> void:
	position = player.position
	show_health(vitals.hp, vitals.max_hp)
	var life_cap := vitals.get_rules().get_life_cap()
	show_life_cap(life_cap.get_cap_ratio() if life_cap != null else 1.0)
	var cue := _display.observe(vitals.barrier, vitals.max_barrier, vitals.is_alive())
	if not _strip.has_look():
		_strip.setup(barrier_config, _config, get_bar_rect())
	_strip.visible = _display.is_shown()
	if _display.is_shown():
		_strip.show_barrier(vitals.barrier, _display.get_fraction())
	player.get_barrier_shell().show_display(_display, cue, barrier_config)
	_report(vitals)
	_show_self_burn(vitals)


func get_barrier_strip() -> BarrierStrip:
	return _strip


func get_self_burn_edge() -> SelfBurnEdge:
	return _burn_edge


func get_self_burn_embers() -> SelfBurnEmbers:
	return _burn_embers


## Kante und Glut, solange die lebende Figur eine Selbstbrand-Regel hat.
func _show_self_burn(vitals: PlayerVitals) -> void:
	if vitals != _burn_source:
		_burn_source = vitals
		_has_self_burn = SelfBurnRule.total_share(vitals.get_rules().get_rules()) > 0.0
	var is_burning := _has_self_burn and vitals.is_alive()
	_burn_edge.show_burn(is_burning, get_bar_rect(), get_fraction())
	_burn_embers.show_burn(is_burning)
	if is_burning != _reported_burn:
		_reported_burn = is_burning
		self_burn_changed.emit(is_burning)


func _report(vitals: PlayerVitals) -> void:
	var shown_barrier := float(ceili(vitals.barrier)) if _display.is_shown() else 0.0
	var shown_max := float(roundi(vitals.max_barrier)) if _display.is_shown() else 0.0
	var reading := Vector2(shown_barrier, shown_max)
	if reading == _reported:
		return
	_reported = reading
	barrier_changed.emit(shown_barrier, shown_max)
