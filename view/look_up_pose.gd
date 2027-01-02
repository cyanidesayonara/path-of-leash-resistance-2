class_name LookUpPose
extends RefCounted
## Poses for HumanMoodSim beats and campaign bond (docs/specs/human-mood.md):
## SCOLD finger wag, GOOD_DOG photo/pet with pocketed phone, HERO_SAVE stoop
## pat, cartoon phone juggle overhead, and the bond idle posture shift.
## Drawing only: HumanBody asks it for pose targets, phone visibility, and face.

const JUGGLE_ARC_Y := 0.34  # m parabolic height of spinning phone above hand
const JUGGLE_SPINS := 3.0  # full flips per juggle cycle
const GLASS_Z := 0.0084  # HumanBody._things phone screen quad offset

const SCOLD_FACE: Dictionary[String, float] = {
	"lid": 0.25, "brow": -0.7, "worry": -0.6, "smile": -0.45, "skew": 0.5
}
const GOOD_FACE: Dictionary[String, float] = {
	"lid": 0.2, "cheek": 0.7, "brow": 0.45, "smile": 0.9, "open": 0.22, "wide": 1.05
}
const HERO_FACE: Dictionary[String, float] = {
	"lid": 0.14, "cheek": 0.85, "brow": 0.8, "smile": 1.0, "open": 0.45, "wide": 1.15
}
const JUGGLE_FACE: Dictionary[String, float] = {
	"lid": 0.0, "brow": 1.0, "worry": 0.9, "open": 0.9, "wide": 0.9, "smile": -0.2, "pupil": 0.15
}

var bond := 0.0
var juggling := false
var juggle_share := 0.0  # 0..1 through the juggle arc
var good_kind := 0  # HumanMoodSim.GoodKind
var pausing := false


## Adjusts HumanBody's target pose channels `w` and phone hand position `at`.
## Returns the updated phone hand target.
func apply_want(
	mood: HumanBody.Mood, w: Dictionary[String, float], at: Vector3, time: float
) -> Vector3:
	match mood:
		HumanBody.Mood.SCOLD:
			w.merge({"lean": -0.3, "curl": -0.16, "nod": -0.28, "tip": -0.4, "drop": 0.06}, true)
			at = Vector3(-0.28, 1.06, -0.48)
		HumanBody.Mood.GOOD_DOG:
			if pausing and good_kind == HumanMoodSim.GoodKind.LANDMARK:
				w.merge({"lean": 0.08, "curl": 0.12, "nod": 0.18, "tip": 0.15}, true)
				at = Vector3(-0.24, 1.54, -0.44)
			elif pausing:
				w.merge({"lean": -0.24, "curl": -0.1, "nod": -0.22, "drop": 0.12}, true)
				at = Vector3(-0.26, 0.76, -0.38)
			else:
				w.merge({"lean": 0.03, "curl": 0.02, "nod": 0.06, "tip": -1.0}, true)
				at = Vector3(-0.24, 0.78 + sin(time * 3.0) * 0.03, -0.06)
		HumanBody.Mood.HERO_SAVE:
			if pausing:
				w.merge({"lean": -0.36, "curl": -0.14, "nod": -0.3, "drop": 0.2}, true)
				at = Vector3(-0.24, 0.7, -0.42)
			else:
				w.merge({"lean": 0.05, "curl": 0.04, "nod": 0.08, "tip": -1.0}, true)
				at = Vector3(-0.25, 0.8 + sin(time * 3.4) * 0.04, -0.06)
		HumanBody.Mood.WALK, HumanBody.Mood.STOP:
			if bond > 0.0:
				var b := clampf(bond, 0.0, 1.0)
				w["lean"] = lerpf(w["lean"], 0.02, b)
				w["curl"] = lerpf(w["curl"], 0.02, b)
				w["nod"] = lerpf(w["nod"], -0.04, b)
				w["tip"] = lerpf(w["tip"], -1.0, b)
				at.y -= 0.16 * b
				at.z += 0.06 * b
	if juggling:
		w["nod"] = 0.35
		w["lean"] = 0.12
		w["curl"] = 0.08
		var u := clampf(juggle_share, 0.0, 1.0)
		var arc := 4.0 * u * (1.0 - u)
		at = Vector3(-0.18 + 0.12 * sin(u * TAU), 1.32 + 0.18 * arc, -0.24)
	return at


## Whether the phone device itself is tucked away in a pocket right now.
func phone_hidden(mood: HumanBody.Mood) -> bool:
	if juggling:
		return false
	if mood == HumanBody.Mood.HERO_SAVE:
		return true
	if mood == HumanBody.Mood.GOOD_DOG:
		return not (pausing and good_kind == HumanMoodSim.GoodKind.LANDMARK)
	return false


## Animates the phone hand and phone meshes for scold wag, pet pat, pocket hide,
## or cartoon overhead juggle spin.
func apply_arms(
	mood: HumanBody.Mood, phone: Node3D, thumb: Node3D, time: float, other_hand: Vector3
) -> void:
	if other_hand.is_finite():
		return
	var hide := phone_hidden(mood)
	var u := clampf(juggle_share, 0.0, 1.0)
	var arc := 4.0 * u * (1.0 - u) if juggling else 0.0
	if mood == HumanBody.Mood.SCOLD and not juggling:
		var wag := sin(time * 13.0)
		phone.position += Vector3(wag * 0.11, absf(wag) * 0.03, -0.03)
		phone.rotation.z += wag * 0.55
		thumb.rotation = Vector3.ZERO
	elif (mood == HumanBody.Mood.GOOD_DOG or mood == HumanBody.Mood.HERO_SAVE) and pausing:
		if not (mood == HumanBody.Mood.GOOD_DOG and good_kind == HumanMoodSim.GoodKind.LANDMARK):
			var pat_hz := 10.5 if mood == HumanBody.Mood.HERO_SAVE else 7.5
			phone.position.y += sin(time * pat_hz) * 0.06
			thumb.rotation = Vector3.ZERO
	for part in phone.get_children():
		var mi := part as MeshInstance3D
		if mi == null or mi.name == "PhoneHand":
			continue
		mi.visible = not hide
		if juggling:
			var base_z := GLASS_Z if mi.name != "Phone" else 0.0
			mi.position = Vector3(0.0, JUGGLE_ARC_Y * arc, base_z)
			mi.rotation = Vector3(u * TAU * JUGGLE_SPINS, 0.0, sin(u * TAU) * 0.45)
		else:
			mi.position = Vector3(0.0, 0.0, GLASS_Z if mi.name != "Phone" else 0.0)
			mi.rotation = Vector3.ZERO


## Returns face override dictionary if a look-up beat or juggle drives the face.
func face_of(mood: HumanBody.Mood) -> Dictionary:
	if juggling:
		return JUGGLE_FACE
	match mood:
		HumanBody.Mood.SCOLD:
			return SCOLD_FACE
		HumanBody.Mood.GOOD_DOG:
			return GOOD_FACE
		HumanBody.Mood.HERO_SAVE:
			return HERO_FACE
	return {}


## Whether eyes should look up off the phone (to the dog, scene, or sky).
func looks_away(mood: HumanBody.Mood) -> bool:
	return (
		juggling
		or mood in [HumanBody.Mood.SCOLD, HumanBody.Mood.GOOD_DOG, HumanBody.Mood.HERO_SAVE]
	)
