class_name Database
## Loads every data resource of a folder (works in the editor and in exported builds).

static var _cache: Dictionary = {}


static func load_dir(dir: String) -> Array[Resource]:
	if _cache.has(dir):
		return _cache[dir]
	var result: Array[Resource] = []
	var files: PackedStringArray = ResourceLoader.list_directory(dir)
	var names: PackedStringArray = PackedStringArray()
	for f: String in files:
		var n: String = f.trim_suffix(".remap")
		if n.ends_with(".tres") or n.ends_with(".res"):
			names.append(n)
	names.sort()
	for n: String in names:
		var r: Resource = load(dir.path_join(n))
		if r != null:
			result.append(r)
	_cache[dir] = result
	return result


static func weapons() -> Array[Resource]:
	return load_dir("res://data/weapons")


static func perks() -> Array[Resource]:
	return load_dir("res://data/perks")


static func implants() -> Array[Resource]:
	return load_dir("res://data/implants")


static func affixes() -> Array[Resource]:
	return load_dir("res://data/affixes")


static func tacticals() -> Array[Resource]:
	return load_dir("res://data/tactical")


static func find(list: Array[Resource], id: StringName) -> Resource:
	for r: Resource in list:
		if r.get("id") == id:
			return r
	return null
