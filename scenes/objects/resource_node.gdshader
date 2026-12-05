shader_type canvas_item;

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float highlight : hint_range(0.0, 1.0) = 0.0;
uniform float highlight_strength : hint_range(0.0, 0.5) = 0.16;

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	vec3 rgb = base.rgb + vec3(highlight * highlight_strength);
	rgb = mix(rgb, vec3(1.0), flash);
	COLOR = vec4(rgb, base.a);
}
