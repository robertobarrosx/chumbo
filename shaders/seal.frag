#version 460 core
#include "common.glsl"
// The wax on a letter: lit like everything else on the table, warmed from below
// and from above by the two thumbs, and cracking while both of them press.
uniform vec2 uSize;
uniform vec3 uAmb;
uniform vec3 uDir1;      // sprite space: x right, y up, z towards the viewer
uniform vec3 uCol1;
uniform vec3 uDir2;
uniform vec3 uCol2;
uniform vec2 uWarm;      // the thumb of whoever sits below and above, 0..1
uniform float uCrack;    // 0 whole .. 1 about to give
uniform float uAlpha;
uniform sampler2D tColor;
uniform sampler2D tNormal;
uniform sampler2D tCrack; // when each crack opens, 0 first .. 1 never
out vec4 fragColor;

vec3 lit(vec3 base, vec3 n, float rough, vec3 dir, vec3 col) {
  float nl = max(dot(n, dir), 0.0);
  vec3 h = normalize(dir + vec3(0.0, 0.0, 1.0));
  float gloss = mix(140.0, 6.0, sqrt(rough));
  float spec = pow(max(dot(n, h), 0.0), gloss) * (gloss + 8.0) * 0.022;
  return col * nl * (base + spec * mix(vec3(0.35), base * 1.6 + 0.15, 0.6));
}

void main() {
  vec2 q = FlutterFragCoord().xy / uSize;
  vec4 c = texture(tColor, q);
  vec3 base = toLinear(c.rgb / max(c.a, 0.004));
  vec3 nt = texture(tNormal, q).rgb;
  vec3 n = vec3(nt.rg * 2.0 - 1.0, 0.0);
  n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
  // Warm wax shines more and lets the light in.
  float warm = uWarm.x * smoothstep(0.30, 0.95, q.y) + uWarm.y * smoothstep(0.70, 0.05, q.y);
  float rough = nt.b * (1.0 - 0.45 * warm);
  vec3 x = base * uAmb + lit(base, n, rough, uDir1, uCol1) + lit(base, n, rough, uDir2, uCol2);
  x += warm * (base * vec3(2.2, 0.75, 0.4) + vec3(0.10, 0.012, 0.003));
  float when = texture(tCrack, q).r;
  float open = 1.0 - smoothstep(uCrack - 0.10, uCrack, when);
  float fresh = open * smoothstep(uCrack - 0.26, uCrack - 0.04, when);
  x = mix(x, base * 0.03, open * 0.92);
  x += fresh * vec3(3.4, 0.62, 0.10);
  fragColor = vec4(develop(x) * c.a, c.a) * uAlpha;
}
