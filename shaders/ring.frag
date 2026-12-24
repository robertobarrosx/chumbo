#version 460 core
#include "common.glsl"
// The brass ring: a fuse cord that burns while somebody decides, and the hot
// edge that closes while a thumb holds a decision.
uniform vec2 uSize;
uniform float uTime;
uniform float uFuse;     // hold progress, 0..1
uniform float uAngle;    // where the hot edge closes, radians
uniform float uIdle;     // soft invitation glow
uniform vec3 uTint;
uniform float uRadius;   // px
uniform float uCord;     // decision clock: cord left, 1..0
uniform float uCordOn;   // cord visibility, 0..1
uniform float uCordAngle;
uniform float uAlarm;    // last seconds, 0..1
out vec4 fragColor;

float around(vec2 p, float from) {
  float a = atan(p.y, p.x) - from;
  return abs(mod(a + 3.14159265, 6.2831853) - 3.14159265) / 3.14159265;
}

void main() {
  vec2 p = FlutterFragCoord().xy - uSize * 0.5;
  float r = length(p);
  float band = (r - uRadius) / 17.0;
  float wide = smoothstep(4.6, 3.4, abs(band));
  float line = exp(-band * band * 1.7), halo = exp(-abs(band) * 0.85);

  // Hot edge: 0 at the muzzle, 1 at the butt.
  float a = around(p, uAngle), front = 1.0 - uFuse, on = step(0.001, uFuse);
  float n = vnoise(vec2(a * 90.0, uTime * 7.0)) * 0.6 + vnoise(vec2(a * 260.0, uTime * 15.0)) * 0.4;
  float burnt = smoothstep(front - 0.006, front + 0.012, a) * on;
  float tip = exp(-abs(a - front) * 85.0) * on * step(uFuse, 0.999);
  vec3 ember = mix(vec3(1.0, 0.20, 0.03), vec3(1.0, 0.62, 0.20), n);
  float heat = burnt * (0.35 + 0.65 * n) * mix(0.55, 1.0, exp(-max(a - front, 0.0) * 6.0));
  vec3 c = ember * heat * (line * 1.25 + halo * 0.30) + tip * (line * 2.2 + halo * 0.8) * vec3(1.0, 0.82, 0.52);

  float pulse = 0.55 + 0.45 * sin(uTime * 2.6);
  c += uTint * uIdle * pulse * (line * 0.55 + halo * 0.22);

  // Cord: braided, lit from inside where it still has to burn, ash behind.
  float b = around(p, uCordAngle), s = (r - uRadius) / 7.5;
  float cord = exp(-s * s * s * s);
  float braid = 0.62 + 0.38 * sin(b * 420.0 + s * 2.4);
  float left = 1.0 - smoothstep(uCord - 0.004, uCord + 0.004, b);
  vec3 raw = mix(vec3(0.62, 0.40, 0.20), vec3(1.0, 0.16, 0.05), uAlarm * (0.6 + 0.4 * sin(uTime * 11.0)));
  float ash = vnoise(vec2(b * 300.0, s * 3.0));
  float glow = exp(-max(b - uCord, 0.0) * 46.0) * (1.0 - left);
  vec3 body = raw * braid * left * 0.62 + (vec3(0.10, 0.09, 0.085) * (0.5 + ash) + vec3(1.0, 0.24, 0.05) * glow * (0.4 + ash)) * (1.0 - left);
  float cover = cord * uCordOn;
  float head = abs(b - uCord) * 3.14159265 * uRadius;
  float spit = 0.75 + 0.5 * vnoise(vec2(uTime * 33.0, 3.0));
  float spark = exp(-length(vec2(head, (r - uRadius))) / (13.0 * spit)) * 2.4 + exp(-length(vec2(head, (r - uRadius))) / 46.0) * 0.55;
  c += spark * uCordOn * step(0.002, uCord) * mix(vec3(1.0, 0.74, 0.36), vec3(1.0, 0.45, 0.22), uAlarm);

  vec3 light = 1.0 - exp(-c * wide * 1.35);
  fragColor = vec4(light + body * cover * (1.0 - light), cover);
}
