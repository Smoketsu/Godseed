class_name SimRecord
extends RefCounted
## Base for everything the simulation saves. Each script variable of a record is saved by name,
## so a new variable is saved without extra code and an older save keeps the new default.


## Copies every script variable into a dictionary.
func to_dict() -> Dictionary:
	var out := {} # the copy, variable name -> value
	for prop in get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out[prop.name] = _copy(get(prop.name))
	return out


## A separate copy of `value`. Arrays, packed ones included, and dictionaries would otherwise be shared.
static func _copy(value: Variant) -> Variant:
	if value is Array or value is Dictionary:
		return value.duplicate(true)
	return value.duplicate() if typeof(value) >= TYPE_PACKED_BYTE_ARRAY else value


## Fills the script variables from `data`, a dictionary made by to_dict().
func from_dict(data: Dictionary) -> void:
	for key in data:
		set(key, _copy(data[key]))
