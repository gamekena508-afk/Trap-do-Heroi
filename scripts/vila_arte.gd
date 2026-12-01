class_name VilaArte
extends RefCounted
## Peças autorais da vila: casas, telhados, árvores, cercas, portão, fonte,
## cristais e adereços.
##
## A build anterior usava caixa + prisma para casa e cilindro + esfera para
## árvore. Aqui cada peça é composta (fundação, reboco, enxaimel, porta,
## janela, beiral, cumeeira, chaminé), que é o que separa cenário de bloco.

const COR_PEDRA := Color("6b6660")
const COR_PEDRA_ESCURA := Color("4a4640")
const COR_REBOCO := Color("e2d3b4")
const COR_MADEIRA := Color("54382a")
const COR_MADEIRA_CLARA := Color("7d5638")
const COR_TELHA := Color("a34a35")
const COR_TELHA_ALT := Color("6f7f52")
const COR_PALHA := Color("bf9a58")
const COR_FOLHA := Color("35633f")
const COR_FOLHA_CLARA := Color("4d8a4a")
const COR_VIDRO := Color("2b2f38")

static var _cache: Dictionary = {}

## Material opaco reutilizado por cor: menos duplicação, menos memória.
static func mat(cor: Color, aspereza: float = 0.9, metal: float = 0.0) -> StandardMaterial3D:
	var chave := "%s|%.2f|%.2f" % [cor.to_html(false), aspereza, metal]
	if _cache.has(chave):
		return _cache[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = aspereza
	m.metallic = metal
	_cache[chave] = m
	return m

static func mat_luz(cor: Color, energia: float = 2.0) -> StandardMaterial3D:
	var chave := "luz|%s|%.2f" % [cor.to_html(false), energia]
	if _cache.has(chave):
		return _cache[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = energia
	_cache[chave] = m
	return m

static func caixa(tamanho: Vector3, pos: Vector3, cor: Color,
		rot_y: float = 0.0, material: StandardMaterial3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tamanho
	mi.mesh = b
	mi.material_override = material if material else mat(cor)
	mi.position = pos
	mi.rotation.y = rot_y
	return mi

static func cilindro(raio_topo: float, raio_base: float, altura: float,
		pos: Vector3, cor: Color, lados: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = raio_topo
	c.bottom_radius = raio_base
	c.height = altura
	c.radial_segments = lados
	mi.mesh = c
	mi.material_override = mat(cor)
	mi.position = pos
	return mi

static func esfera(raio: float, pos: Vector3, cor: Color, achatamento := 0.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = raio
	e.height = raio * 2.0 * achatamento
	e.radial_segments = 12
	e.rings = 7
	mi.mesh = e
	mi.material_override = mat(cor)
	mi.position = pos
	return mi

# --------------------------------------------------------------------- casa

## Casa de vila: fundação de pedra, reboco com enxaimel, porta, janelas com
## caixilho, telhado de duas águas com beiral, cumeeira e chaminé.
## [funcao] muda cor, letreiro e detalhe: casa, loja, ferreiro, pousada, guarda.
static func casa(funcao: String, largura: float, profundidade: float,
		rng: RandomNumberGenerator) -> Node3D:
	# Arte gerada primeiro; a casa procedural continua como rede de segurança.
	var gerada := CenarioLib.criar("casa", 1.0 + (0.18 if funcao == "pousada" else 0.0))
	if gerada != null:
		gerada.name = "Casa_%s" % funcao
		_recolorir_telhado(gerada, funcao)
		var corpo_g := StaticBody3D.new()
		corpo_g.collision_layer = 1
		var col_g := CollisionShape3D.new()
		var forma_g := BoxShape3D.new()
		forma_g.size = Vector3(largura + 0.4, 3.6, profundidade + 0.4)
		col_g.shape = forma_g
		col_g.position = Vector3(0, 1.8, 0)
		corpo_g.add_child(col_g)
		gerada.add_child(corpo_g)
		_detalhe_por_funcao(gerada, funcao, largura, profundidade * 0.5 + 0.3, rng)
		return gerada
	var raiz := Node3D.new()
	raiz.name = "Casa_%s" % funcao
	var altura: float = 2.9 if funcao != "pousada" else 4.4
	var cor_telha := COR_TELHA
	var cor_parede := COR_REBOCO
	match funcao:
		"ferreiro":
			cor_telha = Color("4c4a46")
			cor_parede = Color("b9a68a")
		"loja":
			cor_telha = COR_TELHA_ALT
		"pousada":
			cor_telha = COR_PALHA
		"guarda":
			cor_telha = Color("54606e")
			cor_parede = Color("cdc3ad")

	# fundação de pedra
	raiz.add_child(caixa(Vector3(largura + 0.35, 0.55, profundidade + 0.35),
		Vector3(0, 0.27, 0), COR_PEDRA))
	# corpo
	raiz.add_child(caixa(Vector3(largura, altura, profundidade),
		Vector3(0, 0.55 + altura * 0.5, 0), cor_parede))
	# enxaimel: cantoneiras, viga de cintura e mãos-francesas
	var meia := 0.55 + altura * 0.5
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			raiz.add_child(caixa(Vector3(0.18, altura, 0.18),
				Vector3(sx * (largura * 0.5 - 0.06), meia, sz * (profundidade * 0.5 - 0.06)),
				COR_MADEIRA))
	for sz in [-1.0, 1.0]:
		raiz.add_child(caixa(Vector3(largura + 0.04, 0.16, 0.1),
			Vector3(0, 0.55 + altura * 0.62, sz * (profundidade * 0.5 + 0.02)), COR_MADEIRA))
		raiz.add_child(_brace(largura, altura, sz * (profundidade * 0.5 + 0.02), -1.0))
		raiz.add_child(_brace(largura, altura, sz * (profundidade * 0.5 + 0.02), 1.0))
	for sx in [-1.0, 1.0]:
		raiz.add_child(caixa(Vector3(0.1, 0.16, profundidade + 0.04),
			Vector3(sx * (largura * 0.5 + 0.02), 0.55 + altura * 0.62, 0), COR_MADEIRA))

	# porta virada para +Z, com soleira e batente
	var z := profundidade * 0.5 + 0.03
	raiz.add_child(caixa(Vector3(1.12, 2.05, 0.12), Vector3(0, 0.55 + 1.02, z), COR_MADEIRA))
	raiz.add_child(caixa(Vector3(0.9, 1.85, 0.1), Vector3(0, 0.55 + 0.94, z + 0.03),
		COR_MADEIRA_CLARA))
	raiz.add_child(cilindro(0.05, 0.05, 0.12, Vector3(0.3, 0.55 + 0.95, z + 0.1),
		Color("caa14a"), 8))
	raiz.add_child(caixa(Vector3(1.5, 0.1, 0.5), Vector3(0, 0.55, z + 0.2), COR_PEDRA))

	# janelas com caixilho em cruz e vidro que acende à noite
	for lado in [-1.0, 1.0]:
		var jx: float = lado * largura * 0.3
		if absf(jx) > 0.75:
			raiz.add_child(_janela(Vector3(jx, 0.55 + altura * 0.58, z), 0.0))
	for sx in [-1.0, 1.0]:
		raiz.add_child(_janela(
			Vector3(sx * (largura * 0.5 + 0.03), 0.55 + altura * 0.58, 0),
			sx * PI * 0.5))

	# Telhado de duas águas.
	#
	# DEFEITO CORRIGIDO em 2026-08-26 (`tests/provas/vila_casas_13h.png`): a
	# versão anterior usava uma laje de comprimento `comprimento * 2` centrada
	# na origem, então cada água atravessava a cumeeira e saía para o outro
	# lado — o telhado virava um V invertido gigante.
	#
	# Geometria correta, com beiral `b` e meia-profundidade `m`:
	#   subida     = m * tan(inclinação)
	#   comprimento = m / cos(inclinação)      (do cume até o beiral)
	#   centro da água = (0, base + subida/2, ±m/2), girado ±inclinação em X.
	# Rotação em X por θ leva o ponto (0,0,L) para y = -L·sen θ, ou seja a
	# ponta +Z desce — por isso o sinal do lado casa com o sinal do Z.
	var base_telhado := 0.55 + altura
	var inclinacao := 0.58
	var beiral := 0.45
	var meia_prof := profundidade * 0.5 + beiral
	var subida := meia_prof * tan(inclinacao)
	var comprimento := meia_prof / cos(inclinacao)
	var altura_cumeeira := base_telhado + subida
	for lado in [-1.0, 1.0]:
		var agua := caixa(Vector3(largura + beiral * 2.0, 0.14, comprimento),
			Vector3.ZERO, cor_telha)
		agua.rotation.x = lado * inclinacao
		agua.position = Vector3(0, base_telhado + subida * 0.5, lado * meia_prof * 0.5)
		raiz.add_child(agua)
	# cumeeira: viga fina no topo, cobrindo a junta das duas águas
	raiz.add_child(caixa(Vector3(largura + beiral * 2.0 + 0.1, 0.16, 0.3),
		Vector3(0, altura_cumeeira + 0.02, 0), cor_telha.darkened(0.28)))
	# oitões: o triângulo que fecha o vão entre a parede e as duas águas
	for sz in [-1.0, 1.0]:
		var oitao := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		prisma.size = Vector3(largura, subida, 0.12)
		oitao.mesh = prisma
		oitao.material_override = mat(cor_parede.darkened(0.1))
		oitao.position = Vector3(0, base_telhado + subida * 0.5,
			sz * (profundidade * 0.5 - 0.06))
		raiz.add_child(oitao)

	# chaminé
	if funcao != "loja":
		var cx: float = largura * 0.28 * (1.0 if rng.randf() < 0.5 else -1.0)
		raiz.add_child(caixa(Vector3(0.6, 1.5, 0.6),
			Vector3(cx, altura_cumeeira - 0.1, -profundidade * 0.18), COR_PEDRA_ESCURA))
		raiz.add_child(caixa(Vector3(0.78, 0.14, 0.78),
			Vector3(cx, altura_cumeeira + 0.62, -profundidade * 0.18), COR_PEDRA))

	_detalhe_por_funcao(raiz, funcao, largura, z, rng)

	# colisão única do volume principal
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(largura + 0.4, altura + 0.55, profundidade + 0.4)
	col.shape = forma
	col.position = Vector3(0, (altura + 0.55) * 0.5, 0)
	corpo.add_child(col)
	raiz.add_child(corpo)
	return raiz

static func _brace(largura: float, altura: float, z: float, lado: float) -> MeshInstance3D:
	var b := caixa(Vector3(0.12, altura * 0.52, 0.09), Vector3.ZERO, COR_MADEIRA)
	b.rotation.z = lado * 0.62
	b.position = Vector3(lado * largura * 0.26, 0.55 + altura * 0.3, z)
	return b

static func _janela(pos: Vector3, rot_y: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot_y
	n.add_child(caixa(Vector3(1.0, 1.1, 0.1), Vector3.ZERO, COR_MADEIRA))
	var vidro := caixa(Vector3(0.8, 0.9, 0.06), Vector3(0, 0, 0.04), COR_VIDRO)
	vidro.name = "Vidro"
	vidro.material_override = mat(COR_VIDRO, 0.25, 0.1)
	n.add_child(vidro)
	n.add_child(caixa(Vector3(0.08, 0.9, 0.09), Vector3(0, 0, 0.07), COR_MADEIRA_CLARA))
	n.add_child(caixa(Vector3(0.8, 0.08, 0.09), Vector3(0, 0, 0.07), COR_MADEIRA_CLARA))
	n.add_child(caixa(Vector3(1.16, 0.12, 0.26), Vector3(0, -0.6, 0.06), COR_MADEIRA))
	n.add_to_group("janelas_vila")
	return n

static func _detalhe_por_funcao(raiz: Node3D, funcao: String, largura: float,
		z: float, rng: RandomNumberGenerator) -> void:
	match funcao:
		"loja":
			raiz.add_child(caixa(Vector3(largura * 0.9, 0.12, 1.5),
				Vector3(0, 3.05, z + 0.7), Color("c2603f")))
			for i in 5:
				raiz.add_child(caixa(Vector3(largura * 0.16, 0.1, 1.45),
					Vector3(-largura * 0.36 + i * largura * 0.18, 3.09, z + 0.7),
					Color("e8e2d2") if i % 2 == 0 else Color("c2603f")))
			raiz.add_child(barril(Vector3(largura * 0.42, 0, z + 0.5)))
			raiz.add_child(caixote(Vector3(-largura * 0.42, 0, z + 0.5), rng))
		"ferreiro":
			# bigorna, tenda de trabalho e brasa acesa
			raiz.add_child(caixa(Vector3(0.9, 0.55, 0.6),
				Vector3(largura * 0.5 + 1.3, 0.28, z - 0.4), COR_PEDRA_ESCURA))
			var bigorna := caixa(Vector3(0.72, 0.26, 0.34),
				Vector3(largura * 0.5 + 1.3, 0.68, z - 0.4), Color("3a3a40"))
			bigorna.material_override = mat(Color("3a3a40"), 0.35, 0.85)
			raiz.add_child(bigorna)
			var brasa := caixa(Vector3(0.8, 0.16, 0.8),
				Vector3(largura * 0.5 + 1.3, 0.95, z + 0.9), Color("ff7a2a"))
			brasa.material_override = mat_luz(Color("ff6a1e"), 3.2)
			raiz.add_child(brasa)
			raiz.add_child(caixa(Vector3(1.1, 0.9, 1.1),
				Vector3(largura * 0.5 + 1.3, 0.45, z + 0.9), COR_PEDRA))
			var luz := OmniLight3D.new()
			luz.light_color = Color("ff8438")
			luz.light_energy = 2.0
			luz.omni_range = 6.0
			luz.position = Vector3(largura * 0.5 + 1.3, 1.4, z + 0.9)
			raiz.add_child(luz)
		"pousada":
			raiz.add_child(placa("Pousada do\nCarvalho",
				Vector3(largura * 0.5 + 0.35, 2.6, z - 0.2)))
			for i in 3:
				raiz.add_child(barril(Vector3(-largura * 0.5 - 0.6, 0, z - 1.0 - i * 0.8)))
		"guarda":
			raiz.add_child(caixa(Vector3(0.16, 2.4, 0.16),
				Vector3(largura * 0.5 + 0.6, 1.2, z - 0.3), COR_MADEIRA))
			var bandeira := caixa(Vector3(1.1, 0.7, 0.05),
				Vector3(largura * 0.5 + 1.15, 2.1, z - 0.3), Color("3f5f9e"))
			raiz.add_child(bandeira)

# ------------------------------------------------------------------ adereços

static func barril(pos: Vector3) -> Node3D:
	var gerada := CenarioLib.criar("barril")
	if gerada != null:
		gerada.position = pos
		return gerada
	var n := Node3D.new()
	n.position = pos
	n.add_child(cilindro(0.3, 0.34, 0.86, Vector3(0, 0.43, 0), COR_MADEIRA_CLARA, 10))
	for y in [0.24, 0.62]:
		n.add_child(cilindro(0.36, 0.36, 0.07, Vector3(0, y, 0), Color("3d3a36"), 10))
	return n

static func caixote(pos: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var gerada := CenarioLib.criar("caixote")
	if gerada != null:
		gerada.position = pos
		gerada.rotation.y = rng.randf() * TAU
		return gerada
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rng.randf() * TAU
	n.add_child(caixa(Vector3(0.7, 0.7, 0.7), Vector3(0, 0.35, 0), COR_MADEIRA_CLARA))
	for eixo in [Vector3(0, 0, 0.36), Vector3(0.36, 0, 0)]:
		var ripa := caixa(Vector3(0.74, 0.08, 0.04) if eixo.z != 0.0 else Vector3(0.04, 0.08, 0.74),
			Vector3(eixo.x, 0.35, eixo.z), COR_MADEIRA)
		n.add_child(ripa)
	return n

## A arte gerada substitui a MADEIRA, nunca o `Label3D`: o texto da placa é
## informação de jogo e continua sendo desenhado por cima.
static func placa(texto: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	var arte := CenarioLib.criar("placa")
	if arte:
		arte.position.y = -1.15
		n.add_child(arte)
	else:
		n.add_child(caixa(Vector3(1.5, 0.75, 0.08), Vector3.ZERO, COR_MADEIRA_CLARA))
		n.add_child(caixa(Vector3(1.6, 0.1, 0.12), Vector3(0, 0.42, 0), COR_MADEIRA))
	var l := Label3D.new()
	l.text = texto
	l.font_size = 44
	l.pixel_size = 0.0032
	l.outline_size = 8
	l.modulate = Color("3b2a1c")
	l.outline_modulate = Color("e2d3b4")
	l.position = Vector3(0, 0, 0.06)
	l.double_sided = false
	n.add_child(l)
	return n

static func banco(pos: Vector3, rot_y: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot_y
	var arte := CenarioLib.criar("banco")
	if arte:
		n.add_child(arte)
		return n
	n.add_child(caixa(Vector3(1.8, 0.12, 0.5), Vector3(0, 0.46, 0), COR_MADEIRA_CLARA))
	n.add_child(caixa(Vector3(1.8, 0.5, 0.1), Vector3(0, 0.75, -0.2), COR_MADEIRA_CLARA))
	for sx in [-0.7, 0.7]:
		n.add_child(caixa(Vector3(0.12, 0.46, 0.44), Vector3(sx, 0.23, 0), COR_MADEIRA))
	return n

static func carroca(pos: Vector3, rot_y: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot_y
	var arte := CenarioLib.criar("carroca")
	if arte:
		n.add_child(arte)
		return n
	n.add_child(caixa(Vector3(2.4, 0.6, 1.3), Vector3(0, 0.85, 0), COR_MADEIRA_CLARA))
	n.add_child(caixa(Vector3(2.5, 0.12, 1.4), Vector3(0, 1.16, 0), COR_MADEIRA))
	for sx in [-0.85, 0.85]:
		for sz in [-0.72, 0.72]:
			var roda := cilindro(0.45, 0.45, 0.14, Vector3(sx, 0.45, sz), COR_MADEIRA, 12)
			roda.rotation.x = PI * 0.5
			n.add_child(roda)
	n.add_child(caixa(Vector3(0.14, 0.14, 1.6), Vector3(0, 0.7, 1.5), COR_MADEIRA))
	return n

static func varal(a: Vector3, b: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	for p in [a, b]:
		n.add_child(caixa(Vector3(0.12, 2.4, 0.12), p + Vector3(0, 1.2, 0), COR_MADEIRA))
	var meio := (a + b) * 0.5
	var comprimento := a.distance_to(b)
	var corda := caixa(Vector3(comprimento, 0.04, 0.04), meio + Vector3(0, 2.3, 0),
		Color("cbbfa2"))
	corda.rotation.y = atan2(b.x - a.x, b.z - a.z) + PI * 0.5
	n.add_child(corda)
	var cores := [Color("c2603f"), Color("3f5f9e"), Color("e8e2d2"), Color("7ab648")]
	for i in 4:
		var t := (i + 1.0) / 5.0
		var p := a.lerp(b, t)
		var pano := caixa(Vector3(0.5, 0.7, 0.03), p + Vector3(0, 1.95, 0),
			cores[rng.randi() % cores.size()])
		pano.rotation.y = corda.rotation.y
		n.add_child(pano)
	return n

## Pedra. Devolve `Node3D` porque a arte gerada é uma cena, não um `MeshInstance3D`.
static func pedra_no(pos: Vector3, escala: float, rng: RandomNumberGenerator) -> Node3D:
	var gerada := CenarioLib.criar("pedra", escala)
	if gerada != null:
		gerada.position = pos
		gerada.rotation.y = rng.randf() * TAU
		return gerada
	return pedra(pos, escala, rng)

static func pedra(pos: Vector3, escala: float, rng: RandomNumberGenerator) -> MeshInstance3D:
	var p := esfera(0.5 * escala, pos + Vector3(0, 0.22 * escala, 0),
		COR_PEDRA.lerp(COR_PEDRA_ESCURA, rng.randf()), 0.62)
	p.rotation = Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)
	p.scale = Vector3(1.0, 0.8, rng.randf_range(0.7, 1.2))
	return p

static func flor(pos: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	var cores := [Color("e8d24a"), Color("d96a9c"), Color("e8e2d2"), Color("9a6ad9")]
	var cor: Color = cores[rng.randi() % cores.size()]
	for i in 3:
		var h := rng.randf_range(0.18, 0.32)
		var off := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
		n.add_child(cilindro(0.015, 0.02, h, off + Vector3(0, h * 0.5, 0), COR_FOLHA_CLARA, 5))
		n.add_child(esfera(0.06, off + Vector3(0, h, 0), cor, 0.7))
	return n

# ------------------------------------------------------------------ árvores

## Árvore anime.
##
## Se existir arte gerada no Neural4D (`assets/modelos/cenario/`), ela vem
## primeiro; a versão procedural abaixo é a rede de segurança que mantém o jogo
## inteiro enquanto o asset não chega.
static func arvore(rng: RandomNumberGenerator, escala: float = 1.0) -> Node3D:
	var gerada := CenarioLib.criar("arvore", escala * rng.randf_range(0.9, 1.15))
	if gerada != null:
		gerada.rotation.y = rng.randf() * TAU
		colisao_tronco(gerada, 0.34 * escala, 3.2 * escala)
		return gerada
	var n := Node3D.new()
	var altura := rng.randf_range(2.6, 3.8) * escala
	var inclinacao := rng.randf_range(-0.07, 0.07)
	var tronco := cilindro(0.16 * escala, 0.34 * escala, altura,
		Vector3(0, altura * 0.5, 0), Color("4b3525"), 9)
	tronco.rotation.z = inclinacao
	n.add_child(tronco)
	# raízes salientes
	for i in 4:
		var a := TAU * i / 4.0 + rng.randf() * 0.6
		var r := cilindro(0.05 * escala, 0.13 * escala, 0.5 * escala,
			Vector3(cos(a) * 0.25 * escala, 0.18 * escala, sin(a) * 0.25 * escala),
			Color("42301f"), 6)
		r.rotation = Vector3(0.5 * sin(a), 0, -0.5 * cos(a))
		n.add_child(r)
	# galhos curtos
	for i in 2:
		var a := rng.randf() * TAU
		var g := cilindro(0.05 * escala, 0.09 * escala, 0.9 * escala,
			Vector3(cos(a) * 0.3 * escala, altura * 0.72, sin(a) * 0.3 * escala),
			Color("4b3525"), 6)
		g.rotation = Vector3(0.7 * sin(a), 0, -0.7 * cos(a))
		n.add_child(g)
	# copa em grupos
	var topo := altura + 0.15 * escala
	var grupos := [
		[Vector3(0, topo + 0.35 * escala, 0), 1.25, COR_FOLHA_CLARA],
		[Vector3(-0.75 * escala, topo - 0.1 * escala, 0.35 * escala), 1.0, COR_FOLHA],
		[Vector3(0.8 * escala, topo - 0.05 * escala, -0.3 * escala), 1.05, COR_FOLHA],
		[Vector3(0.15 * escala, topo - 0.45 * escala, 0.85 * escala), 0.88, COR_FOLHA],
		[Vector3(-0.2 * escala, topo - 0.5 * escala, -0.8 * escala), 0.9,
			COR_FOLHA.darkened(0.12)],
	]
	for g in grupos:
		var r: float = float(g[1]) * escala * rng.randf_range(0.9, 1.12)
		var folha := esfera(r, g[0] as Vector3, g[2] as Color, rng.randf_range(0.68, 0.86))
		folha.rotation.y = rng.randf() * TAU
		n.add_child(folha)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	var col := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 0.34 * escala
	forma.height = altura
	col.shape = forma
	col.position = Vector3(0, altura * 0.5, 0)
	corpo.add_child(col)
	n.add_child(corpo)
	return n

static func arbusto(pos: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var gerada := CenarioLib.criar("arbusto", rng.randf_range(0.85, 1.25))
	if gerada != null:
		gerada.position = pos
		gerada.rotation.y = rng.randf() * TAU
		return gerada
	var n := Node3D.new()
	n.position = pos
	for i in 3:
		var r := rng.randf_range(0.35, 0.6)
		n.add_child(esfera(r, Vector3(rng.randf_range(-0.4, 0.4), r * 0.75,
			rng.randf_range(-0.4, 0.4)),
			COR_FOLHA.lerp(COR_FOLHA_CLARA, rng.randf()), 0.75))
	return n

# ------------------------------------------------------------- cerca e portão

static func cerca(de: Vector3, ate: Vector3) -> Node3D:
	var n := Node3D.new()
	var comprimento := de.distance_to(ate)
	var passos := maxi(int(comprimento / 2.0), 1)
	var angulo := atan2(ate.x - de.x, ate.z - de.z)
	for i in passos + 1:
		var p := de.lerp(ate, float(i) / float(passos))
		n.add_child(caixa(Vector3(0.16, 1.5, 0.16), p + Vector3(0, 0.75, 0), COR_MADEIRA))
	for altura in [0.55, 1.15]:
		var meio := (de + ate) * 0.5
		var trave := caixa(Vector3(0.1, 0.13, comprimento), meio + Vector3(0, altura, 0),
			COR_MADEIRA_CLARA)
		trave.rotation.y = angulo
		n.add_child(trave)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(0.4, 1.6, comprimento)
	col.shape = forma
	col.position = (de + ate) * 0.5 + Vector3(0, 0.8, 0)
	col.rotation.y = angulo
	corpo.add_child(col)
	n.add_child(corpo)
	return n

static func portao(pos: Vector3, largura: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	var arte := CenarioLib.criar("portao")
	if arte:
		# A peça gerada nasce com uma largura só; a vila pede largura variável,
		# então a escala horizontal acompanha o vão sem esticar a altura.
		arte.scale.x = clampf(largura / 5.0, 0.75, 1.6)
		n.add_child(arte)
		return n
	for sx in [-1.0, 1.0]:
		var x: float = sx * largura * 0.5
		n.add_child(caixa(Vector3(0.85, 0.7, 0.85), Vector3(x, 0.35, 0), COR_PEDRA))
		n.add_child(caixa(Vector3(0.55, 4.2, 0.55), Vector3(x, 2.4, 0), COR_MADEIRA))
		n.add_child(caixa(Vector3(0.75, 0.3, 0.75), Vector3(x, 4.6, 0), COR_MADEIRA_CLARA))
	n.add_child(caixa(Vector3(largura + 1.1, 0.5, 0.45), Vector3(0, 4.5, 0), COR_MADEIRA))
	n.add_child(caixa(Vector3(largura + 1.6, 0.28, 0.9), Vector3(0, 4.95, 0), COR_TELHA))
	# tabuleta e estandartes
	var l := Label3D.new()
	l.text = "CARVALHO"
	l.font_size = 64
	l.pixel_size = 0.006
	l.outline_size = 10
	l.modulate = Color("f0e1bd")
	l.outline_modulate = Color("2a1d14")
	l.position = Vector3(0, 4.5, 0.28)
	n.add_child(l)
	for sx in [-1.0, 1.0]:
		var flamula := caixa(Vector3(0.7, 1.6, 0.04),
			Vector3(sx * largura * 0.28, 3.4, 0.3), Color("3f5f9e"))
		n.add_child(flamula)
	return n

# ------------------------------------------------------------ fonte e cristal

static func fonte(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.add_child(cilindro(2.3, 2.5, 0.5, Vector3(0, 0.25, 0), COR_PEDRA, 20))
	n.add_child(cilindro(1.95, 1.95, 0.42, Vector3(0, 0.5, 0), Color("3f6e86"), 20))
	var agua := cilindro(1.95, 1.95, 0.06, Vector3(0, 0.62, 0), Color("6fb6d6"), 20)
	agua.material_override = mat(Color("6fb6d6"), 0.12, 0.2)
	n.add_child(agua)
	n.add_child(cilindro(0.42, 0.6, 1.5, Vector3(0, 1.25, 0), COR_PEDRA, 12))
	n.add_child(cilindro(0.85, 0.62, 0.2, Vector3(0, 2.05, 0), COR_PEDRA, 14))
	n.add_child(cristal(Vector3(0, 2.6, 0), 0.75, Color("7fd8e8")))
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	var col := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 2.5
	forma.height = 1.0
	col.shape = forma
	col.position = Vector3(0, 0.5, 0)
	corpo.add_child(col)
	n.add_child(corpo)
	return n

## Cristal protetor: prisma facetado com núcleo aceso e halo.
## DEFEITO MEDIDO em 2026-08-26 (`tests/provas/vila_portao_13h.png`, recorte em
## `/tmp/cristal_zoom2.png`): ao meio-dia o cristal saía **branco chapado**, sem
## nenhum traço da cor ciano, parecendo um cone de gesso.
##
## Causa: `metallic = 0.35` com `roughness = 0.18` sob sol direto e tonemap
## filmic satura o especular; o albedo já vinha clareado (`cor.r * 0.55` sobre
## um ciano pálido) e a emissão empurrava o resto para 1.0. Três coisas somadas.
##
## Correção: albedo **escurecido** para a cor sobreviver à luz, metálico zerado,
## rugosidade alta o bastante para o brilho não virar disco branco, e o vidro
## claro fica só no núcleo interno — que é o que dá leitura de cristal.
static func cristal(pos: Vector3, escala: float, cor: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "Cristal"
	n.position = pos

	var casca := StandardMaterial3D.new()
	casca.albedo_color = Color(cor.r * 0.30, cor.g * 0.46, cor.b * 0.62, 0.78)
	casca.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	casca.emission_enabled = true
	casca.emission = cor.darkened(0.45)
	casca.emission_energy_multiplier = 0.55
	casca.roughness = 0.55
	casca.metallic = 0.0
	casca.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	casca.cull_mode = BaseMaterial3D.CULL_DISABLED

	var nucleo := StandardMaterial3D.new()
	nucleo.albedo_color = cor.lightened(0.15)
	nucleo.emission_enabled = true
	nucleo.emission = cor
	nucleo.emission_energy_multiplier = 1.4
	nucleo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Três lascas de tamanhos diferentes leem como cristal; um cone só lê como
	# cone. Ângulos e escalas fixos: aleatório aqui faria a vila mudar de forma
	# a cada carregamento e quebraria a comparação entre capturas.
	var lascas := [
		[1.00, 0.42, 0.00, Vector3.ZERO],
		[0.62, 0.26, 0.95, Vector3(0.30, 0.0, -0.16)],
		[0.48, 0.20, -1.10, Vector3(-0.26, 0.0, 0.22)],
	]
	for l in lascas:
		var alt: float = float(l[0]) * 1.7 * escala
		var raio: float = float(l[1]) * escala
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.015 * escala
		c.bottom_radius = raio
		c.height = alt
		c.radial_segments = 6
		mi.mesh = c
		# Material por lasca: `CristaisManager` altera o do "Corpo", e um material
		# compartilhado faria as três lascas escurecerem juntas — o que é bonito
		# por acaso, mas some com a leitura de dano parcial.
		mi.material_override = casca.duplicate()
		mi.position = (l[3] as Vector3) * escala + Vector3(0, alt * 0.5, 0)
		mi.rotation.y = float(l[2])
		mi.rotation.z = float(l[2]) * 0.08
		# `CristaisManager` escurece o cristal danificado procurando o filho
		# chamado "Corpo". Renomear a lasca principal quebraria o dano em
		# silêncio, sem erro nenhum no log.
		if n.get_child_count() == 0:
			mi.name = "Corpo"
		n.add_child(mi)

	# Núcleo interno: pequeno, sem sombreamento, é ele que garante que a cor
	# apareça mesmo com o sol a pino.
	var alma := MeshInstance3D.new()
	var am := CylinderMesh.new()
	am.top_radius = 0.01 * escala
	am.bottom_radius = 0.15 * escala
	am.height = 1.15 * escala
	am.radial_segments = 6
	alma.mesh = am
	alma.material_override = nucleo
	alma.position = Vector3(0, 0.62 * escala, 0)
	n.add_child(alma)

	var luz := OmniLight3D.new()
	luz.name = "Luz"
	luz.light_color = cor
	luz.light_energy = 1.6
	luz.omni_range = 9.0 * escala
	luz.position = Vector3(0, 1.0 * escala, 0)
	n.add_child(luz)
	return n

# ------------------------------------------------------------------ lanterna

## Ponte de madeira sobre o rio (§19).
##
## Existe por uma razão de projeto, não de enfeite: onde a estrada cruza o rio,
## sem ponte o mundo teria caminho que não se atravessa — pior que não ter
## caminho. A colisão é sólida e fica ACIMA da água.
static func ponte(pos: Vector3, comprimento: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Ponte"
	n.position = pos
	var largura := 4.0
	var tabuleiro := caixa(Vector3(largura, 0.22, comprimento),
		Vector3(0, 0.42, 0), COR_MADEIRA_CLARA)
	n.add_child(tabuleiro)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(largura, 0.4, comprimento)
	col.shape = box
	col.position = Vector3(0, 0.35, 0)
	corpo.add_child(col)
	n.add_child(corpo)
	# guarda-corpo dos dois lados, senão a ponte lê como tábua solta
	for lado in [-1.0, 1.0]:
		n.add_child(caixa(Vector3(0.14, 0.5, comprimento),
			Vector3(lado * (largura * 0.5 - 0.1), 0.78, 0), COR_MADEIRA))
		var passo: float = comprimento / 4.0
		for i in 5:
			n.add_child(caixa(Vector3(0.16, 0.75, 0.16),
				Vector3(lado * (largura * 0.5 - 0.1), 0.4, -comprimento * 0.5 + i * passo),
				COR_MADEIRA))
	return n

static func lanterna(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Lanterna"
	n.position = pos
	n.add_child(caixa(Vector3(0.3, 0.22, 0.3), Vector3(0, 0.11, 0), COR_PEDRA))
	n.add_child(cilindro(0.055, 0.085, 2.4, Vector3(0, 1.3, 0), COR_MADEIRA, 8))
	# Gaiola ABERTA: a versão anterior era uma caixa fechada e escondia a chama,
	# então a vila ficava escura à noite com a luz acesa por dentro do bloco.
	var altura := 2.62
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			n.add_child(caixa(Vector3(0.05, 0.42, 0.05),
				Vector3(sx * 0.16, altura, sz * 0.16), Color("2f2a24")))
	n.add_child(caixa(Vector3(0.42, 0.06, 0.42), Vector3(0, altura - 0.22, 0),
		Color("2f2a24")))
	var chama := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.13
	esf.height = 0.30
	esf.radial_segments = 8
	esf.rings = 5
	chama.mesh = esf
	chama.name = "Chama"
	chama.material_override = mat_luz(Color("ffb347"), 5.0)
	chama.position = Vector3(0, altura, 0)
	n.add_child(chama)
	var tampa := MeshInstance3D.new()
	var pir := PrismMesh.new()
	pir.size = Vector3(0.5, 0.26, 0.5)
	tampa.mesh = pir
	tampa.material_override = mat(Color("46403a"), 0.6, 0.4)
	tampa.position = Vector3(0, altura + 0.34, 0)
	n.add_child(tampa)
	var luz := OmniLight3D.new()
	luz.name = "Luz"
	luz.light_color = Color("ffb15a")
	luz.light_energy = 2.2
	luz.omni_range = 11.0
	luz.shadow_enabled = false
	luz.position = Vector3(0, altura, 0)
	n.add_child(luz)
	return n


## Colisão de tronco para arte gerada, que vem sem corpo físico.
static func colisao_tronco(raiz: Node3D, raio: float, altura: float) -> void:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	var col := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = raio
	forma.height = altura
	col.shape = forma
	col.position = Vector3(0, altura * 0.5, 0)
	corpo.add_child(col)
	raiz.add_child(corpo)


## Distingue a função da casa gerada sem gerar um modelo por função: matiza o
## material mais alto (o telhado) por papel.
static func _recolorir_telhado(raiz: Node3D, funcao: String) -> void:
	var cores := {
		"ferreiro": Color("6a635c"), "loja": Color("7f8a5a"),
		"pousada": Color("c2a05a"), "guarda": Color("6a7c92"),
	}
	if not cores.has(funcao):
		return
	var alvo: Color = cores[funcao]
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.get_surface_override_material_count():
			var base := m.get_active_material(i)
			if base is BaseMaterial3D:
				var copia: BaseMaterial3D = base.duplicate()
				copia.albedo_color = copia.albedo_color.lerp(alvo, 0.35)
				m.set_surface_override_material(i, copia)
