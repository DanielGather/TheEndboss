class_name FrameStatus
extends RefCounted
## Der Füllstand eines Rahmens im aktiven Raster (für die Anzeige "6 / 9" und das Leuchten).

## Instanz-ID des Rahmens.
var frame_instance_id: String
## Wie viele Bonusfelder gerade von einem Item belegt sind.
var filled_count: int
## Wie viele Bonusfelder der Rahmen hat.
var total_count: int
## Instanz-IDs der Items, die den Bonus des Rahmens bekommen (komplett auf Bonusfeldern).
var item_instance_ids: Array[String] = []
## Der Typ des Rahmens (gewürfelt oder fest aus der Instanz-ID, `FrameTypeRoll.resolve`).
var type_def: FrameTypeDef = null

## Sind alle Bonusfelder belegt?
var is_complete: bool:
	get:
		return total_count > 0 and filled_count == total_count


static func create(
	frame_instance: String, total: int, frame_type: FrameTypeDef = null
) -> FrameStatus:
	var status := FrameStatus.new()
	status.frame_instance_id = frame_instance
	status.total_count = total
	status.type_def = frame_type
	return status
