class_name CeuDinamico
extends WorldEnvironment
## Céu, sol, lua e névoa dirigidos pelo `RelogioMundo`.
##
## Substitui o ambiente estático: a mesma cena serve manhã, tarde e noite,
## e o save recupera o horário exato.

## Paleta por fase: [topo do céu, horizonte, chão do céu, cor do sol,
## energia do sol, energia do ambiente, cor da névoa].
const PALETA := {
	"madrugada": [Color("0b1226"), Color("1d2742"), Color("0a0f18"),
		Color("6f86c9"), 0.16, 0.10, Color("1b2440")],
	"amanhecer": [Color("2c4c86"), Color("f0a86a"), Color("3a3428"),
		Color("ffc78a"), 0.85, 0.30, Color("c79a78")],
	"dia": [Color("3f74b8"), Color("bcd2e0"), Color("50553f"),
		Color("fff2d8"), 1.15, 0.42, Color("c9d4d8")],
	"entardecer": [Color("2b3f78"), Color("e87a44"), Color("40311f"),
		Color("ff9d5c"), 0.70, 0.26, Color("b57a56")],
	"noite": [Color("070c1c"), Color("15203a"), Color("070a10"),
		Color("7d95d6"), 0.14, 0.09, Color("141d33")],
}

## Ordem cronológica usada para interpolar entre duas fases vizinhas.
const ORDEM := [
	["madrugada", 0.0], ["amanhecer", 5.0], ["dia", 8.5],
	["entardecer", 17.5], ["noite", 20.5], ["madrugada", 24.0],
]

var sol: DirectionalLight3D
var lua: DirectionalLight3D
var tipo := "vila"

var _sky_material: ProceduralSkyMaterial

func _init(tipo_area: String = "vila") -> void:
	tipo = tipo_area

func _ready() -> void:
	var cfg := Environment.new()
	cfg.background_mode = Environment.BG_SKY
	cfg.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	cfg.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# A praça saía branca estourada: filmic sem controle de exposição some com
	# o desenho das superfícies claras.
	cfg.tonemap_exposure = 0.82
	cfg.tonemap_white = 6.0
	cfg.fog_enabled = true
	cfg.fog_sky_affect = 0.28
	cfg.fog_aerial_perspective = 0.25
	cfg.ssao_enabled = false
	cfg.adjustment_enabled = true
	cfg.adjustment_saturation = 1.12
	cfg.adjustment_contrast = 1.06
	_sky_material = ProceduralSkyMaterial.new()
	_sky_material.sun_angle_max = 6.0
	_sky_material.sun_curve = 0.18
	var ceu := Sky.new()
	ceu.sky_material = _sky_material
	cfg.sky = ceu
	environment = cfg

	sol = DirectionalLight3D.new()
	sol.name = "Sol"
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 110.0
	# Correção da faixa escura que aparecia nas paredes das casas.
	# Acne de sombra aparecia em estrela sob o Dragão Ancião (6,4 m):
	# `tests/provas/inimigos/vharkul_parado.png`. Bias maior + split blend.
	sol.shadow_bias = 0.09
	sol.shadow_normal_bias = 2.6
	sol.directional_shadow_blend_splits = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sol.light_angular_distance = 1.2
	add_child(sol)

	lua = DirectionalLight3D.new()
	lua.name = "Lua"
	lua.shadow_enabled = false
	lua.light_color = Color("9fb4e8")
	lua.light_energy = 0.0
	# Sem isso o céu desenha um disco PRETO onde a lua está quando a energia é
	# zero — a mancha escura vista em `tests/provas/eixo_camera_em_Z_positivo.png`.
	lua.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(lua)

	RelogioMundo.hora_mudou.connect(_aplicar)
	_aplicar(RelogioMundo.hora)

func _aplicar(hora: float) -> void:
	var p := _paleta_interpolada(hora)
	_sky_material.sky_top_color = p[0]
	_sky_material.sky_horizon_color = p[1]
	_sky_material.ground_bottom_color = p[2]
	_sky_material.ground_horizon_color = p[1].darkened(0.45)

	var elev := RelogioMundo.elevacao_sol()
	sol.rotation_degrees = Vector3(-maxf(elev, -12.0), RelogioMundo.azimute_sol(), 0.0)
	sol.light_color = p[3]
	sol.light_energy = p[4]
	sol.shadow_enabled = p[4] > 0.25
	lua.rotation_degrees = Vector3(-maxf(-elev, 8.0), RelogioMundo.azimute_sol() + 180.0, 0.0)
	lua.light_energy = 0.30 * (1.0 - RelogioMundo.fator_luz())

	var amb: float = p[5]
	var nevoa: Color = p[6]
	if tipo == "floresta":
		amb *= 0.82
		nevoa = nevoa.lerp(Color("5c7a6a"), 0.45)
	environment.ambient_light_energy = amb
	environment.fog_light_color = nevoa
	environment.fog_light_energy = lerpf(0.10, 0.5, RelogioMundo.fator_luz())
	environment.fog_density = (0.0034 if tipo == "floresta" else 0.0011) \
		* lerpf(2.1, 1.0, RelogioMundo.fator_luz())

func _paleta_interpolada(hora: float) -> Array:
	var anterior: Array = ORDEM[0]
	for i in range(1, ORDEM.size()):
		var atual: Array = ORDEM[i]
		if hora < float(atual[1]):
			var t: float = inverse_lerp(float(anterior[1]), float(atual[1]), hora)
			return _misturar(PALETA[anterior[0]], PALETA[atual[0]], smoothstep(0.0, 1.0, t))
		anterior = atual
	return PALETA["noite"]

func _misturar(a: Array, b: Array, t: float) -> Array:
	return [
		(a[0] as Color).lerp(b[0], t),
		(a[1] as Color).lerp(b[1], t),
		(a[2] as Color).lerp(b[2], t),
		(a[3] as Color).lerp(b[3], t),
		lerpf(a[4], b[4], t),
		lerpf(a[5], b[5], t),
		(a[6] as Color).lerp(b[6], t),
	]
