shader_type spatial;
// 前景车材质（Hao 18:31 标准）：GLB 为单张色板贴图，按颜色分类分材质。
// 车漆：粗糙度 0.28、金属度 0.40；玻璃：独立深色、粗糙度 0.15、金属度 0.35。
// 环境反射用静态环境贴图（霓虹竖光带+路灯），不加实时反射相机；
// 路灯/霓虹真实光源的镜面高光沿车顶肩线与玻璃斜面连续出现，车身保持暗。
uniform sampler2D colormap : source_color, filter_nearest_mipmap;
uniform sampler2D env_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float paint_rough = 0.28;
uniform float paint_metal = 0.40;
uniform float glass_rough = 0.15;
uniform float glass_metal = 0.35;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 c = texture(colormap, UV).rgb;
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = mx - mn;
	// 分类（实测 GLB 色板）：玻璃=苍白蓝近白；车漆=高饱和橙/蓝；
	// 前灯=黄、尾灯=深红；其余灰蓝=饰条/下车身/轮胎
	float is_head = step(0.90, c.r) * step(0.65, c.g) * step(c.b, 0.35);
	float is_tail = step(0.75, c.r) * step(c.g, 0.30) * (1.0 - is_head);
	float is_light = clamp(is_head + is_tail, 0.0, 1.0);
	float is_glass = step(0.78, mn) * (1.0 - is_light);
	float is_paint = step(0.24, sat) * (1.0 - is_glass) * (1.0 - is_light);
	float is_trim = clamp(1.0 - is_glass - is_light - is_paint, 0.0, 1.0);

	// 车身保持暗：降饱和 + 压暗，不靠整车提亮
	float grey = (c.r + c.g + c.b) / 3.0;
	vec3 paint_alb = mix(c, vec3(grey), 0.55) * vec3(0.40, 0.43, 0.52);
	vec3 glass_alb = vec3(0.015, 0.030, 0.050);
	vec3 trim_alb = c * vec3(0.35, 0.37, 0.44);
	vec3 alb = paint_alb * is_paint + glass_alb * is_glass
		+ trim_alb * is_trim + c * 0.55 * is_light;
	ALBEDO = alb;
	ROUGHNESS = paint_rough * is_paint + glass_rough * is_glass
		+ 0.85 * is_trim + 0.30 * is_light;
	METALLIC = paint_metal * is_paint + glass_metal * is_glass
		+ 0.10 * is_trim + 0.20 * is_light;
	SPECULAR = 0.65;

	// 静态环境反射：反射向量采样等距柱状环境图，菲涅尔加权
	vec3 vdir = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 rdir = reflect(-vdir, normalize(wn));
	vec2 euv = vec2(atan(rdir.z, rdir.x) / 6.28318 + 0.5,
		acos(clamp(rdir.y, -1.0, 1.0)) / 3.14159);
	vec3 env = texture(env_tex, euv).rgb;
	float fres = pow(1.0 - clamp(dot(normalize(wn), vdir), 0.0, 1.0), 3.0);
	float env_amt = (0.34 + 0.66 * fres)
		* (0.85 * is_paint + 0.80 * is_glass + 0.12 * is_trim + 0.3 * is_light);
	EMISSION = env * env_amt + c * 1.1 * is_light;
}
