#version 460 core
#include "common.glsl"
#include "sun.glsl"
// The table once the night is over: what `table.frag` makes of it, without the stairs
// and with the sun.
uniform vec2 uSize;
uniform vec3 uLamp;
uniform vec3 uFill;
uniform vec3 uCan1;
uniform vec3 uCan2;
uniform vec3 uHide;      // the leather and the cloth of the night, linear
uniform vec3 uFelt;
uniform vec3 uHideDay;   // and those the day gives back
uniform vec3 uFeltDay;
uniform vec4 uSun;       // tangent of the height of the sun, now and when it came in; how far the slats are open; how much of the colours is back wherever they are
uniform vec2 uLow;       // what the two pictures of the sun are worth, low and high
uniform vec3 uRay;       // its colour
uniform vec3 uSky;       // and that of the sky, with the strength of its picture
uniform float uHaze;     // the air of the room, seen in that light
uniform float uTime;
uniform vec4 uBird;
uniform sampler2D tAlbedo;
uniform sampler2D tL1;
uniform sampler2D tL2;
uniform sampler2D tSun;  // sun low, sun high, sky
out vec4 fragColor;

void main() {
  vec2 p = FlutterFragCoord().xy, uv = p / uSize, c = p - uSize * 0.5;
  float r = length(c), far = abs(c.y);
  vec3 a = toLinear(texture(tAlbedo, uv).rgb);
  vec3 l1 = texture(tL1, uv).rgb; l1 *= l1;
  vec3 l2 = texture(tL2, uv).rgb; l2 *= l2;
  vec3 l3 = texture(tSun, uv).rgb; l3 *= l3;
  float gold = a.g / max(a.r, 1e-4), green = (a.g - a.r) / max(a.g, 1e-4);
  float hide = (1.0 - smoothstep(0.16, 0.42, gold)) * (1.0 - smoothstep(396.0, 404.0, r));
  float felt = smoothstep(0.05, 0.35, green) * step(430.0, far) * step(far, 890.0);
  // The cloth lies deep in its trays and the brass stands proud of the wood: that is
  // where a stripe breaks.
  float z = mix(0.08 * step(391.0, r) * step(r, 441.0), -0.26, felt);
  vec2 q = c / 100.0;
  float ray = blind(q, z, uSun.x, uSun.z);
  if (uBird.w > 0.0) ray *= passing(q, z, uSun.x, uBird);
  // The colour of the table is only true where the sun has already been.
  float v = 15.4 - dot(q, PANE), was = (z + v * uSun.y / FACE - 0.35) / PITCH, gone = v * (uSun.x - uSun.y) / FACE / PITCH;
  float thin = mix(0.56, 0.5 * (0.74 * uSun.x / FACE + 0.05) / PITCH, uSun.z);
  float back = smoothstep(-0.10, 0.10, fract(was + 0.5) + gone - 0.5 - thin) * step(0.001, uSun.z);
  back = max(max(back, smoothstep(0.05, 0.5, ray)), uSun.w);
  a = mix(a, mix(uHide, uHideDay, back) * (a.r / 0.078), hide);
  a = mix(a, mix(uFelt, uFeltDay, back) * (a.g / 0.0262), felt);
  vec3 light = uLamp * l1.r + uFill * l1.g + uCan1 * l2.r + uCan2 * l2.g + uSky * l3.b + uRay * ray * dot(l3.rg, uLow);
  vec3 x = a * light;
  // What hangs in the air is lit as well, and nothing is quite black by day.
  if (uHaze > 0.0) x += uRay * uHaze * (0.0012 + 0.0060 * vnoise(q * 0.42 + vec2(uTime * 0.05, -uTime * 0.031))) * (0.35 + 0.65 * ray) * uSun.z;
  fragColor = vec4(develop(x), 1.0);
}
