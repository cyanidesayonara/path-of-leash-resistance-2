class_name Registry
extends RefCounted
## Every kind of placed thing, by id (data/registry.json). The layout may
## only place kinds listed here, and these kinds must exist because the
## layout's built-in parts use them:

const REQUIRED := ["ground", "road", "sidewalk", "building"]
const VERSION := 1

var kinds: Dictionary[String, KindRecord] = {}


func get_kind(id: String) -> KindRecord:
	return kinds.get(id)


static func from_dict(doc: Dictionary, r: DataReader) -> Registry:
	var reg := Registry.new()
	if int(r.num(doc, "version", "registry")) != VERSION:
		r.fail("registry", "version must be %d" % VERSION)
	for d in r.dicts(doc, "kinds", "registry", true):
		var k := KindRecord.from_dict(d, r)
		if reg.kinds.has(k.id):
			r.fail("registry", "duplicate kind %s" % k.id)
		reg.kinds[k.id] = k
	for id: String in REQUIRED:
		if not reg.kinds.has(id):
			r.fail("registry", "kind %s is required" % id)
	return reg
