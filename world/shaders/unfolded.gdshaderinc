// Where paving lies on an upright face (docs/specs/barri-style.md, Ground): laid
// on over the edge and down, as if the face were folded flat. Projected from
// above, a riser would be one line of the pattern drawn out, or all joint.
vec3 laid_at(vec3 at, vec3 facing) {
	vec3 n = normalize(facing);
	return abs(n.y) < 0.5 ? vec3(at.x - n.x * at.y, at.y, at.z - n.z * at.y) : at;
}
