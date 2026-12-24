#version 460 core
#include "common.glsl"
uniform vec2 uSize;
uniform float uAge;      // 0 birth .. 1 gone
uniform float uSeed;
uniform float uDensity;
uniform vec3 uColor;     // light falling on the smoke
uniform vec2 uDrift;     // blast direction
out vec4 fragColor;

void main() {
  vec2 p = (FlutterFragCoord().xy / uSize - 0.5) * 2.0;
  float grow = 0.30 + 0.62 * (1.0 - pow(1.0 - uAge, 2.6));
  vec2 q = p / grow;
  q -= uDrift * (0.10 + uAge * 0.35) * (1.0 - dot(p, p));
  float t = uAge * 2.4;
  vec2 s = q * 1.7 + uSeed * 31.0;
  vec2 warp = vec2(fbm3(s + t * 0.6), fbm3(s + 7.7 - t * 0.5)) - 0.44;
  float n = fbm3(s * 1.4 + warp * 2.6 - uDrift * t * 0.5);
  float puff = smoothstep(1.0, 0.15, length(q));
  float d = clamp((n - 0.30 - uAge * 0.18) * 2.3, 0.0, 1.0) * puff;
  // Cheap self-shadowing from the density gradient towards the blast.
  float shade = clamp(0.55 + (n - fbm3(s * 1.4 + warp * 2.6 + vec2(0.16, -0.2))) * 2.4, 0.15, 1.3);
  float fade = smoothstep(0.0, 0.04, uAge) * pow(1.0 - uAge, 1.5);
  float edge = smoothstep(1.0, 0.8, max(abs(p.x), abs(p.y)));
  float a = clamp(d * fade * uDensity * edge, 0.0, 0.92);
  fragColor = vec4(develop(uColor * shade) * a, a);
}
