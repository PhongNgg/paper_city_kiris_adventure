shader_type canvas_item;

uniform int unlocked_chapter : hint_range(1, 5) = 1;
uniform int current_chapter : hint_range(1, 5) = 1;
uniform float locked_brightness : hint_range(0.15, 0.8) = 0.36;
uniform float locked_desaturate : hint_range(0.0, 1.0) = 0.55;
uniform float edge_softness : hint_range(0.02, 0.18) = 0.08;

float box_mask(vec2 uv, vec2 mn, vec2 mx, float soft) {
	vec2 a = smoothstep(mn - soft, mn + soft, uv);
	vec2 b = 1.0 - smoothstep(mx - soft, mx + soft, uv);
	return a.x * a.y * b.x * b.y;
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float s = edge_softness;
	float m1 = box_mask(UV, vec2(0.00, 0.30), vec2(0.33, 1.00), s);
	float m2 = box_mask(UV, vec2(0.15, 0.00), vec2(0.52, 0.54), s);
	float m3 = box_mask(UV, vec2(0.30, 0.46), vec2(0.75, 1.00), s);
	float m4 = box_mask(UV, vec2(0.49, 0.00), vec2(0.84, 0.62), s);
	float m5 = box_mask(UV, vec2(0.78, 0.00), vec2(1.00, 1.00), s);

	float lit = m1;
	if (unlocked_chapter >= 2) lit = max(lit, m2);
	if (unlocked_chapter >= 3) lit = max(lit, m3);
	if (unlocked_chapter >= 4) lit = max(lit, m4);
	if (unlocked_chapter >= 5) lit = max(lit, m5);
	lit = clamp(lit, 0.0, 1.0);

	float cur_m = (current_chapter == 1) ? m1 :
				  (current_chapter == 2) ? m2 :
				  (current_chapter == 3) ? m3 :
				  (current_chapter == 4) ? m4 : m5;

	float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
	vec3 dark_tint = mix(col.rgb, vec3(luma) * vec3(0.78, 0.86, 1.05), locked_desaturate) * locked_brightness;
	vec3 lit_col = col.rgb * (1.0 + 0.08 * cur_m);
	COLOR = vec4(mix(dark_tint, lit_col, lit), col.a);
}
