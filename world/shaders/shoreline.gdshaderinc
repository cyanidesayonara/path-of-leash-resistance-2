// How far (m) the waterline bends out to sea at `along` it: Coast.bay in
// world/coast.gd says the same, and a test keeps the two alike.
float shore_bay(float along) {
	return 2.3 * sin(along * 0.041 + 0.9) + 1.3 * sin(along * 0.097 + 4.1) + 0.5 * sin(along * 0.23 + 2.0);
}

// Where a beach ends beside a cove its sand rounds the corner. `corner` is that
// corner of the flat sand (world x and z), the side the cove is on (1 east, -1
// west) and how far out the waterline lies, 0 for no corner. Gives how far along
// the shore `w` is and how far past the waterline (CoveShore, world/cove_shore.gd).
vec2 shore_round(vec2 w, vec4 corner) {
	vec2 d = vec2((w.x - corner.x) * corner.z, w.y - corner.y);
	vec2 past = max(d, vec2(0.0));
	float turn = atan(past.x, max(past.y, 0.0001));
	float along = corner.x + corner.z * (corner.w * turn + max(-d.y, 0.0));
	return vec2(along, length(past) - corner.w - shore_bay(corner.x));
}
