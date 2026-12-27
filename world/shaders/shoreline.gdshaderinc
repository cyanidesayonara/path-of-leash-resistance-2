// How far (m) the waterline bends out to sea at `along` it: Coast.bay in
// world/coast.gd says the same, and a test keeps the two alike.
float shore_bay(float along) {
	return 2.3 * sin(along * 0.041 + 0.9) + 1.3 * sin(along * 0.097 + 4.1) + 0.5 * sin(along * 0.23 + 2.0);
}
