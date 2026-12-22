class_name SessionBoss
extends RefCounted
## Puts a mission's boss on stage: its body and the banner that says what to
## do about it (docs/specs/bosses.md).


static func open(sess: Session) -> void:
	var boss := sess.world.boss
	if boss is GullSim:
		var gull := GullView.new()
		sess.add_child(gull)
		gull.bind(sess.world)
	elif boss is GegantBossSim:
		var giant := GegantBossView.new()
		sess.add_child(giant)
		giant.bind(sess.world)
	if boss != null:
		sess.add_child(BossBanner.of(sess.world))
