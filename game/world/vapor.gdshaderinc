// Break up the edge as a puff expands. Keep the texture soft at low resolution.
float vapor_density(vec2 p, float phase) {
	vec2 curl = sin(p.yx * 4.7 + vec2(phase,phase*0.68));
	p += 0.13 * curl + 0.044*sin(p.yx*9.0 - phase);
	float r = dot(p,p);
	return (1.0 - smoothstep(0.012,0.84,r)) * (0.77 + 0.23*curl.x*curl.y);
}
