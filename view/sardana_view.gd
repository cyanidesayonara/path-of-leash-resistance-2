class_name SardanaView
extends Node3D
## A sardana on the square named for Pep Ventura, who gave the dance its music
## (docs/specs/badalona.md): a ring of people hand in hand, a few steps one way
## and back, arms down for the short steps and up for the long ones. Anyone who
## comes through is let through. Not in the rain or at night. Drawing only.

const SPOT := "sardana"
const DANCERS := 9
const RADIUS := 1.5  # m, so that hands meet
const ARMS := Vector2(0.98, 1.72)  # rad out from their sides, down and up
const BEAT := 0.5  # s
const BEATS := 8.0  # before they turn back
const SWAY := 0.5  # rad round the ring, end to end
const PARTS := 4.0  # turns there and back before the arms change
const HOP := 0.055  # m, on the long steps
const ROOM := 1.1  # m they give whoever comes through
const DRAWN := 80.0  # m
const FIRST := 420  # whose clothes
const LIMB_SWING := 0.2

var at := PackedVector3Array()  # where each stands
var _middle := Vector3.ZERO
var _aside := PackedVector3Array()
var _bodies: MultiMesh
var _look: ShaderMaterial
var _time := 0.0


func bind(world: SimWorld, layout: Layout) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var walk := world.mission.mission if world.mission != null else null
	visible = layout.anchors.has(SPOT)
	if walk != null and (walk.light == "night" or walk.weather == "rain"):
		visible = false
	if not visible:
		return
	_middle = layout.anchor(SPOT)
	at.resize(DANCERS)
	_aside = PackedVector3Array()
	_aside.resize(DANCERS)
	_bodies = CrowdBodies.multimesh(CrowdBodies.person_mesh(), DANCERS)
	_look = CrowdBodies.material(false)
	_look.set_shader_parameter("dancing", true)
	var shades := CrowdBodies.multimesh(CrowdBodies.shade_mesh(false), DANCERS)
	for mm: MultiMesh in [_bodies, shades]:
		var inst := CrowdBodies.drawn(mm, mm == shades)
		inst.material_override = _look
		add_child(inst)


func draw(dt: float, others: PackedVector3Array) -> void:
	if _look == null or not visible or others.is_empty():
		return
	if others[0].distance_to(_middle) > DRAWN:
		return
	_time += dt
	var beat := _time / BEAT
	var turn := pingpong(beat / BEATS, 1.0)
	var part := fmod(beat / (BEATS * 2.0 * PARTS), 1.0)
	# up for the second half, let down again before the first
	var up := smoothstep(0.48, 0.52, part) * (1.0 - smoothstep(0.96, 1.0, part))
	_look.set_shader_parameter("raise", lerpf(ARMS.x, ARMS.y, up))
	var bounce := absf(sin(beat * PI)) * HOP * up
	for i in DANCERS:
		var ang := TAU * i / DANCERS + (smoothstep(0.0, 1.0, turn) - 0.5) * SWAY
		var out := Vector3(cos(ang), 0.0, sin(ang))
		var spot := _middle + out * RADIUS
		var want := Vector3.ZERO
		for o in others:
			var off := (spot - o) * Vector3(1.0, 0.0, 1.0)
			if off.length() < ROOM:
				want += off.normalized() * (ROOM - off.length())
		_aside[i] = _aside[i].lerp(want, 1.0 - exp(-7.0 * dt))
		at[i] = spot + _aside[i] + Vector3.UP * bounce
		var who := FIRST + i
		var mask := CrowdBodies.outfit_mask(who, false)
		for busy: int in [CrowdBodies.Feature.PHONE, CrowdBodies.Feature.BAG]:
			mask &= ~(1 << busy)
		var size := CrowdBodies.build(who, false)
		var pose := Transform3D(Basis(Vector3.UP, PI * 0.5 - ang).scaled_local(size), at[i])
		var clothes := CrowdBodies.seed_of(who, false)
		_place(i, pose, CrowdBodies.pack(clothes, mask, beat * PI, LIMB_SWING))


func _place(i: int, pose: Transform3D, data: Color) -> void:
	for inst: MultiMeshInstance3D in get_children():
		inst.multimesh.set_instance_transform(i, pose)
		inst.multimesh.set_instance_custom_data(i, data)
