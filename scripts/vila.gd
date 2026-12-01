class_name Vila
extends Node3D
## Vila Carvalho: praça com fonte, ruas, casas autorais por função, anel de
## cristais protetores, portão para a floresta e NPCs com rotina.

var modo_menu := false
var heroi: Heroi
var cristais: Array[Node3D] = []

const RAIO := 26.0
const RAIO_PRACA := 8.0
const RAIO_CASAS := 15.5
const RAIO_CRISTAIS := 22.0
const ANGULO_PORTAO := 0.0

## Cada lote: [função, ângulo em voltas, largura, profundidade].
const LOTES := [
	["pousada", 0.12, 6.0, 5.2],
	["loja", 0.27, 5.0, 4.4],
	["ferreiro", 0.42, 5.2, 4.6],
	["casa", 0.57, 4.4, 4.0],
	["guarda", 0.72, 4.8, 4.2],
	["casa", 0.87, 4.6, 4.2],
]

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	Aquecimento.preparar_em_fila(self, "vila", 1)
	_rng.seed = 20260826
	Exploracao.definir_regiao("vila")
	_ambiente()
	_chao()
	_praca()
	_casas()
	_cercas()
	_cristais()
	_vegetacao()
	_adereços()
	if not modo_menu:
		_npcs()
		_vacas()
		_portais()
		_zona_segura()
		_spawn_heroi()
		var posto := Node3D.new()
		posto.set_script(preload("res://scripts/posto_equipe.gd"))
		posto.position = Vector3(3.0, 0.1, 7.0)
		add_child(posto)
		UIManager.garantir_hud()
		UIManager.hud_visivel(true)
	else:
		UIManager.hud_visivel(false)

func _ambiente() -> void:
	add_child(WorldStyle.ambiente("vila"))
	AudioManager.definir_contexto("vila", true)
	AudioManager.definir_contexto("floresta", false)
	AudioManager.definir_contexto("noite", RelogioMundo.e_noite())
	AudioManager.tocar_musica(true)

# -------------------------------------------------------------------- chão

func _chao() -> void:
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(420, 420)
	# 160x160 num plano de 420 m custa 51 mil vértices para um relevo que só
	# aparece fora da vila; 80x80 mantém a ondulação e corta o custo em 4.
	plano.subdivide_width = 80
	plano.subdivide_depth = 80
	mi.mesh = plano
	mi.material_override = WorldStyle.terreno_vila(RAIO_PRACA, RAIO)
	mi.name = "Terreno"
	add_child(mi)
	_colisao_chao()

func _colisao_chao() -> void:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	var col := CollisionShape3D.new()
	var shape := WorldBoundaryShape3D.new()
	shape.plane = Plane(Vector3.UP, 0.0)
	col.shape = shape
	corpo.add_child(col)
	add_child(corpo)

func _praca() -> void:
	# MEDIDO em 2026-08-28: a comparação com a build anterior deu **0,2 % de
	# pixels diferentes** na praça — ou seja, ela não mudou nada em dias de
	# trabalho. O disco de três anéis lisos é a maior superfície do quadro e
	# estava vazia: sem textura, sem desgaste, sem junta.
	#
	# O calçamento agora é pedra de verdade, em MultiMesh: anéis concêntricos de
	# lajotas com variação de cor, giro e altura. Determinístico por semente
	# fixa, senão duas capturas do mesmo lugar não podem ser comparadas.
	_calcamento()
	add_child(VilaArte.fonte(Vector3.ZERO))
	if OS.get_environment("SEM_COLINAS") != "1":
		_colinas_do_horizonte()
	for i in 4:
		var a := TAU * i / 4.0 + 0.78
		var p := Vector3(sin(a) * (RAIO_PRACA - 0.9), 0, cos(a) * (RAIO_PRACA - 0.9))
		add_child(VilaArte.lanterna(p))
	for i in 3:
		var a := TAU * i / 3.0 + 0.9
		add_child(VilaArte.banco(
			Vector3(sin(a) * (RAIO_PRACA - 2.8), 0, cos(a) * (RAIO_PRACA - 2.8)),
			a + PI))
	# lanternas ao longo da rua principal
	for i in 3:
		var z := RAIO_PRACA + 4.0 + i * 5.6
		for sx in [-1.0, 1.0]:
			add_child(VilaArte.lanterna(Vector3(sx * 3.6, 0, z)))

# ------------------------------------------------------------------- casas

func _casas() -> void:
	for lote in LOTES:
		var funcao: String = lote[0]
		var a: float = float(lote[1]) * TAU
		var p := Vector3(sin(a) * RAIO_CASAS, 0, cos(a) * RAIO_CASAS)
		var casa := VilaArte.casa(funcao, float(lote[2]), float(lote[3]), _rng)
		casa.position = p
		# A porta fica no +Z local: girar a fachada para a praça.
		casa.rotation.y = atan2(-p.x, -p.z)
		add_child(casa)
		# caminho de terra ligando a porta à praça
		_trilha(p * (RAIO_PRACA / RAIO_CASAS), p * 0.86)

## Estrada de terra batida do portão até a praça, e um trecho para fora.
##
## Feita em lajotas irregulares como o calçamento, mas em terra: assim a
## transição pedra -> terra -> campo tem etapa, em vez de um corte seco.
func _estrada_do_portao() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260830
	var pedras := []
	var z := RAIO_PRACA - 0.4
	while z <= RAIO + 16.0:
		# A estrada afina ao sair da vila: perto da praça é larga, no campo vira
		# trilha. Largura constante lê como pista de aeroporto.
		var meia: float = lerpf(3.1, 1.7, clampf((z - RAIO_PRACA) / (RAIO + 10.0), 0.0, 1.0))
		var quantas := maxi(int(meia * 2.0 / 0.62), 3)
		for i in quantas:
			var x: float = -meia + (float(i) + 0.5) * (meia * 2.0 / float(quantas))
			pedras.append([Vector3(x + rng.randf_range(-0.07, 0.07), 0.0,
				z + rng.randf_range(-0.07, 0.07)),
				rng.randf_range(-0.25, 0.25), rng.randf_range(0.84, 1.14), rng.randf()])
		z += 0.58
	if pedras.is_empty():
		return
	var lajota := BoxMesh.new()
	lajota.size = Vector3(0.52, 0.07, 0.44)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8a7355")
	mat.roughness = 0.98
	mat.vertex_color_use_as_albedo = true
	lajota.surface_set_material(0, mat)
	var mm := MultiMeshInstance3D.new()
	mm.name = "EstradaPortao"
	mm.multimesh = MultiMesh.new()
	mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mm.multimesh.use_colors = true
	mm.multimesh.mesh = lajota
	mm.multimesh.instance_count = pedras.size()
	var clara := Color("b09madeira")
	clara = Color("b09a78")
	var escura := Color("6d5c46")
	for i in pedras.size():
		var d: Array = pedras[i]
		var base := Basis(Vector3.UP, float(d[1])).scaled(
			Vector3(float(d[2]), 1.0, float(d[2])))
		mm.multimesh.set_instance_transform(i, Transform3D(base,
			(d[0] as Vector3) + Vector3(0, 0.04, 0)))
		mm.multimesh.set_instance_color(i, clara.lerp(escura, float(d[3]) * 0.9))
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mm)

func _trilha(de: Vector3, ate: Vector3) -> void:
	var meio := (de + ate) * 0.5
	var comprimento := de.distance_to(ate)
	var faixa := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(2.4, 0.05, comprimento)
	faixa.mesh = b
	faixa.material_override = VilaArte.mat(Color("7a6a52"), 0.98)
	faixa.position = meio + Vector3(0, 0.04, 0)
	faixa.rotation.y = atan2(ate.x - de.x, ate.z - de.z)
	add_child(faixa)

# ------------------------------------------------------- cerca e cristais

func _cercas() -> void:
	var n := 16
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		# vão do portão em +Z
		if a0 < 0.30 or a0 > TAU - 0.30:
			continue
		add_child(VilaArte.cerca(
			Vector3(sin(a0) * RAIO, 0, cos(a0) * RAIO),
			Vector3(sin(a1) * RAIO, 0, cos(a1) * RAIO)))

## Anel de cristais: fonte da área segura. Cada um pode ser danificado.
func _cristais() -> void:
	for i in 5:
		var a := TAU * i / 5.0 + 0.63
		var p := Vector3(sin(a) * RAIO_CRISTAIS, 0, cos(a) * RAIO_CRISTAIS)
		var pedestal := VilaArte.caixa(Vector3(1.6, 0.7, 1.6), p + Vector3(0, 0.35, 0),
			VilaArte.COR_PEDRA)
		add_child(pedestal)
		var c := VilaArte.cristal(p + Vector3(0, 0.7, 0), 1.0, Color("7fd8e8"))
		c.set_meta("indice", i)
		add_child(c)
		cristais.append(c)
	CristaisManager.registrar(cristais)

## Lajota em MultiMesh. Uma malha, uma chamada de desenho, ~1 100 pedras.
func _calcamento() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260828   ## fixa: captura tem de ser comparável com a anterior
	var pedras := []
	var anel := 0.55
	var r := 0.9
	while r <= RAIO_PRACA:
		var passo: float = 0.62
		var quantos := maxi(int(TAU * r / passo), 8)
		for i in quantos:
			var a := TAU * float(i) / float(quantos) + rng.randf_range(-0.03, 0.03)
			var rr: float = r + rng.randf_range(-0.06, 0.06)
			pedras.append([Vector3(sin(a) * rr, 0.0, cos(a) * rr), a,
				rng.randf_range(0.86, 1.12), rng.randf()])
		r += anel
	var lajota := BoxMesh.new()
	lajota.size = Vector3(0.5, 0.09, 0.42)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("9a9184")
	mat.roughness = 0.96
	mat.vertex_color_use_as_albedo = true
	lajota.surface_set_material(0, mat)
	var mm := MultiMeshInstance3D.new()
	mm.name = "Calcamento"
	mm.multimesh = MultiMesh.new()
	mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mm.multimesh.use_colors = true
	mm.multimesh.mesh = lajota
	mm.multimesh.instance_count = pedras.size()
	var clara := Color("b0a795")
	var escura := Color("6f6a60")
	for i in pedras.size():
		var d: Array = pedras[i]
		var base := Basis(Vector3.UP, float(d[1])).scaled(
			Vector3(float(d[2]), 1.0, float(d[2])))
		mm.multimesh.set_instance_transform(i, Transform3D(base,
			(d[0] as Vector3) + Vector3(0, 0.045, 0)))
		# A junta some se todas as pedras forem iguais; a variação é o desenho.
		mm.multimesh.set_instance_color(i, clara.lerp(escura, float(d[3]) * 0.85))
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mm)
	# Base sob as pedras, para não aparecer o terreno entre as juntas.
	var leito := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = RAIO_PRACA + 0.3
	disco.bottom_radius = RAIO_PRACA + 0.3
	disco.height = 0.05
	disco.radial_segments = 48
	leito.mesh = disco
	leito.material_override = VilaArte.mat(Color("6b6660"), 0.98)
	leito.position.y = 0.02
	add_child(leito)

## Colinas no horizonte.
##
## O terreno da vila termina numa linha reta contra o céu, e é isso que faz o
## mundo parecer um tabuleiro. As colinas ficam FORA da cerca, sem colisão, só
## para dar profundidade — e escurecidas em direção à cor do céu para não
## puxarem a atenção.
func _colinas_do_horizonte() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260829
	var raiz := Node3D.new()
	raiz.name = "Colinas"
	add_child(raiz)
	# ⚠️ MEDIDO e corrigido em 2026-08-28: a primeira versão punha 22 esferas de
	# até 52 m de largura a 74 m de distância. O quadro do HUD virou **só verde**
	# — brilho médio caiu de 132,5 para 86,4, e com as colinas desligadas voltou
	# a 118. Elas engoliam a vila inteira.
	#
	# Colina de horizonte é silhueta ao longe, não parede: baixa, larga e longe.
	for i in 22:
		var a := TAU * float(i) / 22.0 + rng.randf_range(-0.08, 0.08)
		var dist: float = rng.randf_range(150.0, 210.0)
		var largura: float = rng.randf_range(34.0, 62.0)
		var alt: float = rng.randf_range(2.6, 6.4)
		var mi := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = largura * 0.5
		m.height = alt * 2.0
		m.radial_segments = 12
		m.rings = 5
		mi.mesh = m
		# Quanto mais longe, mais perto da cor do céu: profundidade por
		# atenuação, que é o que o olho lê como distância.
		var t: float = clampf((dist - 74.0) / 34.0, 0.0, 1.0)
		mi.material_override = VilaArte.mat(
			Color("4a6b40").lerp(Color("8fa4b8"), 0.25 + t * 0.35), 0.99)
		mi.position = Vector3(sin(a) * dist, -alt * 0.72, cos(a) * dist)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mi)

# -------------------------------------------------------------- vegetação

func _vegetacao() -> void:
	# bosques em grupo, do lado de fora dos lotes
	for i in 14:
		var a := _rng.randf() * TAU
		if absf(wrapf(a, -PI, PI)) < 0.35:
			continue  # não fecha a saída do portão
		var r := _rng.randf_range(RAIO + 2.5, RAIO + 16.0)
		var centro := Vector3(sin(a) * r, 0, cos(a) * r)
		for j in _rng.randi_range(2, 4):
			var arv := VilaArte.arvore(_rng, _rng.randf_range(0.85, 1.25))
			arv.position = centro + Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-3, 3))
			arv.rotation.y = _rng.randf() * TAU
			add_child(arv)
	# árvores marcantes dentro da vila
	for p in [Vector3(-11, 0, 9), Vector3(12, 0, 7), Vector3(-12, 0, -8)]:
		var arv := VilaArte.arvore(_rng, 1.35)
		arv.position = p
		add_child(arv)
	for i in 26:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(RAIO_PRACA + 1.5, RAIO - 1.0)
		add_child(VilaArte.arbusto(Vector3(sin(a) * r, 0, cos(a) * r), _rng))
	for i in 60:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(RAIO_PRACA + 0.5, RAIO + 12.0)
		add_child(VilaArte.flor(Vector3(sin(a) * r, 0, cos(a) * r), _rng))
	for i in 22:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(RAIO_PRACA + 2.0, RAIO + 14.0)
		add_child(VilaArte.pedra_no(Vector3(sin(a) * r, 0, cos(a) * r),
			_rng.randf_range(0.5, 1.4), _rng))

func _adereços() -> void:
	add_child(VilaArte.carroca(Vector3(-8.5, 0, 3.5), 0.7))
	add_child(VilaArte.carroca(Vector3(9.5, 0, -4.0), -1.9))
	add_child(VilaArte.varal(Vector3(-13.5, 0, 2.0), Vector3(-13.5, 0, 6.0), _rng))
	add_child(VilaArte.placa("Praça do\nCarvalho", Vector3(3.0, 1.4, 9.4)))
	add_child(VilaArte.placa("Floresta ->", Vector3(-3.2, 1.4, 18.0)))
	for i in 6:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(RAIO_PRACA + 1.5, RAIO_CASAS - 2.0)
		add_child(VilaArte.barril(Vector3(sin(a) * r, 0, cos(a) * r)))
	for i in 5:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(RAIO_PRACA + 1.5, RAIO_CASAS - 2.0)
		add_child(VilaArte.caixote(Vector3(sin(a) * r, 0, cos(a) * r), _rng))

# --------------------------------------------------------------------- npcs

func _npcs() -> void:
	_npc("guarda", 4, "res://assets/modelos/aldeao/aldeao_rigged_anime.glb", Color("8a8f98"))
	_npc("mercador", 1, "res://assets/modelos/aldeao/aldeao_rigged_anime.glb", Color("3e6ea8"))
	_npc("ferreiro", 2, "res://assets/modelos/anao/anao_rigged_anime.glb", Color("6e3a1e"))
	_npc("aldeao", 3, "res://assets/modelos/aldeao/aldeao_rigged_anime.glb", Color("7a9e3e"))

## [lote] é o índice em LOTES: define a casa que o NPC chama de sua.
func _npc(tipo: String, lote: int, glb: String, cor: Color) -> void:
	var a: float = float(LOTES[lote][1]) * TAU
	var casa := Vector3(sin(a) * RAIO_CASAS, 0, cos(a) * RAIO_CASAS)
	var porta := casa * ((RAIO_CASAS - float(LOTES[lote][3]) * 0.5 - 1.4) / RAIO_CASAS)
	# O posto de trabalho fica na frente da própria casa: NPC parado ali lê
	# como "cuidando do que é dele", não como alguém encenando no calçamento.
	var trabalho := casa * ((RAIO_CASAS - float(LOTES[lote][3]) * 0.5 - 3.0) / RAIO_CASAS)
	var n := Npc.new()
	n.tipo = tipo
	n.position = trabalho
	add_child(n)
	n.chamar_modelo(glb, cor)
	n.definir_rotina(porta, trabalho, Vector3(0, 0, 0))

func _vacas() -> void:
	for i in 2:
		var v := Npc.new()
		v.tipo = "vaca"
		v.position = Vector3(-10 + i * 4, 0, -12)
		add_child(v)
		# Vaca rigada com o template Horse do Mesh2Motion (Idle, Walk, Trot, Run).
		# O GLB estático continua no disco como rede de segurança.
		var glb_vaca := "res://assets/modelos/vaca/vaca_rigged.glb"
		if not ResourceLoader.exists(glb_vaca):
			glb_vaca = "res://assets/modelos/vaca/vaca.glb"
		v.chamar_modelo(glb_vaca, Color("f0ede6"))

# ------------------------------------------------------------------ portais

func _portais() -> void:
	add_child(VilaArte.portao(Vector3(0, 0, RAIO), 5.2))
	# MEDIDO: a vista do portão saiu com **0,3 % de pixels diferentes** contra a
	# build anterior — ou seja, não mudou nada. O que falta ali é o óbvio: a
	# estrada que sai da vila. Um portão sem estrada é uma porta no meio do
	# mato.
	_estrada_do_portao()
	var portal := Area3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4, 3, 2)
	col.shape = shape
	portal.add_child(col)
	portal.position = Vector3(0, 1.5, RAIO + 1.5)
	portal.collision_mask = 2  # herói está na layer 2
	portal.body_entered.connect(_sair_vila)
	add_child(portal)

## Área segura: enquanto houver cristal aceso, o interior é protegido.
func _zona_segura() -> void:
	var area := Area3D.new()
	area.name = "ZonaSegura"
	area.collision_layer = 0
	area.collision_mask = 2
	var col := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = RAIO
	forma.height = 20.0
	col.shape = forma
	col.position = Vector3(0, 8.0, 0)
	area.add_child(col)
	area.body_entered.connect(func(b): if b is Heroi: CristaisManager.definir_abrigado(true))
	area.body_exited.connect(func(b): if b is Heroi: CristaisManager.definir_abrigado(false))
	add_child(area)

func _sair_vila(body: Node3D) -> void:
	if body is Heroi and not body.morto:
		GameState.posicao_salva = Vector3(0, 0, 0)
		GameState.hp_atual = body.hp
		SaveManager.salvar()
		get_tree().call_deferred("change_scene_to_file", "res://scenes/floresta.tscn")

func _spawn_heroi() -> void:
	heroi = Heroi.new()
	heroi.set_script(load("res://scripts/heroi.gd"))
	add_child(heroi)
	if GameState.veio_da_floresta:
		heroi.position = Vector3(0, 0.2, RAIO - 3.0)
		GameState.veio_da_floresta = false
	elif GameState.posicao_salva != Vector3.ZERO:
		heroi.position = GameState.posicao_salva
	else:
		# Fora da fonte: o centro da praça agora tem colisão.
		heroi.position = Vector3(0, 0.3, RAIO_PRACA - 2.5)
	heroi.atualizar_visual_equipamento()
	CristaisManager.definir_abrigado(true)
