-- Sorgenti GLSL (linguaggio shader di LÖVE).
local S = {}

-- Sfondo a vortice, disegnato dentro il canvas 480x270 (quindi già pixelato).
S.SWIRL = [[
extern float time;
extern vec3 colA;
extern vec3 colB;
extern vec3 colC;

float bayer2(vec2 a) {
  a = floor(a);
  return fract(a.x / 2.0 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
  return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
  vec2 p = (uv - 0.5) * vec2(480.0 / 270.0, 1.0) * 2.0;
  float r = length(p);
  float a = atan(p.y, p.x);
  float sw = a + r * 2.4 - time * 0.22;
  float v = sin(sw * 3.0 + sin(r * 3.5 - time * 0.55) * 1.6);
  float w = sin(p.x * 2.3 + time * 0.31) * cos(p.y * 3.1 - time * 0.23);
  float t = 0.5 + 0.5 * v;
  vec3 col = mix(colA, colB, smoothstep(0.15, 0.85, t));
  col = mix(col, colC, smoothstep(0.55, 1.0, 0.5 + 0.5 * w) * 0.55);
  col *= 1.0 - 0.28 * smoothstep(0.5, 1.7, r);
  // bagliore morbido al centro e grana lenta
  col += 0.035 * (1.0 - smoothstep(0.0, 1.2, r));
  float grain = fract(sin(dot(floor(sc * 0.5), vec2(12.9898, 78.233)) + floor(time * 8.0)) * 43758.5453);
  col += (grain - 0.5) * 0.012;
  // posterizzazione con dithering ordinato 4x4 (sui pixel logici)
  float d = bayer4(floor(sc * 0.5));
  col = floor(col * 22.0 + d) / 22.0;
  return vec4(col, 1.0);
}
]]

-- Filtro CRT applicato al canvas mentre viene ingrandito a schermo.
-- La curvatura usa la stessa formula di Display.barrel.
S.CRT = [[
extern float curvature;
extern float intensity;
extern float time;

vec2 barrel(vec2 uv, float k) {
  vec2 c = uv - 0.5;
  return uv + c * dot(c, c) * k * 4.0;
}

float hash(vec2 p) {
  return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
  vec2 q = barrel(uv, curvature);
  if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) {
    return vec4(0.0, 0.0, 0.0, 1.0);
  }
  vec2 px = vec2(1.0 / 480.0, 1.0 / 270.0);
  float ab = 0.6 * intensity;
  vec3 col;
  col.r = Texel(tex, q + vec2(px.x * ab, 0.0)).r;
  col.g = Texel(tex, q).g;
  col.b = Texel(tex, q - vec2(px.x * ab, 0.0)).b;

  vec3 b = Texel(tex, q + vec2(px.x * 1.5, 0.0)).rgb
         + Texel(tex, q - vec2(px.x * 1.5, 0.0)).rgb
         + Texel(tex, q + vec2(0.0, px.y * 1.5)).rgb
         + Texel(tex, q - vec2(0.0, px.y * 1.5)).rgb;
  b = max(b * 0.25 - 0.55, 0.0);
  col += b * 0.7 * intensity;

  float line = 0.5 + 0.5 * cos(q.y * 270.0 * 6.2831853);
  col *= 1.0 - intensity * 0.22 * line * line;

  vec2 c = q - 0.5;
  col *= clamp(1.0 - dot(c, c) * 1.25 * intensity, 0.0, 1.0);

  col += (hash(sc + vec2(time * 61.0, time * 37.0)) - 0.5) * 0.03 * intensity;
  col *= 1.0 - 0.012 * intensity * (0.5 + 0.5 * sin(time * 47.0));

  float edge = smoothstep(0.0, 0.004, q.x) * smoothstep(0.0, 0.004, 1.0 - q.x)
             * smoothstep(0.0, 0.006, q.y) * smoothstep(0.0, 0.006, 1.0 - q.y);
  return vec4(col * edge, 1.0) * color;
}
]]

-- Riflesso che scorre in diagonale sopra uno sprite (jolly rari, carte in evidenza).
S.SHINE = [[
extern float time;
extern float strength;

vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
  vec4 c = Texel(tex, uv) * color;
  float band = uv.x * 0.8 + uv.y * 0.6 - mod(time * 0.45, 2.6) + 0.6;
  float s = smoothstep(0.0, 0.09, band) * (1.0 - smoothstep(0.09, 0.2, band));
  float s2 = smoothstep(0.24, 0.27, band) * (1.0 - smoothstep(0.27, 0.31, band));
  vec3 tint = 0.5 + 0.5 * cos(6.2831 * (uv.y + time * 0.2) + vec3(0.0, 2.1, 4.2));
  c.rgb += (s * 0.55 + s2 * 0.3) * mix(vec3(1.0), tint, 0.45) * strength * c.a;
  return c;
}
]]

return S
