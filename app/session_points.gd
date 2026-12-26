class_name SessionPoints
extends RefCounted
## The points in the world a Session's camera looks after, for the fader and
## the lens (moved out of session.gd for its size).

const DOG_TOP := 0.6  # m, over her position: the lens keeps her sharp to here


## What must stay in sight: each pair and the leash between them.
static func near_pairs(sess: Session) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in sess.world.dogs.size():
		if i < sess.world.humans.size() and i < sess.world.ropes.size():
			out.append_array(
				CameraRig.sample_points(
					sess.world.dogs[i], sess.world.humans[i], sess.world.ropes[i]
				)
			)
		else:
			out.append(sess.view.dog_position(i) + Vector3(0.0, 0.35, 0.0))
	return out


## What the lens keeps sharp.
static func sharp(sess: Session) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in sess.world.dogs.size():
		var d := sess.view.dog_position(i)
		out.append_array([d, d + Vector3(0.0, DOG_TOP, 0.0)])
	for h in sess.world.humans:
		out.append_array([h.position, h.position + Vector3(0.0, HumanSim.HEIGHT, 0.0)])
	for r in sess.world.ropes:
		out.append_array(Array(r.points))
	if sess.camera != null and sess.camera.overview.share() > 0.0:
		out.append_array(sess.skyline.in_focus())
	return out
