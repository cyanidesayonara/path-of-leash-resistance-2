class_name WorldHash
extends RefCounted
## SHA-256 over every piece of a world's state in a fixed order. Equal hashes
## mean equal worlds: the basis of replays, snapshots and determinism tests.


static func of(w: SimWorld) -> String:
	var buf := StreamPeerBuffer.new()
	buf.put_64(w.tick)
	buf.put_64(w.rng_crowd.get_state())
	for d in w.dogs:
		d.write_state(buf)
	for h in w.humans:
		h.write_state(buf)
	for r in w.ropes:
		r.write_state(buf)
	for t in w.tugs:
		t.write_state(buf)
	for whirl in w.whirls:
		whirl.write_state(buf)
	for ap in w.autopilots:
		ap.write_state(buf)
	if w.flock != null:
		w.flock.write_state(buf)
	if w.hazards != null:
		w.hazards.write_state(buf)
	if w.traca != null:
		w.traca.write_state(buf)
	if w.domino != null:
		w.domino.write_state(buf)
	if w.spray != null:
		w.spray.write_state(buf)
	if w.skater != null:
		w.skater.write_state(buf)
	if w.chairs != null:
		w.chairs.write_state(buf)
	if w.bell != null:
		w.bell.write_state(buf)
	if w.wave != null:
		w.wave.write_state(buf)
	if w.pinya != null:
		w.pinya.write_state(buf)
	if w.pilones != null:
		w.pilones.write_state(buf)
	if w.kite != null:
		w.kite.write_state(buf)
	if w.boars != null:
		w.boars.write_state(buf)
	if w.pests != null:
		w.pests.write_state(buf)
	if w.crowd != null:
		w.crowd.write_state(buf)
	if w.riders != null:
		w.riders.write_state(buf)
	if w.petanca != null:
		w.petanca.write_state(buf)
	if w.gegant != null:
		w.gegant.write_state(buf)
	if w.capgrossos != null:
		w.capgrossos.write_state(buf)
	if w.cremada != null:
		w.cremada.write_state(buf)
	if w.boss != null:
		w.boss.write_state(buf)
	if w.castellers != null:
		w.castellers.write_state(buf)
	if w.cross != null:
		w.cross.write_state(buf)
	if w.coop != null and w.coop.has_activity():
		w.coop.write_state(buf)
	if w.business != null:
		w.business.write_state(buf)
	if w.snacks != null:
		w.snacks.write_state(buf)
	if w.letters != null:
		w.letters.write_state(buf)
	if w.buried != null:
		w.buried.write_state(buf)
	if w.scenes != null:
		w.scenes.write_state(buf)
	if w.wind != null:
		w.wind.write_state(buf)
	if w.mission != null:
		w.mission.write_state(buf)
	for c in w.combos:
		c.write_state(buf)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(buf.data_array)
	return ctx.finish().hex_encode()
