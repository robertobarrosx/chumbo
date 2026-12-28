#version 460 core
#include "common.glsl"
// Relights the path-traced table: albedo times the sum of baked light passes.
uniform vec2 uSize;
uniform vec3 uLamp;
uniform vec3 uFill;
uniform vec3 uMuzzle;
uniform vec3 uCan1;
uniform vec3 uCan2;
uniform vec3 uRed;
uniform vec2 uSwing;     // lamp centre offset, px
uniform vec4 uSpot;      // free point light: xy px, radius px, intensity
uniform vec3 uSpotColor;
uniform vec2 uDark;      // per-side darkness (top, bottom), 0..1
uniform vec3 uHide;      // leather of the wheel, linear
uniform vec3 uFelt;      // cloth of the trays, linear
uniform vec4 uWell;      // the leather over the cellar: how far it has sunk (0..1) and turned (0..60 degrees), the light of the fire below, and how far the stud has dropped
uniform vec4 uRise;      // where that light comes from, off the centre; how much of it hangs in the air; time
uniform float uGold;     // what fire that is: 0 the blue one, 1 the one of the morning
uniform sampler2D tAlbedo;
uniform sampler2D tL1;
uniform sampler2D tL2;
out vec4 fragColor;

float cone(vec2 d) { float q = 1.0 + dot(d, d) / 1.21e6; return 1.0 / (q * q); }

// The leather opens like an iris: eight blades with the curve of the brass they
// go under, each on a pin at the rim. At sixty degrees nothing is left of them.
const float RIM = 391.0, SLICE = 0.78539816, SHUT = 1.04719755, FIRST = 0.39269908;
vec2 way(float t) { return vec2(cos(t), sin(t)); }

// The blade that shows at [c] with [left] still to turn, how far [c] is inside
// its own edge, and how far under the edge of the one that lies on it.
vec3 blade(vec2 c, float left) {
  float r = max(length(c), 0.5), d = 2.0 * RIM * sin(left * 0.5), lean = FIRST + left * 0.5 - 1.57079633;
  float w = acos(clamp((r * r + d * d - RIM * RIM) / (2.0 * r * d), -1.0, 1.0));
  float i = floor((atan(c.y, c.x) - lean - w) / SLICE);
  return vec3(i, length(c - d * way(lean + i * SLICE)) - RIM, RIM - length(c - d * way(lean + (i + 1.0) * SLICE)));
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 uv = p / uSize;
  vec2 c = p - uSize * 0.5, q = c;
  float r = length(c), cover = 1.0, shade = 1.0, bare = 0.0, blue = 0.0, cut = 0.0, mouth = 0.0, gone = 0.0, dim = 1.0;
  if (uWell.x > 0.0) {
    float d = 2.0 * RIM * sin(max(SHUT - uWell.y, 0.002) * 0.5);
    mouth = max(sqrt(RIM * RIM - 0.14645 * d * d) - 0.92388 * d, 35.0 * uWell.w);
    gone = smoothstep(RIM - 4.0, RIM - 0.8, mouth);
  }
  if (uWell.x > 0.0 && r < RIM) {
    float left = max(SHUT - uWell.y, 0.002), stud = 34.0 * (1.0 - 0.45 * uWell.w);
    vec3 b = blade(c, left);
    if (r < stud) {
      // The bronze goes down first, and the dark closes over it.
      q = c * 34.0 / stud;
      shade = (1.0 - uWell.w) * (1.0 - uWell.w);
      cover = 1.0 - smoothstep(0.75, 1.0, uWell.w);
    } else {
      vec2 pin = RIM * way(FIRST + b.x * SLICE), o = c - pin;
      float s = sin(uWell.y), k = cos(uWell.y);
      q = (pin + vec2(o.x * k - o.y * s, o.x * s + o.y * k)) / (1.0 - 0.014 * uWell.x);
      // What lay under its neighbour was never painted nor worn.
      vec3 was = blade(q, SHUT);
      bare = max(step(0.5, abs(mod(was.x - b.x + 4.0, 8.0) - 4.0)), step(length(q), 36.0));
      cover = smoothstep(-0.8, 0.8, min(b.y, r - 35.0)) * (1.0 - gone);
      // Each lies over the one before it: a pale cut edge, the lamp along it, and
      // the shadow of the next. The light from below finds the gaps first.
      float open = 1.0 - smoothstep(mouth - 2.0, mouth + 22.0, r), turned = uWell.y / SHUT;
      cut = uWell.x * (1.0 - smoothstep(2.6, 4.2, b.y)) * mix(0.45, 1.0, open);
      shade = (1.0 - uWell.x * (0.66 * exp(-b.z / 9.0) + 0.26 * exp(-b.z / 46.0))) * mix(1.0, 0.16 + 0.84 * smoothstep(-6.0, 56.0, RIM - r), uWell.x);
      shade *= 1.0 + uWell.x * (0.8 * exp(-(b.y - 10.0) * (b.y - 10.0) / 90.0) - 0.16);
      blue = mix(0.30 + 1.2 * (1.0 - turned), 1.0, open) * (1.3 * exp(-b.y / 3.0) + 0.55 * open * exp(-b.y / 26.0)) + 1.2 * (1.0 - turned) * exp(-(RIM - r) / 2.6);
    }
  } else {
    // Seen from above, the light licks the inner lip of the brass and little else.
    float out_ = max(r - RIM, 0.0);
    // It is the edge of a hole or, while there is leather against it, of the dark.
    float edge = smoothstep(0.0, 1.8, out_);
    cover = mix(1.0, edge, gone);
    dim = 1.0 - uWell.x * (1.0 - gone) * (1.0 - edge);
    blue = 1.5 * exp(-out_ / 7.0) + 0.42 * exp(-out_ / 40.0) + 0.05 / (1.0 + r * r / 5.0e5);
  }
  vec2 e = c - uRise.xy;
  blue *= 1.7 / (1.0 + dot(e, e) / 9.0e4);
  vec3 a = toLinear(texture(tAlbedo, q / uSize + 0.5).rgb);
  vec3 l1 = texture(tL1, uv).rgb; l1 *= l1;
  vec3 l2 = texture(tL2, uv).rgb; l2 *= l2;
  // Every mode has its own leather and its own cloth. Both are told from the
  // gold, the brass and the wood around them by their hue; grain, stains and
  // seams stay.
  float gold = a.g / max(a.r, 1e-4), green = (a.g - a.r) / max(a.g, 1e-4), far = abs(c.y);
  float hide = (1.0 - smoothstep(0.16, 0.42, gold)) * (1.0 - smoothstep(396.0, 404.0, r));
  float felt = smoothstep(0.05, 0.35, green) * step(430.0, far) * step(far, 890.0);
  a = mix(a, uHide * (a.r / 0.078), hide);
  a = mix(a, uFelt * (a.g / 0.0262), felt);
  if (bare > 0.0) a = uHide * (0.62 + 0.5 * vnoise(q * 0.11) * vnoise(q * 0.47 + 7.0));
  a = mix(a, vec3(0.115, 0.070, 0.040), cut);
  // The bake has the lamp at rest: rescale by where it hangs right now.
  float swing = clamp(cone(c - uSwing) / cone(c), 0.25, 2.2);
  vec3 light = uLamp * l1.r * swing + uFill * l1.g + uMuzzle * l1.b
             + uCan1 * l2.r + uCan2 * l2.g + uRed * l2.b;
  vec2 s = p - uSpot.xy;
  light += uSpotColor * uSpot.w / (1.0 + dot(s, s) / (uSpot.z * uSpot.z));
  float side = smoothstep(-0.25, 0.25, c.y / uSize.y);
  light *= 1.0 - mix(uDark.x, uDark.y, side);
  vec3 x = a * light * shade;
  // Blue light on brass would come out green: what shines back is its own colour.
  if (uWell.z > 0.0) x += (mix(a, vec3(dot(a, vec3(0.4, 0.5, 0.1))), 0.8 - 0.8 * uGold) * uWell.z * blue * 3.0 + beam(c, mouth, uRise.xy, uRise.w) * uRise.z) * mix(COLD, GOLD, uGold);
  fragColor = vec4(develop(x) * dim * cover, cover);
}
