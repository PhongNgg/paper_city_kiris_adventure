shader_type canvas_item;

uniform float reveal_x : hint_range(-0.1, 1.3) = 0.2;
uniform float feather : hint_range(0.04, 0.35) = 0.14;
uniform float dark_amount : hint_range(0.0, 0.9) = 0.68;
uniform float edge_glow : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float mask = 1.0 - smoothstep(reveal_x - feather, reveal_x + feather, UV.x);
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 fog_col = mix(tex.rgb, vec3(luma) * vec3(0.55, 0.44, 0.36), 0.72) * (1.0 - dark_amount);
	float band = exp(-pow((UV.x - reveal_x) / (feather * 0.65), 2.0)) * edge_glow;
	vec3 final_rgb = mix(fog_col, tex.rgb, mask) + vec3(1.0, 0.84, 0.42) * band * 0.28;
	COLOR = vec4(final_rgb, tex.a);
}
