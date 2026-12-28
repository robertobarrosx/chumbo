#version 460 core
#include "common.glsl"
// The stock of the gun from close by, under a flame that a finger carries over it.
uniform vec2 uSize;
uniform vec4 uFlame;     // where it is over the picture, in widths of it: x, y, height; and how strong
uniform vec4 uPick;      // the tack being read: x, y, radius of its head; and how much it shines
uniform sampler2D tColor;
uniform sampler2D tNormal;
out vec4 fragColor;

void main() {
  vec2 q = FlutterFragCoord().xy / uSize, wide = vec2(1.0, uSize.y / uSize.x);
  vec4 c = texture(tColor, q);
  vec3 base = toLinear(c.rgb / max(c.a, 0.004)), nt = texture(tNormal, q).rgb;
  vec3 n = vec3(nt.rg * 2.0 - 1.0, 0.0);
  n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
  // Up is up in the normals, and down in the picture.
  vec3 way = vec3((uFlame.xy - q) * wide * vec2(1.0, -1.0), uFlame.z);
  float far = dot(way, way);
  vec3 l = way / sqrt(far), h = normalize(l + vec3(0.0, 0.0, 1.0));
  float gloss = mix(140.0, 6.0, sqrt(nt.b)), spec = pow(max(dot(n, h), 0.0), gloss) * (gloss + 8.0) * 0.022;
  float near = uFlame.w * uFlame.z * uFlame.z / far;
  vec3 x = base * vec3(0.20, 0.175, 0.165);
  x += vec3(1.0, 0.60, 0.27) * near * max(dot(n, l), 0.0) * (base + spec * mix(vec3(0.35), base * 1.6 + 0.15, 0.6));
  float d = length((q - uPick.xy) * wide) / uPick.z;
  x += base * vec3(1.0, 0.74, 0.40) * 2.6 * uPick.w * (1.0 - smoothstep(0.86, 1.02, d));
  x += vec3(1.0, 0.50, 0.17) * 0.75 * uPick.w * exp(-pow((d - 1.0) * 1.7, 2.0)) * step(1.0, d);
  fragColor = vec4(develop(x) * c.a, c.a);
}
