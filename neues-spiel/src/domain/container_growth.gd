class_name ContainerGrowth
extends RefCounted
## Zusätzliche Zeilen der Container über ihre Größe aus der Config hinaus (PRD Gold 3.4): gekaufte
## Ausbauten von Taschen und Lager, Boss-Siege für das aktive Raster.
## Wird aus dem Spielstand abgeleitet, nie
## gespeichert; `ItemHoldings.growth` trägt sie, damit jede Platzprüfung die echte Größe kennt. Nach
## `create` nie verändert.

## Zusätzliche Zeilen des aktiven Rasters.
var active_rows: int = 0
## Zusätzliche Zeilen des Lagers.
var storage_rows: int = 0
## Zusätzliche Zeilen je Tasche (Instanz-ID -> Zeilen).
var bag_rows: Dictionary[String, int] = {}


static func create(
	extra_active_rows: int, extra_storage_rows: int, extra_bag_rows: Dictionary[String, int] = {}
) -> ContainerGrowth:
	var growth := ContainerGrowth.new()
	growth.active_rows = extra_active_rows
	growth.storage_rows = extra_storage_rows
	growth.bag_rows = extra_bag_rows.duplicate()
	return growth


static func create_empty() -> ContainerGrowth:
	return create(0, 0)


## Die Zeilen aus den Boss-Siegen und Ausbauten dieses Spielstands. Stufen über der letzten zählen
## wie die letzte; ohne `SpaceUpgradeConfig` gibt es keine Ausbauten.
static func derive(save_data: SaveData, game_content: GameContent) -> ContainerGrowth:
	var extra_active_rows := ActiveGridGrowth.get_rows(
		save_data.boss_records, game_content.inventory_grid_config.active_grid_growth
	)
	var space := SpaceUpgrade.get_config(game_content)
	if space == null:
		return create(extra_active_rows, 0)
	var economy := save_data.meta_progression.economy
	var rows: Dictionary[String, int] = {}
	for bag_id in economy.bag_upgrades:
		var bag_level := mini(economy.bag_upgrades[bag_id], space.bag_prices.size())
		rows[bag_id] = bag_level * space.bag_rows_per_level
	var storage_level := mini(economy.storage_upgrade_level, space.storage_prices.size())
	return create(extra_active_rows, storage_level * space.storage_rows_per_level, rows)


## Dieser Besitz mit diesen zusätzlichen Zeilen.
func apply_to(holdings: ItemHoldings) -> ItemHoldings:
	return ItemHoldings.create(
		holdings.active_grid,
		holdings.storage_grid,
		holdings.bag_contents,
		holdings.next_stack_number,
		self
	)


func equals(other: ContainerGrowth) -> bool:
	return (
		active_rows == other.active_rows
		and storage_rows == other.storage_rows
		and bag_rows == other.bag_rows
	)


## Die zusätzlichen Zeilen dieses Rasters.
func get_grid_rows(grid_name: GridLayouts.GridName) -> int:
	return active_rows if grid_name == GridLayouts.GridName.ACTIVE else storage_rows


## Die Tasche mit ihren zusätzlichen Zeilen (ohne Ausbau dieselbe Definition; die geteilte Resource
## bleibt immer unverändert).
func grow_bag(bag_instance_id: String, container_def: ContainerDef) -> ContainerDef:
	var extra_rows: int = bag_rows.get(bag_instance_id, 0)
	if extra_rows == 0:
		return container_def
	var grown := container_def.duplicate() as ContainerDef
	grown.size.y += extra_rows
	return grown
