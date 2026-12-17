-- Sorgenti GLSL (linguaggio shader di LÖVE).
local S = {}

-- Sui telefoni LÖVE fa girare gli shader a mezza precisione (mediump): spesso
-- 16 bit, e oltre 65504 un numero diventa infinito e il pixel nero. Dove il
-- telefono la ha, si chiede la precisione piena.
local HIGHP = [[
#ifdef GL_ES
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#endif
#endif
]]

-- Sfondo: carta marmorizzata che scorre lenta, come i fogli dei rilegatori.
-- Si disegna in un canvas 960x540 ingrandito a pixel netti. Ogni tema ha
-- quattro colori (fondo, campo, vena, filo) e quattro numeri di forma:
--   shape = (scala, turbolenza, pettine, velocità)
-- "pettine" piega le vene ad archi ripetuti, come fa il pettine nella vasca.
S.SWIRL = HIGHP .. [[
extern float time;
extern vec3 colA;
extern vec3 colB;
extern vec3 colC;
extern vec3 colD;
extern vec4 shape;

float hash(vec2 p) {
  p = fract(p * vec2(0.1031, 0.1030));
  p += dot(p, p.yx + 33.33);
  return fract((p.x + p.y) * p.x * 43.17);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float bayer2(vec2 a) {
  a = mod(floor(a), 2.0);   // stessi toni: conta solo pari o dispari, e i conti restano piccoli
  return fract(a.x / 2.0 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
  return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
  vec2 p = (uv - 0.5) * vec2(16.0 / 9.0, 1.0) * 2.0;
  float t = time * shape.w;
  vec2 q = p * shape.x;
  // due pieghe successive: le vene si arrotolano senza ripetersi
  vec2 w1 = vec2(noise(q + vec2(t, 1.7)), noise(q + vec2(8.3, -t))) - 0.5;
  vec2 w2 = vec2(noise(q * 1.7 + w1 * 3.0 + vec2(-t * 0.7, 4.1)), noise(q * 1.7 + w1 * 3.0 + vec2(2.9, t * 0.6))) - 0.5;
  q += (w1 * 1.6 + w2 * 0.9) * shape.y;
  // il pettine: archi affiancati, sfalsati riga per riga
  float lane = q.x * 1.15;
  float arc = abs(fract(lane) - 0.5) * 2.0;
  q.y += shape.z * (arc * arc * 0.75 - 0.25);
  float h = q.y * 1.35 + w2.x * 1.2 + 0.25 * sin(q.x * 1.3 + t);
  float band = fract(h);
  float id = floor(h);
  float tone = 0.5 + 0.5 * sin(h * 6.2831853);
  vec3 col = mix(colA, colB, 0.22 + 0.78 * smoothstep(0.05, 0.80, tone));
  // una vena ogni tanto è più chiara, con larghezza irregolare
  float pick = hash(vec2(id, 7.0));
  float vein = smoothstep(0.30, 0.46, band) * (1.0 - smoothstep(0.54, 0.74, band));
  col = mix(col, colC, vein * (0.25 + 0.65 * step(0.45, pick)));
  // filo sottile lungo il bordo della vena
  float wd = 0.020 + 0.022 * noise(q * 3.0);
  float thread = 1.0 - smoothstep(wd * 0.6, wd, abs(band - 0.27));
  col = mix(col, colD, thread * 0.40 * step(0.30, pick));
  float dark = 1.0 - smoothstep(0.0, 0.05, abs(band - 0.80));
  col *= 1.0 - 0.14 * dark;
  // fibra della carta, centro un poco più scuro per leggere le carte
  float fib = noise(vec2(p.x * 9.0, p.y * 150.0)) * 0.5 + noise(vec2(p.x * 150.0, p.y * 9.0)) * 0.5;
  col *= 0.93 + 0.12 * fib;
  float r = length(p * vec2(0.62, 1.0));
  col *= 0.80 + 0.26 * smoothstep(0.15, 1.0, r) - 0.36 * smoothstep(0.95, 1.75, r);
  // pochi toni, con retino ordinato
  float d = bayer4(floor(sc));
  col = floor(col * 26.0 + d) / 26.0;
  return vec4(col, 1.0);
}
]]

-- Filtro CRT leggero, applicato mentre il canvas arriva a schermo. Lo schermo
-- resta piatto: niente curvatura, gli angoli sono dritti.
--   line = altezza in pixel dello schermo di una riga (sempre intera)
--   grain, flicker = grana e sfarfallio di questo fotogramma, già piccoli
--   (Display.crtNoise): il tempo non entra, a mezza precisione crescerebbe troppo
S.CRT = HIGHP .. [[
extern float intensity;
extern vec2 grain;
extern float flicker;
extern float line;

float hash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
  vec2 px = vec2(1.0 / 480.0, 1.0 / 270.0);
  vec2 c = uv - 0.5;
  // i tre colori si separano appena, e solo verso i bordi
  float ab = 0.45 * intensity * dot(c, c);
  vec3 col;
  col.r = Texel(tex, uv + vec2(px.x * ab, 0.0)).r;
  col.g = Texel(tex, uv).g;
  col.b = Texel(tex, uv - vec2(px.x * ab, 0.0)).b;

  // alone delle zone molto chiare
  vec3 b = Texel(tex, uv + px * vec2(1.6, 0.0)).rgb + Texel(tex, uv - px * vec2(1.6, 0.0)).rgb
         + Texel(tex, uv + px * vec2(0.0, 1.6)).rgb + Texel(tex, uv - px * vec2(0.0, 1.6)).rgb
         + Texel(tex, uv + px * vec2(1.2, 1.2)).rgb + Texel(tex, uv - px * vec2(1.2, 1.2)).rgb
         + Texel(tex, uv + px * vec2(1.2, -1.2)).rgb + Texel(tex, uv - px * vec2(1.2, -1.2)).rgb;
  b = max(b * 0.125 - 0.50, 0.0);
  col += b * 0.38 * intensity;

  // righe dello schermo: l'ultima parte di ogni riga è un poco più scura
  float f = fract(floor(sc.y) / line);
  float dark = smoothstep(0.45, 1.0, f + 0.5 / line);
  col *= 1.0 + intensity * (0.035 - 0.15 * dark);

  col *= 1.0 - dot(c, c) * 0.42 * intensity;
  col += (hash(floor(sc * 0.5) + grain) - 0.5) * 0.018 * intensity;
  col *= 1.0 - 0.010 * intensity * flicker;
  return vec4(col, 1.0) * color;
}
]]

-- Riflesso che scorre in diagonale sopra uno sprite (jolly rari, carte in evidenza).
S.SHINE = HIGHP .. [[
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
