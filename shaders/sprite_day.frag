#version 460 core
#include "common.glsl"
#include "sun.glsl"
// What `sprite.frag` draws, with the sun for its second light: it comes through the
// same slats as the one on the wood, and gets to whatever stands up higher or lower.
uniform vec2 uSize;
uniform vec4 uSrc;       // uv rect: x, y, w, h
uniform vec3 uAmb;
uniform vec3 uDir1;      // sprite space: x right, y up, z towards the viewer
uniform vec3 uCol1;
uniform vec3 uDir2;      // the sun
uniform vec3 uCol2;
uniform vec3 uHeat;      // glowing cut: x position (0..1), width, intensity
uniform float uAlpha;
uniform float uLift;     // selection glow
uniform vec4 uPlace;     // where it lies: its x axis, and its first corner, in units of the table
uniform vec3 uSun;       // tangent of the height of the sun, how far the slats are open, and how high over the table this is
uniform vec2 uStand;     // for what stands up and is seen from the side: the y of its foot, and how much of it is one of its pixels
uniform vec4 uBird;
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
  vec2 l = FlutterFragCoord().xy, q = l / uSize, uv = uSrc.xy + q * uSrc.zw;
  vec4 c = texture(tColor, uv);
  vec3 base = toLinear(c.rgb / max(c.a, 0.004));
  vec3 nt = texture(tNormal, uv).rgb;
  vec3 n = vec3(nt.rg * 2.0 - 1.0, 0.0);
  n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
  float up = max(uStand.x - l.y, 0.0);
  l.y += up;
  vec2 p = uPlace.zw + vec2(uPlace.x * l.x - uPlace.y * l.y, uPlace.y * l.x + uPlace.x * l.y);
  float z = uSun.z + up * uStand.y, ray = blind(p, z, uSun.x, uSun.y);
  if (uBird.w > 0.0) ray *= passing(p, z, uSun.x, uBird);
  vec3 x = base * uAmb + lit(base, n, nt.b, uDir1, uCol1) + lit(base, n, nt.b, uDir2, uCol2 * ray);
  float cut = (q.x - uHeat.x) / uHeat.y;
  x += uHeat.z * exp(-cut * cut) * vec3(6.0, 1.35, 0.12) * (0.35 + base * 2.0);
  x += uLift * base * vec3(1.0, 0.72, 0.38);
  float a = c.a * uAlpha;
  fragColor = vec4(develop(x) * a, a);
}
