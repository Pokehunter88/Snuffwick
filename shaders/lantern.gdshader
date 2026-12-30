shader_type canvas_item;

uniform vec3 mix_color : source_color = vec3(0, 0, 0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform bool off = false;

uniform vec4 clr : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform int type : hint_enum("Disable", "Round", "Square") = 2;
uniform float thickness = 1.0;

const vec2[8] DIRECTIONS = {
	vec2(1.0, 0.0),
	vec2(0.0, 1.0),
	vec2(-1.0, 0.0),
	vec2(0.0, -1.0),
	vec2(1.0, 1.0),
	vec2(-1.0, 1.0),
	vec2(-1.0, -1.0),
	vec2(1.0, -1.0)
};

const float threshold = 0.8;

bool is_yellow(vec4 c) {
    return c.a > 0.5 && c.r > threshold && c.g > threshold;
}

float gtz(float input) { return max(0, sign(input)); }

float check(sampler2D tex, vec2 from, vec2 size) {
	float result = 0.0;
	for (int i = 0; i < 4 * type; i++) {
		result += texture(tex, from + DIRECTIONS[i] * size * thickness).a;
	}
	return gtz(result);
}

void fragment() {
    vec4 c = texture(TEXTURE, UV);
    vec2 px = TEXTURE_PIXEL_SIZE;
	
	if (is_yellow(c) && off) {
    	c.rgb = mix(c.rgb, mix_color, amount);
	}
	
    COLOR = c;
	COLOR = mix( COLOR, clr, check(TEXTURE, UV, TEXTURE_PIXEL_SIZE) * (1.0 - gtz(COLOR.a)) );
}