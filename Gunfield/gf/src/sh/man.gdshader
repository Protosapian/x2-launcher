shader_type spatial;
render_mode cull_disabled;
#include "man.gdshaderinc"
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap, repeat_enable;
uniform float metal = 0.;
uniform float rough = 1.;
uniform vec3 tint = vec3(1.);
void vertex() {
	bp = CUSTOM0.xyz;
	headw = CUSTOM0.w;
	limb = COLOR;
	lt = UV2.x;
	bn = NORMAL;
}
void fragment() {
	vec3 c = texture(alb, UV).rgb * tint;
	vec4 o = texture(orm, UV);
	float r = o.g * rough;
	float m = o.b * metal;
	vec3 nm = texture(nrm, UV).rgb;
	float wet = 0.;
	if (nw > 0 || hidden > 0 || keep >= 0 || cuts[0] < 9. || cuts[1] < 9. || cuts[2] < 9. || cuts[3] < 9. || cuts[4] < 9.) {
		vec3 nz = tri_noise(bp * 5.);
		vec3 nf = tri_noise(bp * 17.);
		if (gone(nz)) {
			discard;
		}
		float hole = 0.;
		float raw = 0.;
		for (int k = 0; k < 5; k++) {
			if (cuts[k] < 9. && weight(k) > .3) {
				wet = max(wet, 1. - smoothstep(.01, .13 + .12 * nz.r, abs(lt - cuts[k])));
			}
		}
		for (int i = 0; i < nw; i++) {
			vec3 q = bp - wound[i].xyz;
			float R = wound[i].w;
			float d = length(q) + ((nf.g - .5) * .8 + (nz.b - .5) * .7) * R;
			if (winfo[i].y > .5 && d < R) {
				discard;
			}
			vec3 s = q;
			s.y *= s.y < 0. ? .5 : 1.25;
			float S = winfo[i].x;
			wet = max(wet, 1. - smoothstep(S * .55, S, length(s) + (nz.r - .5) * S * .9 + (nf.g - .5) * S * .35));
			hole = max(hole, 1. - smoothstep(R * .75, R * 1.05, d));
			raw = max(raw, 1. - smoothstep(R * 1.02, R * (winfo[i].y > 1.5 ? 1.22 : 1.6), d));
		}
		vec3 blood = mix(vec3(.12, .004, .005), vec3(.045, .002, .003), nf.r);
		c = mix(c, c * vec3(.30, .035, .035) + blood * .55, wet * .93);
		r = mix(r, .28 + .25 * nf.g, wet * .85);
		m *= 1. - wet;
		c = mix(c, tri_flesh(bp * 9.) * vec3(.38, .22, .22), raw);
		c = mix(c, vec3(.022, .001, .002), hole);
		r = mix(r, .22, max(raw, hole));
	}
	ALBEDO = c;
	NORMAL_MAP = nm;
	ROUGHNESS = r;
	METALLIC = m;
	SPECULAR = mix(.35, .6, wet);
}
