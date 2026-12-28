// The glass mask and mullions are supplied by the facade. Y points down.
float soft_box(vec2 p, vec2 center, vec2 extent, float aa) {
	vec2 d = abs(p - center) - extent;
	return 1.0 - smoothstep(-aa, aa, max(d.x, d.y));
}

float room_seed(vec2 cell) {
	vec3 key = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	key += dot(key, key.yzx + 33.33);
	return fract((key.x + key.y) * key.z);
}

vec3 apartment(vec2 p, float seed, float aa, float angle, float seconds, float variant) {
	float phase = fract(seed * 127.9);
	vec2 back = p + vec2(0.15 * angle, -0.035);
	vec3 gold = mix(vec3(1.0,0.52,0.23), vec3(1.0,0.86,0.52), phase);
	if (variant < 0.16) gold = vec3(0.52,0.77,0.89);
	float light = 0.72 + 0.2 * back.y;
	float shade = 0.0;
	if (variant < 0.38) {
		// Bookshelves and a reading lamp.
		shade = soft_box(back, vec2(0.76,0.56), vec2(0.22,0.45), aa) * 0.61;
		shade += soft_box(back, vec2(0.69,0.31),vec2(0.045,0.091),aa) * 0.34;
		shade += soft_box(back, vec2(0.80,0.27),vec2(0.040,0.135),aa) * 0.24;
		shade += soft_box(back, vec2(0.76,0.42), vec2(0.22,0.032), aa) * 0.30;
		shade += soft_box(back, vec2(0.76,0.69), vec2(0.22,0.032), aa) * 0.30;
		shade += soft_box(back, vec2(0.24,0.69), vec2(0.024,0.27), aa) * 0.72;
		light += 0.62 * soft_box(back, vec2(0.24,0.38), vec2(0.115 + 0.31*(back.y-0.38),0.083), aa);
	} else if (variant < 0.72) {
		// Pendant, dining table, chair backs.
		shade = soft_box(back,vec2(0.34,0.11),vec2(0.017,0.12),aa) * 0.75;
		shade += soft_box(back,vec2(0.34,0.23),vec2(0.14,0.044),aa)*0.84;
		light += 0.44 * exp(-16.0 * dot(back-vec2(0.34,0.33),back-vec2(0.34,0.33)));
		shade += soft_box(back,vec2(0.45,0.81),vec2(0.46,0.043),aa);
		shade += soft_box(back,vec2(0.76,0.83),vec2(0.085,0.23),aa)*0.78;
	} else {
		// Framed picture and a sofa.
		shade = soft_box(back,vec2(0.32,0.30),vec2(0.19,0.14),aa)*0.72
			- soft_box(back,vec2(0.32,0.30),vec2(0.145,0.094),aa)*0.45;
		shade += soft_box(back,vec2(0.56,0.91),vec2(0.36,0.23),aa)*0.70;
		shade += soft_box(back,vec2(0.74,0.84),vec2(0.12,0.24),aa)*0.25;
		shade += soft_box(back,vec2(0.82,0.41),vec2(0.020,0.34),aa)*0.56;
		light += 0.68 * soft_box(back,vec2(0.82,0.22),vec2(0.086+0.32*back.y,0.11),aa);
	}
	// A single quiet crossing with a pause. Each apartment has its own interval.
	float cycle = fract(seconds / (13.0 + 17.0 * fract(seed * 43.1 + 0.23)) + phase);
	if (cycle < 0.29 && seed > 0.06) {
		float walk = smoothstep(0.0,0.15,cycle)*0.47 + smoothstep(0.16,0.29,cycle)*0.53;
		float x = mix(-0.25,1.25,phase < 0.5 ? walk : 1.0-walk);
		vec2 q = p - vec2(x + 0.055*angle, 0.34 + 0.012*sin(cycle*113.0));
		float head = length(q*vec2(0.92,1.0)) - 0.116;
		float shoulders = smoothstep(0.09,0.205,q.y);
		float body = max(abs(q.x) - (0.058 + 0.086*shoulders + 0.047*q.y), 0.082-q.y);
		float shadow = 1.0 - smoothstep(-aa, aa + 0.021, min(head, body));
		shade = max(shade, 0.975*shadow);
	}
	// A foreground curtain and plants move less than the rear wall.
	if (variant > 0.53) {
		vec2 pot = vec2(0.19,0.87);
		shade = max(shade,soft_box(p,pot,vec2(0.071,0.085),aa)*0.86);
		for (int i=0; i<3; i++) {
			float side = float(i)-1.0;
			vec2 leaf = p - pot - vec2(side*0.058,-0.149+0.036*abs(side));
			leaf.x += side*leaf.y*0.58;
			float shape = length(leaf*vec2(1.0,0.41));
			shade = max(shade,0.85*(1.0-smoothstep(0.027-aa,0.039+aa,shape)));
		}
	}
	float curtain = 1.0 - smoothstep(0.08,0.11+aa,min(p.x,1.0-p.x) - variant*0.09*p.y);
	float folds = 0.62 + 0.13*cos(p.x*92.0)*(1.0-smoothstep(0.02,0.06,aa));
	float blind = 1.0-smoothstep(0.075+phase*0.13-aa,0.075+phase*0.13+aa,p.y);
	float reveal = 0.78 + 0.22*smoothstep(0.0,0.19,min(p.x,1.0-p.x));
	return gold * light * (1.0-clamp(shade,0.0,0.975)) * (1.0-folds*curtain)
		* (1.0-0.56*blind) * reveal;
}
