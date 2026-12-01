class_name Floresta
extends Node3D
## Mundo procedural por chunks com seed persistente, biomas conectados,
## acampamentos que vêm do mundo vivo, baús que lembram terem sido abertos e
## fila de geração com orçamento por quadro.
##
## A vegetação repetida usa MultiMesh: antes eram dois nós por árvore, o que
## enchia a cena de draw calls sem necessidade.
##
## Ordem do Pai, 2026-08-26: a floresta estava rala. A densidade subiu e um
## punhado de árvores por chunk vira `Recurso` colhível — derruba, vira madeira
## e vende no mercador.

const CHUNK := 40.0
## DEFEITO RELATADO: "não consigo ver monstro".
##
## MEDIDO (`tests/diag_bugs.json`): o herói nasce em (0, 0, 120), a clareira do
## portal limpava **60 m** de raio e o carregamento ia a `2 × 40 = 80 m`. Ou
## seja: a bolha inteira em volta do jogador nascia VAZIA, e o monstro mais
## próximo estava a **70,6 m** — já dentro da faixa em que o modelo some.
## Dos 43 monstros da cena, nenhum era visível de perto.
##
## Três números mudam juntos, porque o defeito é a relação entre eles:
## clareira menor que o raio de carregamento, e alcance de visão maior que a
## clareira.
const RAIO_CHUNKS := 3
const RAIO_DESCARTE := 4
const CLAREIRA := 24.0
const CHUNKS_POR_QUADRO := 1
## Multiplicador de densidade de vegetação por chunk.
const DENSIDADE := 2.4
## Quantas árvores de cada chunk são colhíveis (nós de verdade, não MultiMesh).
const ARVORES_COLHIVEIS := 3
const TUFO_ALTURA := 0.55

var chunks := {}          # Vector2i -> Node3D
var heroi: Heroi
var ceu: CeuDinamico
var bioma_atual := ""
## DEFEITO RELATADO pelo Pai em 2026-08-26, jogando: "quando exploro o mundo
## morro e fico debaixo do chão".
##
## MEDIDO (`tests/diag_bugs.json`): a malha do terreno é um plano de **900 m**,
## ou seja alcança só 450 m do centro; a colisão é `WorldBoundaryShape3D`, que é
## um plano **INFINITO**. Passando de 450 m o jogador continua andando em cima de
## algo sólido que **não é desenhado** — dá a sensação exata de estar por baixo
## do mundo.
##
## Correção: o terreno acompanha o jogador, ancorado numa grade para a textura
## não escorregar junto.
var _terreno: MeshInstance3D
const PASSO_TERRENO := 20.0

var _fila: Array[Vector2i] = []
var _na_fila := {}

## ENGASGO MEDIDO em 2026-08-28, na GPU real, com `HERO_PERF=1`:
##
##   chunk/inimigos  : médio 17,96 ms   **pior 269,26 ms**
##   chunk/colhiveis : médio  4,83 ms   pior  78,88 ms
##   chunk/rede      : médio  5,34 ms   pior   9,67 ms
##
## Um quadro a 60 FPS tem 16,7 ms. Criar os inimigos de um chunk sozinho comia
## até **16 quadros**, e é isso que o Pai sentiu como travada — não era FPS
## baixo (média 69,6), era pico: o mínimo caía para 10.
##
## A rede de estradas custa 5 ms e **não era a culpada**, apesar de ser a
## suspeita óbvia por ser a mais nova.
##
## Correção: criar inimigo e recurso sai do laço de geração e vira fila com
## orçamento de tempo por quadro. O conteúdo é o mesmo; o custo é diluído.
const ORCAMENTO_SPAWN_MS := 4.0
var _gerados_quadro := 0
var _nos_anterior := 0
var _fila_spawn: Array[Dictionary] = []

func _ready() -> void:
	Exploracao.definir_regiao("floresta")
	CristaisManager.limpar()
	CristaisManager.definir_abrigado(false)
	_ambiente()
	_chao()
	# Carga fria ANTES do jogador ter o controle: o primeiro inimigo de cada
	# malha custava ~130 ms no meio do jogo (`tests/postcheck_performance.json`).
	# ⚠️ MEDIDO, e contra a minha primeira intuição: distribuir o aquecimento em
	# quadros MELHOROU a vila (mínimo 55 -> 89) e PIOROU a floresta (mínimo 7 -> 5,
	# picos 2 -> 8). Na vila não há geração de chunk competindo; na floresta há, e
	# os dois espalhados juntos são piores que um bloqueio curto.
	#
	# Então aqui é bloqueante — e no fluxo real ele nem roda, porque o menu já
	# aqueceu a floresta e `_prontas` faz esta chamada virar no-op. O bloqueio só
	# acontece para quem pula o menu, como as ferramentas de medição.
	if not AquecimentoFila.ja_aquecida("floresta"):
		var aq := Aquecimento.preparar(self, "floresta")
		print("[aquecimento] floresta (bloqueante): %.1f ms" % aq["ms"])
	_spawn_heroi()
	_portal_vila()
	Exploracao.registrar_ponto("clareira", "Clareira do Portal", "floresta",
		Vector3(0, 0, 116), "marco", true)
	UIManager.garantir_hud()
	UIManager.hud_visivel(true)
	MundoPersistente.horda_chegou.connect(_ao_horda_chegar)

func _ambiente() -> void:
	ceu = WorldStyle.ambiente("floresta") as CeuDinamico
	add_child(ceu)
	AudioManager.definir_contexto("floresta", true)
	AudioManager.definir_contexto("vila", false)
	AudioManager.definir_contexto("noite", RelogioMundo.e_noite())
	AudioManager.tocar_musica(true)

func _chao() -> void:
	var mi := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(900, 900)
	mi.mesh = plano
	mi.material_override = WorldStyle.terreno(Color("1f3b2c"), Color("3f7140"), 0.025)
	mi.position.y = -0.05
	mi.name = "Terreno"
	add_child(mi)
	_terreno = mi
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	var col := CollisionShape3D.new()
	var shape := WorldBoundaryShape3D.new()
	shape.plane = Plane(Vector3.UP, 0.0)
	col.shape = shape
	corpo.add_child(col)
	add_child(corpo)

func _spawn_heroi() -> void:
	heroi = Heroi.new()
	heroi.set_script(load("res://scripts/heroi.gd"))
	add_child(heroi)
	heroi.position = Vector3(0, 0.2, 120)  # fora da clareira, perto do portal de volta
	Exploracao.registrar_ponto("portal_volta", "Portal de Volta", "floresta",
		Vector3(0, 0, 112), "portal", true)
	heroi.atualizar_visual_equipamento()
	for i in Equipe.ativos.size():
		var aliado := CharacterBody3D.new()
		aliado.set_script(preload("res://scripts/companheiro.gd"))
		aliado.set("id", Equipe.ativos[i])
		aliado.set("heroi", heroi)
		aliado.set("indice", i)
		aliado.position = heroi.position + Vector3(-1.7 if i == 0 else 1.7, 0, 2.6)
		add_child(aliado)

# ------------------------------------------------------------------ portal

func _portal_vila() -> void:
	var portal := Area3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(6, 3, 2)
	col.shape = shape
	portal.add_child(col)
	portal.position = Vector3(0, 1.5, 112)
	portal.collision_mask = 2  # herói está na layer 2
	portal.body_entered.connect(_voltar_vila)
	add_child(portal)
	# A readable landmark replaces the old floating slab at the return gate.
	var pedra := StandardMaterial3D.new()
	pedra.albedo_color = Color("556270")
	pedra.roughness = 0.76
	for x in [-2.4, 2.4]:
		var pilar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.9, 4.2, 1.0)
		pilar.mesh = box
		pilar.material_override = pedra
		pilar.position = Vector3(x, 2.1, 112)
		add_child(pilar)
	var lintel := MeshInstance3D.new()
	var arco := BoxMesh.new()
	arco.size = Vector3(5.7, 0.8, 1.0)
	lintel.mesh = arco
	lintel.material_override = pedra
	lintel.position = Vector3(0, 4.0, 112)
	add_child(lintel)
	# Use a restrained emissive ring and translucent core so the landmark stays readable.
	var portal_luz := MeshInstance3D.new()
	var aro := TorusMesh.new()
	aro.inner_radius = 1.28
	aro.outer_radius = 1.62
	aro.rings = 48
	aro.ring_segments = 16
	portal_luz.mesh = aro
	var brilho := StandardMaterial3D.new()
	brilho.albedo_color = Color("2a8fa8")
	brilho.emission_enabled = true
	brilho.emission = Color("32b9cf")
	brilho.emission_energy_multiplier = 0.75
	brilho.roughness = 0.35
	portal_luz.material_override = brilho
	portal_luz.rotation_degrees.x = 90.0
	portal_luz.position = Vector3(0, 2.05, 111.45)
	add_child(portal_luz)
	var nucleo := MeshInstance3D.new()
	var plano := QuadMesh.new()
	plano.size = Vector2(2.55, 2.55)
	nucleo.mesh = plano
	var nucleo_mat := StandardMaterial3D.new()
	nucleo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nucleo_mat.albedo_color = Color(0.12, 0.62, 0.72, 0.24)
	nucleo_mat.emission_enabled = true
	nucleo_mat.emission = Color("1b6f83")
	nucleo_mat.emission_energy_multiplier = 0.35
	nucleo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nucleo.material_override = nucleo_mat
	nucleo.position = Vector3(0, 2.05, 111.39)
	add_child(nucleo)
	var luz := OmniLight3D.new()
	luz.light_color = Color("57c7dc")
	luz.light_energy = 1.5
	luz.omni_range = 9.0
	luz.position = Vector3(0, 2.0, 111.2)
	add_child(luz)

func _voltar_vila(body: Node3D) -> void:
	if body is Heroi and not body.morto:
		GameState.hp_atual = body.hp
		GameState.posicao_salva = Vector3.ZERO
		GameState.veio_da_floresta = true
		SaveManager.salvar()
		get_tree().call_deferred("change_scene_to_file", "res://scenes/vila.tscn")

# -------------------------------------------------------------------- laço

## Teto de inimigos vivos.
##
## MEDIDO em 2026-08-28, no fluxo real com `HERO_PERF=1`: **23 dos 25 quadros
## lentos aconteciam SEM gerar chunk**, com 56 chunks e **149 inimigos** na cena.
## Não era carga fria — era acúmulo.
##
## A causa é geométrica: `RAIO_CHUNKS = 3` carrega um quadrado 7×7 (49 chunks),
## mas o descarte só age além de `RAIO_DESCARTE = 4`, ou seja um 9×9 (81). Sobra
## uma faixa de 32 chunks que ninguém precisa e que continua custando quadro.
##
## Apertar o raio sozinho faria o mundo sumir cedo demais na vista. O teto é por
## INIMIGO, que é o que a medição mostrou custar de forma linear: 81 deles davam
## 57 ms por quadro; 110, 111 ms.
const LIMITE_INIMIGOS := 90

## ⚠️ HIPÓTESE ANTERIOR REFUTADA: eu escrevi que os quadros lentos restantes
## eram custo da bateria de teste. Marquei captura, save e troca de cena, e
## **22 de 22 picos saíram com `bateria=-`** — nenhum coincidia. É o jogo.
##
## Hipótese nova, e esta função é a suspeita: ela rodava TODO quadro, fazendo
## `get_nodes_in_group` mais um `sort_custom` sobre ~91 inimigos, e liberando
## vários de uma vez — e cada `queue_free` obriga o servidor de física a
## desmontar corpo e colisão.
var _t_limite := 0.0
const PERIODO_LIMITE := 0.5
## MEDIDO: com 3 por vez e período de 0,5 s a lotação subiu para 126, acima do
## teto de 90 — o descarte não acompanhava a geração. 12 por vez segura o teto
## sem liberar tudo no mesmo quadro.
const LIBERTA_POR_VEZ := 12

func _limitar_inimigos(delta: float) -> void:
	# Contar e ordenar 91 nós a 100 quadros por segundo é trabalho jogado fora:
	# a lotação muda devagar.
	_t_limite += delta
	if _t_limite < PERIODO_LIMITE:
		return
	_t_limite = 0.0
	var vivos := get_tree().get_nodes_in_group("inimigos")
	# Varredura única de despertar: quem voltou para perto volta a processar.
	# Um temporizador por inimigo custava mais que a varredura que já acontece.
	if heroi != null:
		for e in vivos:
			if not is_instance_valid(e) or e.morto or e.is_physics_processing():
				continue
			if heroi.global_position.distance_to(e.global_position) <= Inimigo.DIST_DORMIR:
				e.set_physics_process(true)
	if vivos.size() <= LIMITE_INIMIGOS or heroi == null:
		return
	# Some com os MAIS DISTANTES: o que está perto é o que o jogador vê e caça.
	var ordenados := vivos.duplicate()
	ordenados.sort_custom(func(a, b):
		if not is_instance_valid(a):
			return false
		if not is_instance_valid(b):
			return true
		return heroi.global_position.distance_squared_to(a.global_position) \
			> heroi.global_position.distance_squared_to(b.global_position))
	# No máximo alguns por vez: liberar trinta de uma vez faz o servidor de
	# física desmontar trinta corpos no mesmo quadro, que é o pico que eu estava
	# tentando remover.
	var sobra: int = mini(ordenados.size() - LIMITE_INIMIGOS, LIBERTA_POR_VEZ)
	for i in sobra:
		var e = ordenados[i]
		if not is_instance_valid(e) or e.morto:
			continue
		# Chefe nunca é descartado por lotação: ele é o motivo de o jogador
		# estar ali, e sumir com ele seria um defeito, não uma otimização.
		if bool(e.config.get("chefe", false)):
			continue
		e.queue_free()

## Esvazia a fila de criação dentro de um orçamento de tempo por quadro.
##
## O orçamento é em MILISSEGUNDOS, não em "N por quadro": criar um dragão e
## criar um rato não custam a mesma coisa, e contar unidades deixaria o pico
## passar de novo. Pelo menos um item sai por quadro, senão uma peça mais cara
## que o orçamento nunca entraria.
func _esvaziar_fila_spawn() -> void:
	if _fila_spawn.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	var feitos := 0
	while not _fila_spawn.is_empty():
		var item: Dictionary = _fila_spawn.pop_front()
		var pai = item.get("pai")
		# O chunk pode ter sido descarregado enquanto o item esperava na fila.
		if not is_instance_valid(pai) or not pai.is_inside_tree():
			continue
		var t_item := Time.get_ticks_usec() if _perf() else 0
		match str(item["tipo"]):
			"inimigo":
				_inimigo(pai, item["pos"], str(item["variante"]))
			"arvore":
				_criar_arvore_colhivel(item)
		if _perf():
			_marcar("spawn_%s_%s" % [str(item["tipo"]),
				str(item.get("variante", item.get("especie", "")))], t_item)
		feitos += 1
		if (Time.get_ticks_usec() - t0) / 1000.0 >= ORCAMENTO_SPAWN_MS and feitos > 0:
			break

func _criar_arvore_colhivel(item: Dictionary) -> void:
	var pai: Node3D = item["pai"]
	var especie := str(item["especie"])
	var no := Recurso.new()
	no.set_script(load("res://scripts/recurso.gd"))
	pai.add_child(no)
	no.global_position = item["pos"]
	var visual := CenarioLib.criar(especie, float(item["escala"]))
	if visual == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(item["chave"]))
		visual = VilaArte.arvore(rng, float(item["escala_proc"]))
	else:
		visual.rotation.y = float(item["giro"])
		VilaArte.colisao_tronco(visual, 0.34 * float(item["tronco"]),
			3.0 * float(item["tronco"]))
	no.add_child(visual)
	no.configurar("arvore_seca" if especie == "arvore_seca" else "arvore",
		visual, str(item["chave"]))

func _seguir_terreno() -> void:
	if _terreno == null or heroi == null:
		return
	# Ancorar na grade é o que impede o chão de "nadar": movendo livre, o ruído
	# do material desliza junto com o jogador e o mundo parece de borracha.
	_terreno.global_position.x = snappedf(heroi.global_position.x, PASSO_TERRENO)
	_terreno.global_position.z = snappedf(heroi.global_position.z, PASSO_TERRENO)

func _process(_delta: float) -> void:
	if heroi == null:
		return
	# Autópsia do quadro ruim: em vez de adivinhar de onde vem o pico, o quadro
	# lento se denuncia com o contexto do que estava acontecendo nele.
	if _perf():
		var dt := get_process_delta_time()
		if dt > 0.05:
			# Em vez de adivinhar de novo, pergunto ao motor onde o tempo foi.
			# `TIME_PROCESS` e `TIME_PHYSICS_PROCESS` são o script; o que sobra
			# do quadro é servidor de renderização, física interna ou alocação.
			var t_proc: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			var t_fis: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			var t_gpu: float = Performance.get_monitor(
				Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			# ⚠️ NÃO CONFIE em `TIME_PROCESS` como valor por quadro. Medido:
			# ele devolveu **756 ms num quadro de 122 ms** — maior que o próprio
			# quadro, o que é impossível. É um monitor suavizado/agregado, não
			# uma leitura instantânea.
			#
			# Isso derruba uma conclusão que EU tinha tirado dele ("o tempo está
			# no script, 37,8 ms"). A conclusão pode até estar certa, mas o
			# número que a sustentava não presta, e fica registrado assim.
			#
			# O que é confiável aqui: `dt`, a contagem de nós e a memória.
			var nos_agora: int = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
			var mem: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
			print("[pico] %.0f ms | proc=%.1f fis=%.1f | nos=%d (%+d) mem=%.1fMB | chunks=%d inim=%d | bateria=%s"
				% [dt * 1000.0, t_proc, t_fis,
				nos_agora, nos_agora - _nos_anterior, mem,
				chunks.size(), get_tree().get_nodes_in_group("inimigos").size(),
				DebugShots.ocupado if DebugShots.ocupado != "" else "-"])
		_nos_anterior = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		_gerados_quadro = 0
	_seguir_terreno()
	# Geração espera o aquecimento. Sem esta ordem os dois competem pelo mesmo
	# quadro e o resultado é pior que qualquer um dos dois sozinho — medido:
	# mínimo caiu de 7 para 5 e os picos foram de 2 para 8.
	if not AquecimentoFila.terminado:
		return
	_esvaziar_fila_spawn()
	var pc := chunk_de(heroi.global_position)
	for cx in range(pc.x - RAIO_CHUNKS, pc.x + RAIO_CHUNKS + 1):
		for cz in range(pc.y - RAIO_CHUNKS, pc.y + RAIO_CHUNKS + 1):
			var chave := Vector2i(cx, cz)
			if not chunks.has(chave) and not _na_fila.has(chave):
				_na_fila[chave] = true
				_fila.append(chave)
	# Orçamento por quadro: gerar tudo de uma vez causava tranco visível.
	var feitos := 0
	while feitos < CHUNKS_POR_QUADRO and _fila.size() > 0:
		var chave: Vector2i = _fila.pop_front()
		_na_fila.erase(chave)
		if not chunks.has(chave):
			_gerar_chunk(chave)
			feitos += 1
	for chave in chunks.keys():
		if absi(chave.x - pc.x) > RAIO_DESCARTE or absi(chave.y - pc.y) > RAIO_DESCARTE:
			chunks[chave].queue_free()
			chunks.erase(chave)
	_limitar_inimigos(_delta)
	_atualizar_bioma(pc)

static func chunk_de(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / CHUNK), floori(pos.z / CHUNK))

func _atualizar_bioma(c: Vector2i) -> void:
	var novo := Biomas.de_chunk(c, CHUNK, GameState.seed_mundo)
	if novo == bioma_atual:
		return
	bioma_atual = novo
	var d := Biomas.dados(novo)
	if ceu:
		ceu.environment.fog_light_color = d["nevoa"]
	var terreno := get_node_or_null("Terreno") as MeshInstance3D
	if terreno and terreno.material_override is ShaderMaterial:
		var m := terreno.material_override as ShaderMaterial
		m.set_shader_parameter("color_a", d["grama"][0])
		m.set_shader_parameter("color_b", d["grama"][1])
	EventBus.toast.emit(Biomas.nome_bonito(novo), Color("f0e6c8"))
	Exploracao.registrar_ponto("bioma_%s" % novo, Biomas.nome_bonito(novo),
		"floresta", Vector3(c.x * CHUNK, 0, c.y * CHUNK), "marco", true)

func _ao_horda_chegar(_id: int, _alvo: String) -> void:
	EventBus.toast.emit("Uma horda deixou a floresta.", Color("ff8a3c"))

# ------------------------------------------------------------- geração

func _rng_chunk(c: Vector2i) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.seed_mundo, MundoPersistente.VERSAO_GERADOR, c.x, c.y])
	return rng

## Custo por fase da geração de chunk. `HERO_PERF=1` liga o registro; sem a
## chave não custa nada além de um `if`.
static var perf_chunk := {}
static var _perf_ligado := -1

static func _perf() -> bool:
	if _perf_ligado < 0:
		_perf_ligado = 1 if OS.get_environment("HERO_PERF") == "1" else 0
	return _perf_ligado == 1

func _marcar(fase: String, t0: int) -> int:
	if not _perf():
		return 0
	var ms := Time.get_ticks_usec() - t0
	var d: Dictionary = perf_chunk.get(fase, {"total_us": 0, "pior_us": 0, "n": 0})
	d["total_us"] = int(d["total_us"]) + ms
	d["pior_us"] = maxi(int(d["pior_us"]), ms)
	d["n"] = int(d["n"]) + 1
	perf_chunk[fase] = d
	return Time.get_ticks_usec()

## Chaves de BISSECÇÃO. Depois de quatro hipóteses mortas, o método que sobra é
## desligar um subsistema por vez e contar os picos — diferença medida, sem
## precisar de instrumento novo. Nenhuma delas muda o jogo em uso normal.
## ⚠️ DEFEITO QUE EU MESMO INTRODUZI e corrigi no mesmo dia: a primeira versão
## chamava `OS.get_environment` a CADA chamada, e `cortado()` é consultado cinco
## vezes por chunk mais uma por inimigo. Ler ambiente é chamada de sistema; num
## laço de geração isso é custo puro para responder sempre a mesma coisa.
##
## Instrumento não pode cobrar pedágio do produto que ele mede.
static var _cortes := {}

static func cortado(nome: String) -> bool:
	if not _cortes.has(nome):
		_cortes[nome] = OS.get_environment("SEM_" + nome.to_upper()) == "1"
	return _cortes[nome]

func _gerar_chunk(c: Vector2i) -> void:
	_gerados_quadro += 1
	var _tp := Time.get_ticks_usec() if _perf() else 0
	var no := Node3D.new()
	no.name = "chunk_%d_%d" % [c.x, c.y]
	add_child(no)
	chunks[c] = no
	MundoPersistente.marcar_chunk("floresta", c)
	var centro := Vector3(c.x * CHUNK, 0, c.y * CHUNK)
	# clareira do portal fica limpa
	if Vector3(centro.x, 0, centro.z).distance_to(Vector3(0, 0, 116)) < CLAREIRA:
		return
	var rng := _rng_chunk(c)
	var bioma := Biomas.de_chunk(c, CHUNK, GameState.seed_mundo)
	var d := Biomas.dados(bioma)
	var ocupados: Array[Vector3] = []

	if not cortado("VEGETACAO"):
		_vegetacao(no, centro, d, rng, ocupados)
	_tp = _marcar("vegetacao", _tp)
	if not cortado("PEDRAS"):
		_pedras(no, centro, d, rng, ocupados)
	_tp = _marcar("pedras", _tp)

	var dist_vila := Vector2(centro.x, centro.z).length()
	for i in rng.randi_range(2, 3):
		var lista: Array = d["inimigos"]
		var variante: String = lista[rng.randi() % lista.size()]
		if dist_vila < 70.0:
			variante = "rato_guerreiro"
		var p := _posicao_livre(centro, rng, ocupados, 8.0)
		if not cortado("INIMIGOS"):
			_fila_spawn.append({"tipo": "inimigo", "pai": no, "pos": p,
			"variante": variante})
	_tp = _marcar("inimigos", _tp)

	if not cortado("COLHIVEIS"):
		_arvores_colhiveis(no, centro, c, d, rng, ocupados)
	_tp = _marcar("colhiveis", _tp)

	if rng.randf() < float(d["chance_bau"]):
		_bau(no, _posicao_livre(centro, rng, ocupados, 10.0), c)

	_acampamentos_do_mundo(no, c, centro)
	_tp = _marcar("acampamentos", _tp)
	# §19 LIGADO de volta em 2026-08-26 depois que a causa foi isolada: não era
	# custo, era **laço infinito** em `RedeMundo.dist_estrada` — um `continue`
	# dentro de um `while` pulava o incremento do contador.
	#
	# MEDIDO: o passo 6 do caso `rede_do_mundo` não terminava; agora fecha em
	# 155 ms, e o autoplay com a rede ligada fecha em 36 s.
	if not cortado("REDE"):
		_rede_do_chunk(no, c, centro)
	_tp = _marcar("rede", _tp)
	_boss(no, c, centro, dist_vila, rng)
	_tp = _marcar("boss", _tp)

# ------------------------------------------------------- rede do mundo (§19)

## Estrada, rio, ponte e assentamento deste chunk.
##
## Tudo vem de `RedeMundo`, que é função pura de (x, z, seed) — por isso a
## emenda entre chunks fecha mesmo carregando fora de ordem. A malha é uma
## grade amostrada: para cada célula, pergunta se ali é estrada ou água.
const REDE_CELULA := 2.5

func _rede_do_chunk(no: Node3D, c: Vector2i, centro: Vector3) -> void:
	var seed_m: int = GameState.seed_mundo
	var passos := int(CHUNK / REDE_CELULA)
	var estrada := _multimesh_placa(Color("8a7350"), passos * passos)
	var agua := _multimesh_placa(Color("2f6f8a"), passos * passos)
	var n_estrada := 0
	var n_agua := 0
	var ponte_em: Array[Vector3] = []
	for ix in passos:
		for iz in passos:
			var x: float = centro.x - CHUNK * 0.5 + (ix + 0.5) * REDE_CELULA
			var z: float = centro.z - CHUNK * 0.5 + (iz + 0.5) * REDE_CELULA
			var e_rio := RedeMundo.em_rio(x, z, seed_m)
			var e_estrada := RedeMundo.em_estrada(x, z, CHUNK, seed_m)
			if e_rio and e_estrada:
				# Cruzamento: vira ponte, não buraco. Um por cruzamento basta.
				if ponte_em.is_empty() or ponte_em[-1].distance_to(Vector3(x, 0, z)) > 8.0:
					ponte_em.append(Vector3(x, 0, z))
				continue
			if e_rio:
				agua.multimesh.set_instance_transform(n_agua,
					Transform3D(Basis.IDENTITY, Vector3(x, 0.03, z)))
				n_agua += 1
			elif e_estrada:
				estrada.multimesh.set_instance_transform(n_estrada,
					Transform3D(Basis.IDENTITY, Vector3(x, 0.05, z)))
				n_estrada += 1
	estrada.multimesh.visible_instance_count = n_estrada
	agua.multimesh.visible_instance_count = n_agua
	if n_estrada > 0:
		no.add_child(estrada)
	else:
		estrada.free()
	if n_agua > 0:
		no.add_child(agua)
	else:
		agua.free()
	for p in ponte_em:
		no.add_child(VilaArte.ponte(p, RedeMundo.LARGURA_RIO * 2.6))
	if RedeMundo.tem_assentamento(c, seed_m):
		_assentamento(no, c, seed_m)
	elif RedeMundo.tem_ruina(c, seed_m):
		_ruina(no, c, seed_m)

## Placa horizontal fina usada como célula de estrada e de água.
func _multimesh_placa(cor: Color, quantidade: int) -> MultiMeshInstance3D:
	var plano := BoxMesh.new()
	plano.size = Vector3(REDE_CELULA, 0.06, REDE_CELULA)
	var mi := _multimesh(plano, cor, quantidade)
	# A faixa é chão: não pode receber sombra própria nem projetar, senão o
	# terreno ganha xadrez escuro nas emendas.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Assentamento: três casas, uma placa com o nome e um baú. Pequeno de
## propósito — cidade grande longe da vila viraria concorrência com Carvalho.
func _assentamento(no: Node3D, c: Vector2i, seed_m: int) -> void:
	var centro := RedeMundo.centro_assentamento(c, CHUNK, seed_m)
	var nome := RedeMundo.nome_assentamento(c, seed_m)
	var raiz := Node3D.new()
	raiz.name = "assentamento_%s" % nome
	raiz.position = centro
	no.add_child(raiz)
	# `VilaArte.casa` recebe função, tamanho e um RNG — o RNG é semeado com a
	# coordenada do chunk para o povoado nascer igual toda vez.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(c.x, c.y)) ^ seed_m
	var funcoes := ["aldeao", "mercador", "pousada"]
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		var casa := VilaArte.casa(funcoes[i], 6.0, 5.0, rng)
		casa.position = Vector3(sin(a) * 9.0, 0, cos(a) * 9.0)
		casa.rotation.y = -a
		raiz.add_child(casa)
	raiz.add_child(VilaArte.placa(nome, Vector3(0, 1.4, 5.0)))
	raiz.add_child(VilaArte.lanterna(Vector3.ZERO))
	Exploracao.registrar_ponto("povoado_%d_%d" % [c.x, c.y], nome,
		"floresta", centro, "povoado")

## Ruína: a célula da treliça que não virou povoado. Paredes quebradas e um baú.
func _ruina(no: Node3D, c: Vector2i, seed_m: int) -> void:
	var centro := RedeMundo.centro_assentamento(c, CHUNK, seed_m)
	var raiz := Node3D.new()
	raiz.name = "ruina_%d_%d" % [c.x, c.y]
	raiz.position = centro
	no.add_child(raiz)
	for i in 5:
		var a := TAU * i / 5.0
		var alt: float = 1.2 + float((absi(c.x * 7 + c.y * 13 + i) % 5)) * 0.45
		var parede := VilaArte.caixa(Vector3(3.2, alt, 0.6),
			Vector3(sin(a) * 6.5, alt * 0.5, cos(a) * 6.5), VilaArte.COR_PEDRA)
		parede.rotation.y = -a
		raiz.add_child(parede)
	_bau(raiz, Vector3.ZERO, c)
	Exploracao.registrar_ponto("ruina_%d_%d" % [c.x, c.y], "Ruína antiga",
		"floresta", centro, "ruina")

## Vegetação em MultiMesh: um nó de tronco e um de copa por chunk.
func _vegetacao(no: Node3D, centro: Vector3, d: Dictionary,
		rng: RandomNumberGenerator, ocupados: Array[Vector3]) -> void:
	var faixa: Array = d["arvores"]
	var quantidade := int(rng.randi_range(int(faixa[0]), int(faixa[1])) * DENSIDADE)
	if quantidade <= 0:
		_tufos(no, centro, d, rng)
		return
	var escala := float(d["escala_arvore"])
	var troncos := _multimesh(_cilindro_mesh(0.22 * escala, 0.42 * escala, 3.2 * escala),
		d["tronco"], quantidade)
	var copas := _multimesh(_esfera_mesh(1.5 * escala), d["folha"][0], quantidade * 3)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	no.add_child(corpo)
	var ic := 0
	var postas := 0
	for i in quantidade:
		var p := _posicao_livre_ou_nada(centro, rng, ocupados, 4.0)
		if p == Vector3.INF:
			continue
		postas += 1
		var altura := 3.2 * escala * rng.randf_range(0.85, 1.2)
		troncos.multimesh.set_instance_transform(postas - 1, Transform3D(
			Basis().scaled(Vector3(1, altura / (3.2 * escala), 1))
				.rotated(Vector3.UP, rng.randf() * TAU),
			p + Vector3(0, altura * 0.5, 0)))
		for j in 3:
			var raio := rng.randf_range(0.75, 1.15)
			var deslocamento := Vector3(rng.randf_range(-0.8, 0.8), 0,
				rng.randf_range(-0.8, 0.8)) * escala
			var altura_copa: float = altura + (0.35 - j * 0.4) * escala
			copas.multimesh.set_instance_transform(ic, Transform3D(
				Basis().scaled(Vector3(raio, raio * 0.75, raio))
					.rotated(Vector3.UP, rng.randf() * TAU),
				p + deslocamento + Vector3(0, altura_copa, 0)))
			var mistura := rng.randf()
			copas.multimesh.set_instance_color(ic,
				(d["folha"][0] as Color).lerp(d["folha"][1], mistura))
			ic += 1
		var col := CollisionShape3D.new()
		var forma := CylinderShape3D.new()
		forma.radius = 0.42 * escala
		forma.height = altura
		col.shape = forma
		col.position = p + Vector3(0, altura * 0.5, 0)
		corpo.add_child(col)
	# Só o que foi realmente posto aparece: sem isto, as instâncias puladas
	# ficariam desenhadas na origem do chunk, empilhadas.
	troncos.multimesh.visible_instance_count = postas
	copas.multimesh.visible_instance_count = ic
	no.add_child(troncos)
	no.add_child(copas)
	_tufos(no, centro, d, rng)

## Tufos de grama em MultiMesh.
##
## DEFEITO CORRIGIDO em 2026-08-26 (`tests/provas/floresta/floresta_chao.png`):
## o tufo era um `QuadMesh` com `ALPHA_SCISSOR` e **sem textura** — sem nada
## para recortar, o recorte não recorta e o chão ficava coberto de quadrados
## verdes. Agora a lâmina é geometria de verdade: três triângulos afunilados,
## opacos, 3 triângulos por tufo. Não depende de textura nenhuma.
func _tufos(no: Node3D, centro: Vector3, d: Dictionary,
		rng: RandomNumberGenerator) -> void:
	var quantidade := int(int(d["tufos"]) * DENSIDADE)
	if quantidade <= 0:
		return
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = MultiMesh.new()
	mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mm.multimesh.use_colors = true
	mm.multimesh.mesh = _malha_tufo(d["folha"][1])
	mm.multimesh.instance_count = quantidade
	# LOD barato: o tufo some antes da árvore.
	mm.visibility_range_end = 42.0
	mm.visibility_range_end_margin = 8.0
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in quantidade:
		var p := centro + Vector3(rng.randf_range(-CHUNK / 2.0, CHUNK / 2.0), 0,
			rng.randf_range(-CHUNK / 2.0, CHUNK / 2.0))
		var e := rng.randf_range(0.75, 1.5)
		mm.multimesh.set_instance_transform(i, Transform3D(
			Basis().scaled(Vector3(e, e, e)).rotated(Vector3.UP, rng.randf() * TAU), p))
		mm.multimesh.set_instance_color(i,
			(d["folha"][0] as Color).lerp(d["folha"][1], rng.randf()))
	no.add_child(mm)

## Três lâminas afuniladas cruzadas, a partir do chão. Opaco, sem alpha.
static func _malha_tufo(cor: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a := TAU * i / 3.0
		var dir := Vector3(cos(a), 0.0, sin(a))
		var lado := dir.cross(Vector3.UP) * 0.055
		var topo := dir * 0.10 + Vector3(0.0, TUFO_ALTURA, 0.0)
		# frente e verso, para a lâmina aparecer dos dois lados
		for ordem in [[-lado, lado, topo], [lado, -lado, topo]]:
			for v in ordem:
				st.set_color(cor)
				st.add_vertex(v)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()

func _pedras(no: Node3D, centro: Vector3, d: Dictionary,
		rng: RandomNumberGenerator, ocupados: Array[Vector3]) -> void:
	var faixa: Array = d["pedras"]
	var quantidade := rng.randi_range(int(faixa[0]), int(faixa[1]))
	if quantidade <= 0:
		return
	if CenarioLib.tem("pedra"):
		# No máximo três pedras de arte por chunk: o bioma montanha pedia 14.
		for i in mini(quantidade, 3):
			var p := _posicao_livre(centro, rng, ocupados, 3.0)
			var pedra := CenarioLib.criar("pedra", rng.randf_range(0.7, 2.0))
			if pedra == null:
				break
			pedra.position = p
			pedra.rotation.y = rng.randf() * TAU
			no.add_child(pedra)
		return
	var mm := _multimesh(_esfera_mesh(0.8), Color("8a8f98"), quantidade)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	no.add_child(corpo)
	for i in quantidade:
		var p := _posicao_livre(centro, rng, ocupados, 3.0)
		var e := rng.randf_range(0.6, 1.8)
		mm.multimesh.set_instance_transform(i, Transform3D(
			Basis().scaled(Vector3(e, e * 0.7, e * rng.randf_range(0.8, 1.3)))
				.rotated(Vector3.UP, rng.randf() * TAU),
			p + Vector3(0, 0.4 * e, 0)))
		mm.multimesh.set_instance_color(i,
			Color("6b6660").lerp(Color("9aa0a6"), rng.randf()))
		var col := CollisionShape3D.new()
		var forma := SphereShape3D.new()
		forma.radius = 0.75 * e
		col.shape = forma
		col.position = p + Vector3(0, 0.4 * e, 0)
		corpo.add_child(col)
	no.add_child(mm)

## TENTATIVA DE OTIMIZAÇÃO REVERTIDA em 2026-08-28 — registro do que aconteceu,
## para ninguém tentar de novo do mesmo jeito.
##
## O quadro lento era sempre um quadro que gerava chunk, e nenhuma fase medida
## passava de 20 ms — o custo estava no que o chunk pedia ao servidor de
## renderização: `_multimesh()` cria malha nova e material novo a cada chamada.
##
## Compartilhar malha e material derrubou os quadros acima de 50 ms de **13 para
## 2**. Mas custou duas regressões visuais que só a captura pegou:
##
##   1. Sem o laço de cor por instância, o tronco fica **preto** — com
##      `use_colors` e `vertex_color_use_as_albedo`, instância nunca escrita
##      vale zero e multiplica o albedo.
##   2. Com `material_override` no lugar de `surface_set_material`, a floresta
##      ficou **28 a 35 % mais escura** (brilho médio 107 -> 69,6 no plano alto),
##      com a hora do mundo FIXA em 11 h nas duas capturas. Tentei corrigir
##      cacheando o par (malha, material) e o chão foi de 71,5 para **27,9** —
##      pior ainda.
##
## Duas tentativas, duas pioras. O engasgo de carregamento é menos grave que uma
## floresta escura, então o comportamento provado volta. Quem for tentar de novo:
## meça o **brilho médio da captura**, não só o FPS.
func _multimesh(mesh: Mesh, cor: Color, quantidade: int) -> MultiMeshInstance3D:
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = MultiMesh.new()
	mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mm.multimesh.use_colors = true
	mm.multimesh.mesh = mesh
	mm.multimesh.instance_count = maxi(quantidade, 1)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.92
	mat.vertex_color_use_as_albedo = true
	mesh.surface_set_material(0, mat)
	for i in mm.multimesh.instance_count:
		mm.multimesh.set_instance_color(i, Color.WHITE)
	return mm

## Malha por (forma, dimensões), compartilhada entre chunks.

func _cilindro_mesh(topo: float, base: float, altura: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = topo
	c.bottom_radius = base
	c.height = altura
	c.radial_segments = 7
	c.rings = 1
	return c

func _esfera_mesh(raio: float) -> SphereMesh:
	var e := SphereMesh.new()
	e.radius = raio
	e.height = raio * 1.7
	e.radial_segments = 8
	e.rings = 5
	return e

## Evita nascer dentro de outra coisa: tenta até achar folga.
## Chave única da rede em obra. Uma só leitura, num lugar só: espalhar
## `OS.get_environment` pelo laço de geração custa caro e some fácil.
static var _rede_flag := -1

func _rede_ligada() -> bool:
	# A rede voltou a ser padrão; a chave só serve para desligar num teste de
	# comparação. Sem chave = ligada.
	if _rede_flag < 0:
		_rede_flag = 0 if OS.get_environment("HERO_REDE") == "0" else 1
	return _rede_flag == 1

func _posicao_livre(centro: Vector3, rng: RandomNumberGenerator,
		ocupados: Array[Vector3], margem: float) -> Vector3:
	for tentativa in 12:
		var p := centro + Vector3(
			rng.randf_range(-CHUNK / 2.0 + margem, CHUNK / 2.0 - margem), 0,
			rng.randf_range(-CHUNK / 2.0 + margem, CHUNK / 2.0 - margem))
		var livre := true
		for o in ocupados:
			if o.distance_to(p) < 2.4:
				livre = false
				break
		# §19: "prevenção de spawn dentro de objeto" vale também para água e
		# faixa de estrada. Inimigo dentro do rio ou em cima da estrada quebra
		# tanto a leitura do caminho quanto a navegação.
		if livre and _rede_ligada() \
				and not RedeMundo.lugar_bom(p.x, p.z, CHUNK, GameState.seed_mundo):
			livre = false
		if livre:
			ocupados.append(p)
			return p
	# DEFEITO MEDIDO em `tests/provas/floresta/floresta_alto.png`: o fallback
	# antigo sorteava um ponto qualquer e **ignorava a checagem**, então quando a
	# estrada cortava o chunk as 12 tentativas falhavam e a árvore ia parar em
	# cima do asfalto. O fallback agora procura em espiral e só desiste depois.
	if _rede_ligada():
		for anel in range(1, 6):
			for i in 8:
				var a2 := TAU * i / 8.0
				var p2 := centro + Vector3(sin(a2), 0, cos(a2)) * (anel * 3.0 + margem)
				if RedeMundo.lugar_bom(p2.x, p2.z, CHUNK, GameState.seed_mundo):
					ocupados.append(p2)
					return p2
	# Último recurso: devolve um ponto VÁLIDO mesmo que sobre a estrada.
	#
	# ⚠️ DEFEITO MEDIDO: a versão anterior devolvia `Vector3.INF` para "não achei",
	# e os chamadores que não tratavam isso (pedra, baú, inimigo) criavam
	# `StaticBody3D` em coordenada infinita. O jogo não dava erro — **travava**,
	# e a captura da floresta não terminava em 400 s. Sentinela numérica só vale
	# quando TODO chamador a trata; aqui a saída segura é preferir um ponto feio
	# a um ponto impossível.
	var ultimo := centro + Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8))
	ocupados.append(ultimo)
	return ultimo

## Igual à anterior, mas devolve `Vector3.INF` quando não há lugar bom. Só a
## vegetação usa: árvore a menos não faz falta, corpo de física em coordenada
## inválida faz.
func _posicao_livre_ou_nada(centro: Vector3, rng: RandomNumberGenerator,
		ocupados: Array[Vector3], margem: float) -> Vector3:
	for tentativa in 10:
		var p := centro + Vector3(
			rng.randf_range(-CHUNK / 2.0 + margem, CHUNK / 2.0 - margem), 0,
			rng.randf_range(-CHUNK / 2.0 + margem, CHUNK / 2.0 - margem))
		var livre := true
		for o in ocupados:
			if o.distance_to(p) < 2.4:
				livre = false
				break
		if livre and (not _rede_ligada()
				or RedeMundo.lugar_bom(p.x, p.z, CHUNK, GameState.seed_mundo)):
			ocupados.append(p)
			return p
	return Vector3.INF

# --------------------------------------------------------- conteúdo do chunk

func _inimigo(pai: Node3D, pos: Vector3, variante: String) -> void:
	var e := Inimigo.new()
	e.set_script(load("res://scripts/inimigo.gd"))
	e.set("variante", variante)
	pai.add_child(e)
	e.position = pos

## Árvores de verdade (nó, não MultiMesh) que o jogador pode derrubar.
func _arvores_colhiveis(pai: Node3D, centro: Vector3, c: Vector2i,
		d: Dictionary, rng: RandomNumberGenerator, ocupados: Array[Vector3]) -> void:
	var escala := float(d["escala_arvore"])
	for i in ARVORES_COLHIVEIS:
		var chave := "arv_%d_%d_%d" % [c.x, c.y, i]
		var p := _posicao_livre(centro, rng, ocupados, 6.0)
		# Três espécies geradas no Neural4D dão variedade sem custo de código.
		var sorteio := rng.randf()
		var especie := "arvore"
		if sorteio < 0.22:
			especie = "arvore_seca"
		elif sorteio < 0.45:
			especie = "arvore_jovem"
		# O sorteio acontece AGORA, com o `rng` do chunk, e o resultado viaja na
		# fila. Sortear depois quebraria o determinismo: a mesma semente daria
		# árvores diferentes conforme a ordem em que a fila fosse esvaziada.
		_fila_spawn.append({"tipo": "arvore", "pai": pai, "pos": p,
			"especie": especie, "chave": chave,
			"escala": escala * rng.randf_range(0.95, 1.25),
			"escala_proc": escala * rng.randf_range(1.05, 1.35),
			"giro": rng.randf() * TAU, "tronco": escala})
	# uma moita de resina por chunk
	var moita := Recurso.new()
	moita.set_script(load("res://scripts/recurso.gd"))
	pai.add_child(moita)
	moita.global_position = _posicao_livre(centro, rng, ocupados, 5.0)
	var visual_moita := VilaArte.arbusto(Vector3.ZERO, rng)
	moita.add_child(visual_moita)
	moita.configurar("resina", visual_moita, "res_%d_%d" % [c.x, c.y])

func _bau(pai: Node3D, pos: Vector3, c: Vector2i) -> void:
	var chave := "bau_%d_%d" % [c.x, c.y]
	if MundoPersistente.bau_aberto(chave):
		return   # já foi aberto: não renasce
	var b := load("res://scripts/bau.gd")
	var no := Area3D.new()
	no.set_script(b)
	pai.add_child(no)
	no.position = pos
	no.set("chave_persistente", chave)

## Acampamentos vêm do mundo vivo, não de sorteio local: eles evoluem e podem
## já ter sido destruídos numa sessão anterior.
func _acampamentos_do_mundo(pai: Node3D, c: Vector2i, centro: Vector3) -> void:
	for a in MundoPersistente.acampamentos_ativos():
		var pos: Array = a.get("pos", [0.0, 0.0])
		var mundo := Vector3(float(pos[0]), 0.0, float(pos[1]))
		if chunk_de(mundo) != c:
			continue
		Exploracao.registrar_ponto("acamp_%s" % str(a["chave"]),
			"Acampamento nível %d" % int(a["nivel"]), "floresta", mundo, "dungeon", false)
		_estrutura_acampamento(pai, mundo, int(a["nivel"]))
		var rng := _rng_chunk(c)
		var populacao: int = mini(int(a["populacao"]), 8)
		for i in populacao:
			var variante: String = ["goblin", "orc", "demi_humano"][rng.randi() % 3]
			if int(a["nivel"]) >= 3:
				variante = "cavaleiro_trevas" if rng.randf() < 0.4 else variante
			var e := Inimigo.new()
			e.set_script(load("res://scripts/inimigo.gd"))
			e.set("variante", variante)
			pai.add_child(e)
			e.position = mundo + Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6))
			e.set_meta("acampamento", str(a["chave"]))

func _estrutura_acampamento(pai: Node3D, pos: Vector3, nivel: int) -> void:
	var raiz := Node3D.new()
	raiz.position = pos
	pai.add_child(raiz)
	# fogueira
	raiz.add_child(VilaArte.cilindro(1.2, 1.4, 0.2, Vector3(0, 0.1, 0),
		Color("4a4640"), 10))
	var fogo := VilaArte.caixa(Vector3(0.7, 0.8, 0.7), Vector3(0, 0.6, 0),
		Color("ff8438"))
	fogo.material_override = VilaArte.mat_luz(Color("ff7a2a"), 3.0)
	raiz.add_child(fogo)
	var luz := OmniLight3D.new()
	luz.light_color = Color("ff8438")
	luz.light_energy = 2.4
	luz.omni_range = 12.0
	luz.position = Vector3(0, 1.4, 0)
	raiz.add_child(luz)
	# tendas por nível
	for i in mini(nivel + 1, 5):
		var a := TAU * i / float(mini(nivel + 1, 5))
		var p := Vector3(cos(a) * 4.5, 0, sin(a) * 4.5)
		var tenda := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		prisma.size = Vector3(2.6, 1.9, 2.6)
		tenda.mesh = prisma
		tenda.material_override = VilaArte.mat(Color("5a4a33"))
		tenda.position = p + Vector3(0, 0.95, 0)
		tenda.rotation.y = -a
		raiz.add_child(tenda)
	# estacas do perímetro
	for i in 8:
		var a := TAU * i / 8.0 + 0.4
		raiz.add_child(VilaArte.caixa(Vector3(0.18, 2.0, 0.18),
			Vector3(cos(a) * 8.0, 1.0, sin(a) * 8.0), Color("3b2a22")))

func _boss(pai: Node3D, c: Vector2i, centro: Vector3, dist_vila: float,
		rng: RandomNumberGenerator) -> void:
	if dist_vila < 280.0 or MundoPersistente.boss_derrotado("vharkul", "floresta"):
		return
	if GameState.boss_derrotado or rng.randf() >= 0.18:
		return
	var arena := centro
	Exploracao.registrar_ponto("covil_vharkul", "Covil de Vharkul", "floresta",
		arena, "dungeon", false)
	_arena_boss(pai, arena)
	var e := Inimigo.new()
	e.set_script(load("res://scripts/inimigo.gd"))
	e.set("variante", "vharkul")
	pai.add_child(e)
	e.position = arena
	e.set_meta("chefe_regional", true)
	# §29: apresentação com câmera controlada. O nó vive no chunk, então some
	# junto com o chefe quando o chunk descarrega — sem sobra de câmera órfã.
	var intro := BossIntro.new()
	intro.set_script(load("res://scripts/boss_intro.gd"))
	intro.chefe = e
	intro.nome_chefe = "VHARKUL"
	intro.chave = "intro_vharkul"
	pai.add_child(intro)

## Arena autoral do chefe: círculo de obeliscos, chão queimado e luz própria.
func _arena_boss(pai: Node3D, centro: Vector3) -> void:
	var raiz := Node3D.new()
	raiz.position = centro
	pai.add_child(raiz)
	var chao := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 15.0
	disco.bottom_radius = 15.0
	disco.height = 0.12
	disco.radial_segments = 40
	chao.mesh = disco
	chao.material_override = VilaArte.mat(Color("2c211f"), 0.98)
	chao.position.y = 0.06
	raiz.add_child(chao)
	for i in 10:
		var a := TAU * i / 10.0
		var p := Vector3(cos(a) * 14.0, 0, sin(a) * 14.0)
		var obelisco := VilaArte.caixa(Vector3(1.3, 6.5, 1.3), p + Vector3(0, 3.25, 0),
			Color("3a3138"))
		obelisco.rotation.y = -a
		raiz.add_child(obelisco)
		var topo := VilaArte.caixa(Vector3(0.7, 0.7, 0.7), p + Vector3(0, 6.9, 0),
			Color("b23a34"))
		topo.material_override = VilaArte.mat_luz(Color("d8452f"), 2.6)
		raiz.add_child(topo)
		var corpo := StaticBody3D.new()
		corpo.collision_layer = 1
		var col := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = Vector3(1.3, 6.5, 1.3)
		col.shape = forma
		col.position = p + Vector3(0, 3.25, 0)
		corpo.add_child(col)
		raiz.add_child(corpo)
	var luz := OmniLight3D.new()
	luz.light_color = Color("b23a34")
	luz.light_energy = 2.0
	luz.omni_range = 26.0
	luz.position = Vector3(0, 6.0, 0)
	raiz.add_child(luz)
