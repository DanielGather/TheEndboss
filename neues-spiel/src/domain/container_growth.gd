class_name ContainerGrowth
extends RefCounted
## Was die Container über ihre Größe aus der Config hinaus haben (PRD Gold 3.4): gekaufte
## Ausbauten von Taschen und Lager, Boss-Siege für das aktive Raster.
## Wird aus dem Spielstand abgeleitet, nie
## gespeichert; `ItemHoldings.growth` trägt sie, damit jede Platzprüfung die echte Größe kennt. Nach
## `create` nie verändert.

## Zusätzliche Zeilen des aktiven Rasters.
var active_rows: int = 0
## Zusätzliche Spalten und Zeilen des Lagers.
var storage_gain: Vector2i = Vector2i.ZERO
## Zusätzliche Zeilen je Tasche (Instanz-ID -> Zeilen).
var bag_rows: Dictionary[String, int] = {}


static func create(
	extra_active_rows: int, extra_storage: Vector2i, extra_bag_rows: Dictionary[String, int] = {}
) -> ContainerGrowth:
	var growth := ContainerGrowth.new()
	growth.active_rows = extra_active_rows
	growth.storage_gain = extra_storage
	growth.bag_rows = extra_bag_rows.duplicate()
	return growth


static func create_empty() -> ContainerGrowth:
	return create(0, Vector2i.ZERO)


## Das Wachstum aus den Boss-Siegen und Ausbauten dieses Spielstands. Stufen über der letzten zählen
## wie die letzte; ohne `SpaceUpgradeConfig` gibt es keine Ausbauten.
static func derive(save_data: SaveData, game_content: GameContent) -> ContainerGrowth:
	var extra_active_rows := ActiveGridGrowth.get_rows(
		save_data.boss_records, game_content.inventory_grid_config.active_grid_growth
	)
	var space := SpaceUpgrade.get_config(game_content)
	if space == null:
		return create(extra_active_rows, Vector2i.ZERO)
	var economy := save_data.meta_progression.economy
	var rows: Dictionary[String, int] = {}
	for bag_id in economy.bag_upgrades:
		var bag_level := mini(economy.bag_upgrades[bag_id], space.bag_prices.size())
		rows[bag_id] = bag_level * space.bag_rows_per_level
	var storage_level := mini(economy.storage_upgrade_level, space.storage_prices.size())
	var storage_gain := Vector2i.ZERO
	if storage_level > 0:
		storage_gain = (
			space.storage_sizes[storage_level - 1]
			- game_content.inventory_grid_config.storage_grid_size
		)
	return create(extra_active_rows, storage_gain, rows)


## Dieser Besitz mit diesem Wachstum.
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
		and storage_gain == other.storage_gain
		and bag_rows == other.bag_rows
	)


## Die zusätzlichen Spalten und Zeilen dieses Rasters.
func get_grid_gain(grid_name: GridLayouts.GridName) -> Vector2i:
	if grid_name == GridLayouts.GridName.ACTIVE:
		return Vector2i(0, active_rows)
	return storage_gain


## Die Tasche mit ihren zusätzlichen Zeilen (ohne Ausbau dieselbe Definition; die geteilte Resource
## bleibt immer unverändert).
func grow_bag(bag_instance_id: String, container_def: ContainerDef) -> ContainerDef:
	var extra_rows: int = bag_rows.get(bag_instance_id, 0)
	if extra_rows == 0:
		return container_def
	var grown := container_def.duplicate() as ContainerDef
	grown.size.y += extra_rows
	return grown
