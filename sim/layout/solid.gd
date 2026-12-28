class_name Solid
extends RefCounted
## One placed thing in the world: a kind record and where it stands. Every
## shape is an oriented box in the ground plane, so the rope, bodies and the
## builder share one geometry: a pole is a vertical cylinder in that box, a
## bar a cylinder along its local x, a box and ground fill it.

var id := ""
var kind: KindRecord
var district := ""
## How this one is drawn within its kind (a palm among trees, a glass
## container among containers); the sim never reads it.
var variant := ""
## Center of the box in world meters.
var center := Vector3.ZERO
## Half extents along the local axes; local x is turned by yaw about +y.
var half := Vector3.ZERO
## Setting it works out cos_yaw and sin_yaw, which bodies read many times a
## step in place of calling SimMath for each test against the box.
var yaw := 0.0:
	set(value):
		yaw = value
		cos_yaw = SimMath.cos(value)
		sin_yaw = SimMath.sin(value)
## The line it is drawn along, where its street bends (Bend). Its box is where it
## would stand if it did not; the pieces a body meets are solids of their own.
var bend: Bend = null
## The id of what it is a piece of, which is drawn whole; "" for a whole thing.
var piece_of := ""
var cos_yaw := 1.0
var sin_yaw := 0.0


func radius() -> float:
	if kind.shape == KindRecord.Shape.BAR:
		return half.y
	return half.x


func top() -> float:
	return center.y + half.y


func bottom() -> float:
	return center.y - half.y


static func make(
	p_id: String,
	p_kind: KindRecord,
	p_district: String,
	p_center: Vector3,
	p_half: Vector3,
	p_yaw := 0.0
) -> Solid:
	var s := Solid.new()
	s.id = p_id
	s.kind = p_kind
	s.district = p_district
	s.center = p_center
	s.half = p_half
	s.yaw = p_yaw
	return s


## A box or bar laid along the segment a -> b in the ground plane.
static func along(
	p_id: String,
	p_kind: KindRecord,
	p_district: String,
	a: Vector2,
	b: Vector2,
	base_y: float,
	half_yz: Vector2
) -> Solid:
	var d := b - a
	var mid := (a + b) * 0.5
	var c := Vector3(mid.x, base_y + half_yz.x, mid.y)
	var h := Vector3(d.length() * 0.5, half_yz.x, half_yz.y)
	return make(p_id, p_kind, p_district, c, h, SimMath.atan2(-d.y, d.x))
