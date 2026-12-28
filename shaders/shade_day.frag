#version 460 core
#include "common.glsl"
#include "sun.glsl"
// The shadow of whatever is on the table, as long as the sun is low. There is none
// where the blind has already taken the sun away.
uniform vec2 uSize;      // the picture of what throws it
uniform vec2 uReach;     // how far that of its top falls
uniform vec2 uPole;      // or, for a candle: how thick it is, and how far it reaches along x; below zero there is only the blind, over what is already painted
uniform vec4 uPlace;     // as in `sprite_day.frag`
uniform vec3 uSun;       // tangent of the height of the sun, how far the slats are open, and how dark it is without it
uniform vec3 uLeft;      // what the slats leave of each colour of what is already painted
uniform sampler2D tColor;
out vec4 fragColor;

void main() {
  vec2 l = FlutterFragCoord().xy;
  float dark = 0.0, sun = blind(uPlace.zw + vec2(uPlace.x * l.x - uPlace.y * l.y, uPlace.y * l.x + uPlace.x * l.y), 0.0, uSun.x, uSun.y);
  if (uPole.x > 0.0) {
    float t = clamp(l.x, 0.0, uPole.y), edge = 1.0 + 0.010 * t;
    dark = 1.0 - smoothstep(-edge, edge, length(l - vec2(t, 0.0)) - uPole.x);
    dark = max(dark, (1.0 - smoothstep(0.6, 2.6, abs(l.y))) * step(uPole.y, l.x) * (1.0 - smoothstep(12.0, 20.0, l.x - uPole.y - uPole.x)));
  } else if (uPole.x == 0.0 && sun > 0.0) {
    // All of it from the foot to the top, one over the other: a single one of them is not
    // yet a whole shadow, and no edge of the last shows.
    float left = 1.0;
    for (int i = 0; i < 16; i++) {
      vec2 q = (l - uReach * float(i) / 15.0) / uSize, in_ = step(0.0, q) * step(q, vec2(1.0));
      left *= 1.0 - 0.62 * texture(tColor, q).a * in_.x * in_.y;
    }
    dark = 1.0 - left;
  }
  float k = dark * sun * uSun.z;
  fragColor = uPole.x < 0.0 ? vec4(mix(uLeft, vec3(1.0), sun), 1.0) : vec4(vec3(0.016, 0.020, 0.036) * k, k);
}
