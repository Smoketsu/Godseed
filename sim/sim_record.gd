class_name SimRecord
extends RefCounted
## Base for everything the simulation saves. Each script variable of a record is saved by name,
## so a new variable is saved without extra code and an older save keeps the new default.

## Names of the variables of each kind of record, script -> list. Asking the engine each time made saving slow. Unit: none. Range: filled as kinds are first saved. Changed by: to_dict().
static var _saved: Dictionary = {}


## Copies every script variable into a dictionary.
func to_dict() -> Dictionary:
	var kind: Script = get_script() # what kind of record this is
	if not _saved.has(kind):
		_saved[kind] = get_property_list().filter(func(prop: Dictionary) -> bool: return prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE).map(func(prop: Dictionary) -> StringName: return prop.name)
	var out := {} # the copy, variable name -> value
	for name in _saved[kind]:
		out[String(name)] = _copy(get(name))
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
