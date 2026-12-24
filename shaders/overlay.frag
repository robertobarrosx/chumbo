#version 460 core
#include "common.glsl"
// Vignette, film grain and per-edge damage. Drawn over everything without reading it back.
uniform vec2 uSize;
uniform float uTime;
uniform float uVignette;
uniform float uGrain;
uniform vec2 uBlood;     // top edge, bottom edge
uniform float uWhite;
uniform float uBlack;
uniform float uFocus;    // tunnel vision while a trigger is held
out vec4 fragColor;

void main() {
  vec2 q = FlutterFragCoord().xy / uSize;
  vec2 c = (q - 0.5) * vec2(1.0, 1.12);
  float r = dot(c, c);
  float dark = clamp(smoothstep(0.10, 0.52, r) * uVignette + smoothstep(0.05, 0.30, r) * uFocus * 0.72, 0.0, 0.97);
  vec3 col = vec3(0.0);
  float a = dark;
  // The noise is the dear part of this full-screen pass: only when it shows.
  if (uBlood.x + uBlood.y > 0.002) {
    float n = fbm3(vec2(q.x * 7.0, q.y * 13.0));
    float top = smoothstep(0.30, 0.0, q.y + (n - 0.44) * 0.16 + (0.25 - abs(q.x - 0.5)) * 0.14) * uBlood.x;
    float bot = smoothstep(0.30, 0.0, 1.0 - q.y + (n - 0.44) * 0.16 + (0.25 - abs(q.x - 0.5)) * 0.14) * uBlood.y;
    float blood = clamp(max(top, bot), 0.0, 1.0);
    col = vec3(0.34, 0.010, 0.012) * (0.55 + n) * blood;
    a = max(a, blood * 0.88);
  }
  vec4 o = vec4(col * a, a);
  if (uGrain > 0.0) {
    float g = hash(floor(FlutterFragCoord().xy * 1.15) + fract(uTime * 7.13) * 91.0) - 0.5;
    o += max(g, 0.0) * uGrain * vec4(1.0, 0.97, 0.9, 0.0);
    o.a += max(-g, 0.0) * uGrain;
  }
  o = mix(o, vec4(1.0, 0.95, 0.86, 1.0), uWhite);
  o = mix(o, vec4(0.0, 0.0, 0.0, 1.0), uBlack);
  fragColor = clamp(o, 0.0, 1.0);
}
