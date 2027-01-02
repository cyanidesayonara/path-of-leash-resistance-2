class_name CrowdParty
extends RefCounted
## Who walks together, and how (docs/specs/people.md, Company): friends in one row across
## the whole street, a family with the children between them, an old couple arm in arm, a
## tour behind its guide. Spaniards do not walk in single file.

enum Role { LOCAL, TOURIST, GUIDE, CHILD, OLD, SELLER, HAWKER, TRICKSTER, VENDOR }

const ABREAST := 0.5  # m, shoulder to shoulder
const ARM_IN_ARM := 0.42  # m
const CITY: Array[String] = ["four", "family", "old", "three", "five", "old", "two"]
const SIGHTS: Array[String] = ["tour", "visitors", "three", "family", "tour", "visitors", "four"]
## How fast each goes (m/s), for how long, and how long it then stands there talking (s).
const WAYS: Dictionary[String, Vector3] = {
	"two": Vector3(1.05, 31.0, 5.0),  # coord-ok
	"three": Vector3(1.0, 19.0, 7.0),  # coord-ok
	"four": Vector3(0.95, 16.0, 8.0),  # coord-ok
	"five": Vector3(0.9, 14.0, 9.0),  # coord-ok
	"family": Vector3(0.9, 26.0, 5.0),  # coord-ok
	"old": Vector3(0.62, 15.0, 7.0),  # coord-ok
	"visitors": Vector3(0.85, 11.0, 7.0),  # coord-ok
	"tour": Vector3(0.8, 13.0, 9.0),  # coord-ok
}


static func pick(sights: bool, n: int) -> String:
	var all := SIGHTS if sights else CITY
	return all[n % all.size()]


## Everybody in it, the one who leads first: (m to their right, m behind, role).
static func make(what: String, salt: int) -> Array[Vector3]:
	match what:
		"two":
			return _row(2, Role.LOCAL)
		"three":
			return _row(3, Role.LOCAL)
		"four":
			return _row(4, Role.LOCAL)
		"five":
			return _row(5, Role.LOCAL)
		"visitors":
			return _row(2 + salt % 3, Role.TOURIST)
		"old":
			return [Vector3(0, 0, Role.OLD), Vector3(ARM_IN_ARM, 0.03, Role.OLD)]
		"family":
			var out: Array[Vector3] = [
				Vector3(0, 0, Role.LOCAL),
				Vector3(2.0 * ABREAST, 0.05, Role.LOCAL),
				Vector3(ABREAST, 0.1, Role.CHILD),
			]
			if salt % 2 == 0:
				out.append(Vector3(-ABREAST, -0.15, Role.CHILD))
			return out
	var tour: Array[Vector3] = [Vector3(0, 0, Role.GUIDE)]
	for k in 6 + salt % 4:
		var off := 0.11 * SimMath.sin(k * 2.4 + salt)
		var row := 1.0 + 0.78 * floorf(k / 3.0) - off
		tour.append(Vector3(0.62 * (k % 3 - 1) + off, row, Role.TOURIST))
	return tour


## One row: the middle first, then out to either side in turn, nobody quite in line.
static func _row(n: int, role: Role) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in n:
		var side := ceilf(k / 2.0) * (1.0 if k % 2 == 1 else -1.0)
		out.append(Vector3(side * ABREAST, 0.07 * SimMath.sin(k * 2.1) if k > 0 else 0.0, role))
	return out


## Where number `k` of `n` stands while they talk, in a ring in front of who leads,
## at `at` and on their way along `way`.
static func ring(at: Vector3, way: Vector3, k: int, n: int) -> Vector3:
	var r := ring_size(n)
	var turn := TAU / n * ceilf(k / 2.0) * (1.0 if k % 2 == 1 else -1.0)
	var c := SimMath.cos(turn)
	var s := SimMath.sin(turn)
	var back := Vector3(-way.x * c + way.z * s, 0.0, -way.x * s - way.z * c)
	return at + way * r + back * r


static func ring_size(n: int) -> float:
	return 0.26 + 0.1 * n
