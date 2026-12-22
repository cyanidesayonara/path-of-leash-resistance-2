class_name SessionBoss
extends RefCounted
## Puts a mission's boss on stage: her body and the banner that says what to
## do about her (docs/specs/bosses.md).


static func open(sess: Session) -> void:
	if sess.world.gull == null:
		return
	var gull := GullView.new()
	sess.add_child(gull)
	gull.bind(sess.world)
	sess.add_child(BossBanner.of(sess.world))
