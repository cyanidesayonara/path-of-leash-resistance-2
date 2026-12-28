class_name CameraLook
extends RefCounted
## Where the follow camera points (docs/specs/camera.md): a little over the
## pair, so they stand low in the picture and the street fills the rest; right
## at them from high up, where there is only ground to see.

const OVER := 7.0  # deg
const UNTIL := 50.0  # deg of pitch, from where it looks right at them
const FADE := 16.0  # deg


static func over(pivot: Vector3, from: Vector3) -> Vector3:
	var out := pivot - from
	var flat := Vector2(out.x, out.z).length()
	var pitch := atan2(-out.y, flat)
	var up := OVER * clampf((UNTIL - rad_to_deg(pitch)) / FADE, 0.0, 1.0)
	return Vector3(pivot.x, from.y - flat * tan(pitch - deg_to_rad(up)), pivot.z)
