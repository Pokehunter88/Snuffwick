shader_type canvas_item;

uniform vec3 mix_color : source_color = vec3(0, 0, 0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform bool off = false;

const float threshold = 0.8;

bool is_yellow(vec4 c) {
    return c.a > 0.5 && c.r > threshold && c.g > threshold;
}

void fragment() {
    vec4 c = texture(TEXTURE, UV);
    vec2 px = TEXTURE_PIXEL_SIZE;
	
	if (is_yellow(c) && off) {
    	c.rgb = mix(c.rgb, mix_color, amount);
	}
	
    COLOR = c;
}