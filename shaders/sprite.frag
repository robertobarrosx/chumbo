#version 460 core
#include "common.glsl"
// Baked beauty under the table lights, plus two live lights through the normal map.
uniform vec2 uSize;
uniform vec4 uSrc;       // uv rect: x, y, w, h
uniform vec3 uAmb;
uniform vec3 uDir1;      // sprite space: x right, y up, z towards the viewer
uniform vec3 uCol1;
uniform vec3 uDir2;
uniform vec3 uCol2;
uniform vec4 uHeat;      // glowing cut: x position (0..1), width, intensity; how much of the paper is burnt
uniform float uAlpha;
uniform float uLift;     // selection glow
uniform sampler2D tColor;
uniform sampler2D tNormal;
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
  vec2 uv = uSrc.xy + q * uSrc.zw;
  vec4 c = texture(tColor, uv);
  vec3 base = toLinear(c.rgb / max(c.a, 0.004));
  vec3 nt = texture(tNormal, uv).rgb;
  vec3 n = vec3(nt.rg * 2.0 - 1.0, 0.0);
  n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
  vec3 x = base * uAmb + lit(base, n, nt.b, uDir1, uCol1) + lit(base, n, nt.b, uDir2, uCol2);
  float cut = (q.x - uHeat.x) / uHeat.y;
  x += uHeat.z * exp(-cut * cut) * vec3(6.0, 1.35, 0.12) * (0.35 + base * 2.0);
  x += uLift * base * vec3(1.0, 0.72, 0.38);
  float a = c.a * uAlpha;
  if (uHeat.w > 0.0) {
    // From the near edge up, unevenly: soot, a hot rim, and then no paper.
    float gone = uHeat.w * 1.30 - mix(fbm3(q * vec2(6.0, 8.0) + 3.1) * 1.15, 1.0 - q.y, 0.55) - 0.04;
    x = mix(x, base * 0.015, smoothstep(-0.30, -0.03, gone));
    x += exp(-gone * gone * 900.0) * vec3(7.0, 1.7, 0.22) * (0.55 + 0.9 * vnoise(q * 34.0));
    a *= 1.0 - smoothstep(0.012, 0.034, gone);
  }
  fragColor = vec4(develop(x) * a, a);
}
