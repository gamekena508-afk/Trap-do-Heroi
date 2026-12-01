class_name WorldStyle
extends RefCounted
## Ambiente e materiais de terreno compartilhados pelos espaços abertos.

## O ambiente agora é dinâmico: sol, lua, céu e névoa saem do `RelogioMundo`.
static func ambiente(tipo: String) -> WorldEnvironment:
	return CeuDinamico.new(tipo)

static func terreno(cor_a: Color, cor_b: Color, escala: float = 0.045) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, cull_back;

uniform vec4 color_a : source_color;
uniform vec4 color_b : source_color;
uniform float frequency = 0.045;
varying vec3 world_position;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float value_noise(vec2 p) {
    vec2 cell = floor(p);
    vec2 local = fract(p);
    local = local * local * (3.0 - 2.0 * local);
    float a = hash21(cell);
    float b = hash21(cell + vec2(1.0, 0.0));
    float c = hash21(cell + vec2(0.0, 1.0));
    float d = hash21(cell + vec2(1.0, 1.0));
    return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec2 p = world_position.xz * frequency;
    float broad = value_noise(p * 1.6);
    float detail = value_noise(p * 7.0);
    float blend = clamp(broad * 0.82 + detail * 0.18, 0.0, 1.0);
    ALBEDO = mix(color_a.rgb, color_b.rgb, blend);
    ALBEDO *= 0.92 + detail * 0.04;
    ROUGHNESS = 0.94;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("color_a", cor_a)
	material.set_shader_parameter("color_b", cor_b)
	material.set_shader_parameter("frequency", escala)
	return material

## Terreno da vila: grama com variação, trilha de terra até o portão, transição
## de material na borda da praça e relevo suave só fora do miolo jogável — a
## colisão continua plana onde o jogador anda.
static func terreno_vila(raio_praca: float, raio_vila: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, cull_back;

uniform vec4 grama_escura : source_color;
uniform vec4 grama_clara : source_color;
uniform vec4 terra : source_color;
uniform vec4 lajota : source_color;
uniform float raio_praca = 8.0;
uniform float raio_vila = 26.0;
varying vec3 world_position;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float value_noise(vec2 p) {
    vec2 cell = floor(p);
    vec2 local = fract(p);
    local = local * local * (3.0 - 2.0 * local);
    float a = hash21(cell);
    float b = hash21(cell + vec2(1.0, 0.0));
    float c = hash21(cell + vec2(0.0, 1.0));
    float d = hash21(cell + vec2(1.0, 1.0));
    return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

float relevo(vec2 p) {
    // Zero dentro da vila; ondula devagar do lado de fora.
    float d = length(p);
    float fora = smoothstep(raio_vila + 4.0, raio_vila + 30.0, d);
    return (value_noise(p * 0.035) - 0.5) * 7.0 * fora;
}

void vertex() {
    vec3 v = VERTEX;
    v.y += relevo((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
    VERTEX = v;
    world_position = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
}

void fragment() {
    vec2 p = world_position.xz;
    float d = length(p);
    float ruido = value_noise(p * 0.28);
    float detalhe = value_noise(p * 1.9);

    // rua principal: da borda da praça até o portão, em +Z.
    // `p` é vec2(x, z) do mundo, então o eixo Z é `p.y`.
    float rua = (1.0 - smoothstep(2.3, 3.7 + ruido * 1.1, abs(p.x)))
              * smoothstep(raio_praca - 1.0, raio_praca + 1.0, p.y);

    // anel de terra batida em volta da praça
    float anel = smoothstep(raio_praca - 1.2, raio_praca + 0.2, d)
               * (1.0 - smoothstep(raio_praca + 1.4, raio_praca + 3.2 + ruido * 1.4, d));

    float grama_mix = clamp(ruido * 0.75 + detalhe * 0.25, 0.0, 1.0);
    vec3 cor = mix(grama_escura.rgb, grama_clara.rgb, grama_mix);
    float mascara_terra = clamp(anel + rua, 0.0, 1.0);
    cor = mix(cor, terra.rgb, mascara_terra * 0.9);
    float pedra = 1.0 - smoothstep(raio_praca - 0.6, raio_praca + 0.1, d);
    cor = mix(cor, lajota.rgb, pedra);
    cor *= 0.9 + detalhe * 0.14;

    ALBEDO = cor;
    ROUGHNESS = mix(0.98, 0.86, mascara_terra + pedra);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("grama_escura", Color("2f5233"))
	material.set_shader_parameter("grama_clara", Color("57794a"))
	material.set_shader_parameter("terra", Color("7a6a52"))
	material.set_shader_parameter("lajota", Color("8b8478"))
	material.set_shader_parameter("raio_praca", raio_praca)
	material.set_shader_parameter("raio_vila", raio_vila)
	return material
