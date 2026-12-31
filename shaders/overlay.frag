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
uniform float uHeart;    // how much longer the middle stays white than the edges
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
  if (uHeart > 0.0) {
    // Eight flames were one here: white where it is hot, gold where it ends, and with a ray
    // for each of them. It is light, and lies on what is there without hiding it.
    vec2 d = (q - 0.5) * uSize / uSize.y;
    float ray = 0.5 + 0.5 * cos(8.0 * (atan(d.y, d.x) + 0.245));
    float w = clamp(uWhite - uHeart * min(length(d) * 2.1, 1.0) * (1.08 - 0.26 * ray), 0.0, 1.0);
    w *= w * (3.0 - 2.0 * w);
    float hot = w * w;
    o = vec4(o.rgb * (1.0 - hot) + mix(vec3(1.0, 0.58, 0.18), vec3(1.0, 0.96, 0.88), hot) * w, o.a * (1.0 - hot) + hot);
  } else {
    o = mix(o, vec4(1.0, 0.95, 0.86, 1.0), uWhite);
  }
  o = mix(o, vec4(0.0, 0.0, 0.0, 1.0), uBlack);
  fragColor = clamp(o, 0.0, 1.0);
}
