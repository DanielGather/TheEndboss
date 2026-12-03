class_name FrameTypeRoll
extends RefCounted
## Der Typ eines Rahmens (PRD_Rahmen_Umrandung 3.2 und 8 B): Der Juwelier würfelt ihn beim
## Herstellen nach den Gewichten der `FrameTypeConfig` (`roll`, der Zufall kommt von außen). Ein
## Rahmen ohne gespeicherten Typ (aus der Zeit vor den Typen, oder vom Dev-Geber) bekommt einen
## festen Typ aus seiner Instanz-ID, bei jedem Lesen denselben; ein gespeicherter Typ, den die
## Config nicht mehr kennt, ebenso (`resolve`). Reine Rechnung (Regel 5).


## Die ID eines Typs, gewürfelt nach den Gewichten.
static func roll(config: FrameTypeConfig, rng: RandomNumberGenerator) -> String:
	return _roll_among(config.types, rng)


## Der Typ des Rahmens mit dieser Instanz-ID: der gespeicherte, wenn die Config ihn kennt, sonst
## der feste aus der Instanz-ID. Den festen Wurf machen nur die Typen mit `in_fixed_roll` (PRD
## Elemente und Zustände, Etappe 5): So behält ein alter Rahmen seinen Typ, wenn neue dazukommen.
static func resolve(
	instance_id: String, frame_types: Dictionary[String, String], config: FrameTypeConfig
) -> FrameTypeDef:
	var stored := config.get_type(frame_types.get(instance_id, ""))
	if stored != null:
		return stored
	var fixed_types: Array[FrameTypeDef] = []
	for type_def in config.types:
		if type_def.in_fixed_roll:
			fixed_types.append(type_def)
	var fixed_rng := RandomNumberGenerator.new()
	fixed_rng.seed = hash(instance_id)
	return config.get_type(_roll_among(fixed_types, fixed_rng))


static func _roll_among(types: Array[FrameTypeDef], rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for type_def in types:
		total += type_def.weight
	var pick := rng.randf() * total
	for type_def in types:
		pick -= type_def.weight
		if pick < 0.0:
			return type_def.id
	return types[types.size() - 1].id
