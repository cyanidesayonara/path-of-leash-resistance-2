class_name DataReader
extends RefCounted
## Typed reads from parsed JSON. Every read names its context, and a missing
## or mistyped field is recorded in `errors` and replaced by the fallback,
## so one load reports every problem in a file at once.

var errors: Array[String] = []


func fail(ctx: String, msg: String) -> void:
	errors.append("%s: %s" % [ctx, msg])


func num(d: Dictionary, key: String, ctx: String, fallback: float = 0.0, required := true) -> float:
	var v: Variant = d.get(key)
	if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
		var f: float = v
		return f
	if v != null or required:
		fail(ctx, "%s must be a number" % key)
	return fallback


func text(d: Dictionary, key: String, ctx: String, fallback := "", required := true) -> String:
	var v: Variant = d.get(key)
	if typeof(v) == TYPE_STRING:
		return str(v)
	if v != null or required:
		fail(ctx, "%s must be a string" % key)
	return fallback


func flag(d: Dictionary, key: String, ctx: String, fallback := false) -> bool:
	var v: Variant = d.get(key)
	if typeof(v) == TYPE_BOOL:
		var b: bool = v
		return b
	if v != null:
		fail(ctx, "%s must be true or false" % key)
	return fallback


## A list of objects; a missing key is an empty list unless required.
func dicts(d: Dictionary, key: String, ctx: String, required := false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var v: Variant = d.get(key)
	if v == null:
		if required:
			fail(ctx, "%s is missing" % key)
		return out
	if typeof(v) != TYPE_ARRAY:
		fail(ctx, "%s must be a list" % key)
		return out
	var items: Array = v
	for i in items.size():
		if typeof(items[i]) == TYPE_DICTIONARY:
			out.append(items[i])
		else:
			fail(ctx, "%s[%d] must be an object" % [key, i])
	return out


func obj(d: Dictionary, key: String, ctx: String) -> Dictionary:
	var v: Variant = d.get(key)
	if typeof(v) == TYPE_DICTIONARY:
		return v
	fail(ctx, "%s must be an object" % key)
	return {}


## [x, y, z] as a Vector3.
func vec3(d: Dictionary, key: String, ctx: String) -> Vector3:
	var v: Variant = d.get(key)
	if typeof(v) == TYPE_ARRAY:
		var a: Array = v
		var ok := a.size() == 3
		for n: Variant in a:
			ok = ok and (typeof(n) == TYPE_FLOAT or typeof(n) == TYPE_INT)
		if ok:
			var x: float = a[0]
			var y: float = a[1]
			var z: float = a[2]
			return Vector3(x, y, z)
	fail(ctx, "%s must be [x, y, z]" % key)
	return Vector3.ZERO


## A list of [x, z] points.
func points(d: Dictionary, key: String, ctx: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	var v: Variant = d.get(key)
	if typeof(v) != TYPE_ARRAY:
		fail(ctx, "%s must be a list of [x, z] points" % key)
		return out
	var items: Array = v
	for item: Variant in items:
		var p := pair(item)
		if p.is_finite():
			out.append(p)
		else:
			fail(ctx, "%s holds a point that is not [x, z]" % key)
	return out


## [x, z] as a Vector2, or a non-finite vector when it is not one.
static func pair(v: Variant) -> Vector2:
	if typeof(v) != TYPE_ARRAY:
		return Vector2(INF, INF)
	var a: Array = v
	if a.size() != 2:
		return Vector2(INF, INF)
	for n: Variant in a:
		if typeof(n) != TYPE_FLOAT and typeof(n) != TYPE_INT:
			return Vector2(INF, INF)
	var x: float = a[0]
	var z: float = a[1]
	return Vector2(x, z)
