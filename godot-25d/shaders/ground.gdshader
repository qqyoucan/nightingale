shader_type spatial;
// 湿沥青：Hao 提供真实 PBR 材质（Poly Haven CC0 street_asphalt 512）。
// 基础粗糙度偏高，积水 mask（低频平滑）内压低粗糙度并呈现真实平面反射：
// 镜像相机渲染场景纹理投影采样 + 弱法线扰动，霓虹闪烁同步。
// 法线 OpenGL Y+，低强度避免噪点黑斑与每帧抖动。
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : filter_linear_mipmap, repeat_enable, hint_normal;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D puddle_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D refl_tex : filter_linear, repeat_disable;
uniform mat4 refl_vp;
uniform vec3 cam_pos;
uniform float refl_strength : hint_range(0.0, 2.0) = 1.1;
uniform float alb_lift : hint_range(0.5, 3.0) = 1.0; // 昼夜: 白天抬沥青, 夜晚1.0原样
uniform float wetness : hint_range(0.0, 1.0) = 1.0; // 地面湿润度: 雨中升/雨停后缓降/晴天干
uniform float rain_f : hint_range(0.0, 1.0) = 0.0; // 正在下雨强度(涟漪扰动)

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wp.xz / 3.5; // 512 贴图约 3.5m 一铺，明确尺度
	vec3 alb = texture(albedo_tex, uv).rgb;
	float rough_t = texture(rough_tex, uv).r;
	vec3 nrm = texture(normal_tex, uv).rgb;
	// 水坑不固定常驻: 低洼 mask 固定, 显隐/面积由湿润度驱动;
	// 干时阈值抬到 mask 之上=完全消失, 越湿水坑越大; 雨停后随湿润度缩小干涸
	float mask = texture(puddle_tex, wp.xz / 11.0).r;
	float puddle = smoothstep(mix(0.96, 0.58, wetness), mix(1.08, 0.76, wetness), mask)
		* smoothstep(0.04, 0.30, wetness);
	// 干路面相对干净明亮(保留沥青质感), 湿润压暗, 积水处更暗
	alb *= mix(mix(0.42, 0.30, wetness), 0.20, puddle) * alb_lift;
	ALBEDO = alb;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = mix(0.35, 0.12, puddle);
	ROUGHNESS = mix(clamp(mix(0.88, 0.72, wetness) + rough_t * 0.25, 0.0, 1.0), 0.07, puddle);
	METALLIC = 0.0;
	SPECULAR = 0.5;

	vec4 clip = refl_vp * vec4(wp, 1.0);
	vec2 ruv = clip.xy / max(clip.w, 0.001) * 0.5 + 0.5;
	ruv.x = 1.0 - ruv.x;
	// 涟漪扰动只在下雨时明显, 雨停后平静水面倒影(扰动回落)
	vec2 distort = (nrm.xy - 0.5) * (0.0008 + puddle * (0.0012 + rain_f * 0.0035));
	vec3 refl = texture(refl_tex, clamp(ruv + distort, vec2(0.002), vec2(0.998))).rgb;

	vec3 view_dir = normalize(cam_pos - wp);
	float fres = pow(1.0 - clamp(view_dir.y, 0.0, 1.0), 3.0);
	float amt = puddle * mix(0.38, 0.68, fres)
		+ (1.0 - puddle) * mix(0.008, 0.03, wetness) * fres;
	vec3 lifted = alb * 0.16 + vec3(0.007, 0.009, 0.014);
	EMISSION = refl * amt * refl_strength + lifted * (1.0 - puddle * 0.55);
}
