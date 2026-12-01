class_name Inimigo
extends CharacterBody3D
## Inimigo genérico: 1 modelo base + config de variante (recolor/escala/stats).
##
## A IA tem percepção real (cone de visão + audição + linha de visada),
## investigação, perda de alvo, separação entre inimigos, telegrafo legível,
## atordoamento por poise e retorno ao território.

enum E { OCIOSO, PATRULHA, ALERTA, PERSEGUIR, ATAQUE, RECUAR, ATORDOADO, RETORNAR, MORTE }

const GRAVIDADE := 20.0
const SEPARACAO_RAIO := 1.9
const SEPARACAO_FORCA := 4.5
const PERDA_DE_VISADA := 2.5     ## segundos sem ver o alvo antes de investigar
## Simulação distante: além disso o inimigo continua existindo e decidindo, mas
## para de animar e de gastar raycast todo quadro. Medido em 2026-08-26: 24
## inimigos animados custavam 5,1 M de triângulos e derrubavam o FPS a 27.
## Três distâncias diferentes, e a confusão entre elas já causou os dois
## defeitos opostos desta semana.
##
## 1º defeito (Pai, 26/08): "não consigo ver monstro". Corte de visibilidade em
##    90 m com o monstro mais próximo a 70,6 m — ele desbotava antes de aparecer.
##    Subi tudo junto: animação 70, simulação 110, visibilidade 155.
##
## 2º defeito (Pai, 28/08): "muito lagado no lugar dos monstros". A autópsia de
##    quadro mostrou custo **linear no número de inimigos vivos**:
##      81 inimigos →  57 ms/quadro
##     110 inimigos → 111 ms/quadro
##    Ou seja eu troquei um defeito pelo outro: simular 110 monstros de uma vez.
##
## A lição é que VER e SIMULAR são coisas diferentes e não devem andar juntas.
## O monstro aparece de longe (155 m), anima de perto (40 m), pensa a média
## distância (60 m) e dorme de vez além de 130 m.
const DIST_ANIMACAO := 40.0
const DIST_SIMULACAO_RALA := 60.0
const DIST_DORMIR := 130.0
const PERIODO_RALO := 0.5        ## segundos entre decisões quando está longe
const TEMPO_INVESTIGANDO := 3.5
const CLIPS_HUMANOIDE: PackedStringArray = [
	"Roll", "Backflip", "Hit_Chest", "Hit_Head", "Hit_Knockback",
	"Sword_Attack", "Sword_Regular_B", "Sword_Block", "Death_A",
	"Victory", "Sprint", "Walk_Backwards",
]
## Osso que só existe no template Humano do Mesh2Motion. Detectar humanoide por
## clipe falhava: o rato rigado tem esqueleto humano mas nenhum clipe de espada.
const OSSO_HUMANO := "hand_r"
const CLIPS_PROPRIOS_HUMANOIDE: PackedStringArray = [
	"Idle_A", "Walk", "Jog", "Sword_Attack", "Hit_Knockback", "Death_A",
]
const CLIPS_PROPRIOS_CRIATURA: PackedStringArray = [
	"Idle", "Walk", "Fly_Flap", "Fly_Glide", "Rest_Pose",
]

var config: Dictionary = {}
var variante: String = "rato_guerreiro"
var hp: float = 30.0
var hp_max: float = 30.0
var morto := false
var escala_visual := 1.0
var animation_player: AnimationPlayer
var anim: AnimMaquina

var _estado: int = E.OCIOSO
var _t_estado := 0.0
var _dur_estado := 0.0
var _lar: Vector3
var _alvo_patrulha: Vector3
var _ultima_posicao_conhecida := Vector3.ZERO
var _sem_visada := 0.0
var _cd_ataque := 0.0
var _poise := 0.0
## Fase de combate do chefe. §29 do documento do Pai: um chefe que luta igual
## do começo ao fim é um saco de HP. A fase muda o ritmo, o dano e a leitura
## visual — e o jogador precisa VER a virada, não descobrir pela barra.
var _fase := 1
var _rugido := 0.0
var _luz_chefe: OmniLight3D
var _golpe_aplicado := false
var _modelo: Node3D
var _barra: HpBar3D
var _aviso: MeshInstance3D
var _material_base: Array = []
var _flash := 0.0
var _humanoide := false
var _t_ralo := 0.0
var _longe := false
var _altura_modelo := 1.8
var _acessorios := 0

func configurar(nome_variante: String) -> void:
	variante = nome_variante
	config = EnemyDB.get_config(nome_variante)

func _ready() -> void:
	add_to_group("inimigos")
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 0.4
	if config.is_empty():
		configurar(variante)
	hp_max = float(config["hp"]) * _mult_distancia()
	hp = hp_max
	escala_visual = float(config["escala"])
	var col := CollisionShape3D.new()
	var caps := CapsuleShape3D.new()
	var altura_corpo: float = float(config.get("altura", 1.8)) * escala_visual
	caps.radius = maxf(0.22 * altura_corpo, 0.25)
	caps.height = maxf(altura_corpo * 0.9, caps.radius * 2.0 + 0.05)
	col.shape = caps
	col.position = Vector3(0, caps.height * 0.5, 0)
	add_child(col)
	var _tc := Time.get_ticks_usec()
	# BISSECÇÃO: `SEM_FISICA_INIMIGO=1` tira o inimigo das camadas de colisão.
	# Separa "custo do corpo no servidor de física" de "custo da árvore de
	# animação e do script".
	if Floresta.cortado("fisica_inimigo"):
		collision_layer = 0
		collision_mask = 0
	# BISSECÇÃO: `SEM_ANIM_INIMIGO=1` não monta a AnimationTree.
	_construir_modelo()
	Inimigo.perf["modelo"] = maxi(int(Inimigo.perf.get("modelo", 0)),
		Time.get_ticks_usec() - _tc)
	_barra = HpBar3D.new()
	if bool(config.get("chefe", false)):
		_barra.largura = 2.2
		_barra.titulo = "VHARKUL" if variante == "vharkul" else "CHEFE"
	# Barra e aviso saem da altura REAL do modelo, não de um palpite em escala.
	_altura_modelo = float(config.get("altura", 1.8))
	_barra.position = Vector3(0, (_altura_modelo + 0.35) * escala_visual, 0)
	# Barra cheia em cima de todo bicho polui a tela; aparece ao levar dano.
	_barra.visible = bool(config.get("chefe", false))
	add_child(_barra)
	_construir_aviso()
	_lar = global_position
	_alvo_patrulha = global_position
	if bool(config.get("chefe", false)):
		EventBus.boss_ativo.emit(str(_barra.titulo), hp, hp_max)

func _mult_distancia() -> float:
	var d := global_position.distance_to(Vector3.ZERO)
	return 1.0 + minf(floorf(d / 50.0) * 0.05, 1.0)

# ------------------------------------------------------------- construção

func _construir_modelo() -> void:
	_modelo = Node3D.new()
	add_child(_modelo)
	var base := str(config["base"])
	var glb_base := "res://assets/modelos/%s/%s.glb" % [base, base]
	var glb_rigged := "res://assets/modelos/%s/%s_rigged.glb" % [base, base]
	var rigged := ResourceLoader.exists(glb_rigged)
	var glb := glb_rigged if rigged else glb_base
	var m: Node3D
	var altura_alvo := float(config.get("altura", 1.8))
	if ResourceLoader.exists(glb):
		# Normaliza SEMPRE. O ramo sem rig pulava isto: o rato entrava com a
		# escala crua do Meshy e ficava com os pés em y = -0,95, ou seja
		# enterrado (medido em `tests/inventario_inimigos.json`).
		var _t1 := Time.get_ticks_usec()
		m = ModelLib.carregar(glb, altura_alvo)
		_modelo.add_child(m)
		Inimigo.perf["carregar"] = maxi(int(Inimigo.perf.get("carregar", 0)),
			Time.get_ticks_usec() - _t1)
		_t1 = Time.get_ticks_usec()
		if rigged and not Floresta.cortado("anim_inimigo"):
			# The promoted Mesh2Motion exports are already Y-up in Godot.
			animation_player = m.find_child("AnimationPlayer", true, false) as AnimationPlayer
			_configurar_animacoes()
		Inimigo.perf["anim_total"] = maxi(int(Inimigo.perf.get("anim_total", 0)),
			Time.get_ticks_usec() - _t1)
		_t1 = Time.get_ticks_usec()
		_recolorar(m, config["cor"])
		Inimigo.perf["recolorar"] = maxi(int(Inimigo.perf.get("recolorar", 0)),
			Time.get_ticks_usec() - _t1)
		_t1 = Time.get_ticks_usec()
		# Acessório entra DEPOIS do recolor, para não ser tingido junto, e por
		# osso — é a separação de peças que o Meshy não entrega na malha.
		_acessorios = AcessorioLib.equipar(_modelo, variante)
		_afinar_lod(m)
		_adicionar_luz_boss()
		Inimigo.perf["lod_acess"] = maxi(int(Inimigo.perf.get("lod_acess", 0)),
			Time.get_ticks_usec() - _t1)
	else:
		_placeholder()
	_modelo.scale = Vector3.ONE * escala_visual

## O import já gera LOD de malha; aqui a troca acontece mais cedo para inimigo
## comum. Medido em 2026-08-26: 24 inimigos somavam 5,0 M de triângulos e a
## cena virava limitada por GPU (27,8 ms de 32,2 ms por quadro).
func _afinar_lod(raiz: Node) -> void:
	var chefe: bool = bool(config.get("chefe", false))
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var g := mi as GeometryInstance3D
		g.lod_bias = 1.0 if chefe else 0.45
		g.visibility_range_end = 0.0 if chefe else 155.0
		g.visibility_range_end_margin = 12.0
		# FADE_SELF força transparência e brigava com o material recolorido por
		# instância; o corte seco é mais barato e não distorce a cor.
		g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

func _adicionar_luz_boss() -> void:
	if variante != "vharkul":
		return
	var luz := OmniLight3D.new()
	luz.name = "VharkulRimLight"
	luz.light_color = Color("75bde8")
	luz.light_energy = 2.2
	luz.omni_range = 7.0
	luz.shadow_enabled = true
	luz.position = Vector3(0, 1.8, 1.2)
	_modelo.add_child(luz)
	_luz_chefe = luz

## Onde o tempo vai na criação do inimigo. Só medição; sem chave não custa nada.
static var perf := {}

func _configurar_animacoes() -> void:
	if animation_player == null:
		return
	var _ta := Time.get_ticks_usec()
	var esqueleto := _modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	_humanoide = esqueleto != null and esqueleto.find_bone(OSSO_HUMANO) >= 0
	var chave_rig := str(config.get("base", "rato"))
	if _humanoide:
		# `adotar_proprios` pega o que o rig já traz; `injetar` completa o que
		# faltar da biblioteca. O rato rigado só tinha idle/walk/jog.
		AnimLib.preparar(animation_player, chave_rig,
			CLIPS_PROPRIOS_HUMANOIDE, CLIPS_HUMANOIDE)
		anim = AnimMaquina.construir(animation_player,
			[["Idle_A", 0.0], ["Walk", 1.6], ["Jog", 3.6]],
			AnimMaquina.ESTADOS_INIMIGO, chave_rig)
	else:
		AnimLib.preparar(animation_player, chave_rig,
			CLIPS_PROPRIOS_CRIATURA, PackedStringArray())
		var pontos := []
		if animation_player.has_animation("%s/Idle" % AnimLib.LIB):
			pontos.append(["Idle", 0.0])
		if animation_player.has_animation("%s/Walk" % AnimLib.LIB):
			pontos.append(["Walk", 2.6])
		anim = AnimMaquina.construir(animation_player, pontos,
			AnimMaquina.ESTADOS_CRIATURA, chave_rig)
	if anim == null:
		for nome in ["Idle_A", "Idle", "Rest_Pose"]:
			if animation_player.has_animation(nome):
				animation_player.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
				animation_player.play(nome)
				break

## Anel de alerta acima da cabeça: o telegrafo tem de ser lido sem áudio.
	Inimigo.perf["anim"] = maxi(int(Inimigo.perf.get("anim", 0)),
		Time.get_ticks_usec() - _ta)

func _construir_aviso() -> void:
	_aviso = MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.16
	toro.outer_radius = 0.26
	_aviso.mesh = toro
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ff5a3c")
	mat.emission_enabled = true
	mat.emission = Color("ff3a1c")
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_aviso.material_override = mat
	_aviso.position = Vector3(0, (_altura_modelo + 0.75) * escala_visual, 0)
	_aviso.visible = false
	add_child(_aviso)

func _placeholder() -> void:
	var mi := MeshInstance3D.new()
	var caps := CapsuleMesh.new()
	caps.radius = 0.32
	caps.height = 1.3
	mi.mesh = caps
	var mat := StandardMaterial3D.new()
	mat.albedo_color = config["cor"]
	mi.material_override = mat
	mi.position = Vector3(0, 0.8, 0)
	_modelo.add_child(mi)
	# "olhos" pra dar cara de inimigo
	var olhos := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.06
	esf.height = 0.12
	olhos.mesh = esf
	var omat := StandardMaterial3D.new()
	omat.albedo_color = Color("ff2222")
	omat.emission_enabled = true
	omat.emission = Color("ff2222")
	olhos.material_override = omat
	olhos.position = Vector3(-0.1, 1.35, -0.28)
	_modelo.add_child(olhos)
	var olhos2 := olhos.duplicate()
	olhos2.position.x = 0.1
	_modelo.add_child(olhos2)

func _recolorar(no: Node, cor: Color) -> void:
	if no is MeshInstance3D:
		var mi := no as MeshInstance3D
		for s in mi.get_surface_override_material_count():
			var mat = mi.get_active_material(s)
			if mat is BaseMaterial3D:
				var dup = mat.duplicate()
				dup.albedo_color = cor
				mi.set_surface_override_material(s, dup)
				_material_base.append(dup)
	for f in no.get_children():
		_recolorar(f, cor)

# ------------------------------------------------------------------- laço

func _physics_process(delta: float) -> void:
	if morto:
		return
	if not _atualizar_lod(delta):
		return
	_t_estado += delta
	_cd_ataque = maxf(_cd_ataque - delta, 0.0)
	_poise = maxf(_poise - delta * float(config.get("recuperacao_poise", 8.0)), 0.0)
	_atualizar_flash(delta)

	var jogador := _jogador()
	if _rugido > 0.0:
		# Virada de fase: o chefe fica parado e telegrafado. A IA não decide
		# nada aqui, senão o rugido é cancelado no quadro seguinte.
		_rugido -= delta
		var f: float = clampf(_rugido / 1.1, 0.0, 1.0)
		_aviso.visible = true
		_aviso.scale = Vector3.ONE * escala_visual * (1.0 + f * 2.2)
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		if _luz_chefe:
			_luz_chefe.light_energy = (2.2 + 0.9 * float(_fase - 1)) * (1.0 + f * 1.4)
		if jogador:
			_encarar(jogador.global_position, delta)
		move_and_slide()
		if _rugido <= 0.0:
			_aviso.visible = false
			_cd_ataque = 0.0
		return
	_decidir(jogador, delta)
	_agir(jogador, delta)
	_separar(delta)

	if not is_on_floor():
		velocity.y -= GRAVIDADE * delta
	else:
		velocity.y = -1.0
	move_and_slide()
	_atualizar_animacao(delta)

## Frente do personagem.
##
## MEDIDO em 2026-08-26 com `tests/provas/eixo_camera_em_Z_positivo.png`:
## com `rotation.y = 0`, a câmera colocada em +Z enxerga o ROSTO. Logo a frente
## dos modelos Mesh2Motion deste projeto é `+basis.z`, e não `-basis.z` como a
## versão anterior assumia — o golpe saía pelas costas e o cone de visão do
## inimigo olhava para trás. Único ponto de verdade do eixo frontal.
func frente() -> Vector3:
	return global_transform.basis.z

## Liga/desliga o custo caro conforme a distância do jogador.
## Devolve falso quando o quadro inteiro pode ser pulado.
## Herói do quadro, buscado UMA vez para toda a horda.
##
## MEDIDO em 2026-08-28 na RTX 3060: com 126 inimigos vivos o quadro chegou a
## 55 ms. Cada inimigo fazia **duas** buscas por grupo na árvore por quadro —
## 252 varreduras para responder sempre a mesma coisa. O cache é invalidado por
## contagem de quadro, então continua correto quando o herói morre ou a cena
## troca; só para de perguntar 252 vezes.
static var _heroi_cache: Node3D = null
static var _heroi_quadro: int = -1

static func heroi_do_quadro(arvore: SceneTree) -> Node3D:
	var q := Engine.get_process_frames()
	if _heroi_quadro != q:
		_heroi_quadro = q
		_heroi_cache = arvore.get_first_node_in_group("heroi") as Node3D
	if _heroi_cache != null and not is_instance_valid(_heroi_cache):
		_heroi_cache = null
	return _heroi_cache

func _atualizar_lod(delta: float) -> bool:
	var jogador := heroi_do_quadro(get_tree())
	# Sem herói na cena (morte, troca de cena, ferramenta de captura) o inimigo
	# NÃO some. A versão anterior assumia distância 999 e apagava o modelo —
	# defeito visível assim que o jogador morria.
	var d := 0.0
	if jogador:
		d = global_position.distance_to(jogador.global_position)
	var animar := d <= DIST_ANIMACAO
	var visivel := d <= 155.0
	var dormindo := d > DIST_DORMIR
	# Longe: a animação para, mas a árvore continua ATIVA — desligá-la voltava
	# o inimigo para a T-pose em vez de deixá-lo congelado na última pose.
	#
	# EXCEÇÃO medida: além de `DIST_DORMIR` o modelo já está invisível, então a
	# pose de descanso não é observável e desligar a árvore é seguro. É isso que
	# derruba o custo por quadro de 110 monstros vivos.
	if anim:
		anim.definir_escala_tempo(1.0 if animar else 0.0)
		# Fora da distância de animação o grafo é CONGELADO, não só desacelerado:
		# escala zero mantinha a árvore sendo avaliada todo quadro, e a bissecção
		# mostrou que é ela o custo.
		anim.congelar(not animar)
		anim.ativo(not dormindo)
	if _modelo:
		# BISSECÇÃO: `SEM_RENDER_INIMIGO=1` mantém o inimigo existindo e
		# simulando, mas nunca desenhado. Separa "custo de existir" de "custo de
		# desenhar malha com esqueleto".
		_modelo.visible = visivel and not Floresta.cortado("render_inimigo")
	# MEDIDO em 2026-08-28 com os monitores do motor: num quadro lento,
	# `TIME_PROCESS` valia **37,8 ms** com 126 inimigos e 5 095 nós. O tempo
	# estava no SCRIPT, não no desenho nem na física.
	#
	# Sair cedo dentro de `_physics_process` não resolve: o motor ainda chama a
	# função para cada nó, e 126 chamadas por quadro já custam. Dormir de
	# verdade é sair da lista de processamento do motor.
	if dormindo and is_physics_processing():
		set_physics_process(false)
		# ⚠️ A primeira versão criava um `SceneTreeTimer` POR INIMIGO para
		# acordar. Com 90 dormindo isso é uma enxurrada de temporizadores, e o
		# custo saiu do script para o `resto` do quadro: `proc` caiu de 37,8 para
		# 12,1 ms, mas os picos subiram de 25 para 30.
		#
		# Quem acorda agora é uma varredura única em `Floresta`, que já percorre
		# o grupo de qualquer jeito.
		return false
	if _barra and _barra.visible:
		_barra.visible = d <= DIST_ANIMACAO
	_longe = d > DIST_SIMULACAO_RALA
	if not _longe:
		return true
	# Longe: decide devagar e não gasta raycast todo quadro.
	_t_ralo += delta
	if _t_ralo < PERIODO_RALO:
		velocity = Vector3.ZERO
		return false
	_t_ralo = 0.0
	return true

func _jogador() -> Node3D:
	var j := heroi_do_quadro(get_tree())
	if j == null or j.morto:
		return null
	return j

## Percepção: cone de visão com linha de visada livre, mais audição curta.
func _percebe(jogador: Node3D) -> bool:
	if jogador == null:
		return false
	var para: Vector3 = jogador.global_position - global_position
	var d := para.length()
	var aggro := float(config["aggro"])
	if d > aggro:
		return false
	var ouvido := aggro * float(config.get("audicao", 0.45))
	var correndo: bool = Vector2(jogador.velocity.x, jogador.velocity.z).length() > 3.0
	if d <= ouvido and correndo:
		return true
	var olhar := frente()
	var angulo := rad_to_deg(olhar.angle_to(Vector3(para.x, 0, para.z).normalized()))
	if angulo > float(config.get("visao_graus", 110.0)) * 0.5:
		return false
	if _longe:
		return true   # sem raycast na simulação rala
	return _visada_livre(jogador)

func _visada_livre(jogador: Node3D) -> bool:
	var espaco := get_world_3d().direct_space_state
	var de := global_position + Vector3(0, 1.2 * escala_visual, 0)
	var para := jogador.global_position + Vector3(0, 1.2, 0)
	var consulta := PhysicsRayQueryParameters3D.create(de, para, 1)
	consulta.exclude = [get_rid()]
	return espaco.intersect_ray(consulta).is_empty()

func _decidir(jogador: Node3D, delta: float) -> void:
	if _estado in [E.ATORDOADO, E.MORTE]:
		if _t_estado >= _dur_estado and _estado == E.ATORDOADO:
			_ir_para(E.PERSEGUIR if _ultima_posicao_conhecida != Vector3.ZERO else E.OCIOSO, 0.0)
		return
	if _estado == E.ATAQUE:
		return

	var ve := _percebe(jogador)
	if ve:
		_sem_visada = 0.0
		_ultima_posicao_conhecida = jogador.global_position
	else:
		_sem_visada += delta

	var longe_de_casa := global_position.distance_to(_lar) > float(config.get("territorio", 26.0))
	if longe_de_casa and _estado != E.RETORNAR:
		_ir_para(E.RETORNAR, 0.0)
		return

	match _estado:
		E.OCIOSO:
			if ve:
				_alertar()
			elif _t_estado > 2.0:
				_alvo_patrulha = _lar + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
				_ir_para(E.PATRULHA, 0.0)
		E.PATRULHA:
			if ve:
				_alertar()
			elif global_position.distance_to(_alvo_patrulha) < 0.9 or _t_estado > 8.0:
				_ir_para(E.OCIOSO, 0.0)
		E.ALERTA:
			if ve:
				_alertar()
			elif _t_estado > TEMPO_INVESTIGANDO:
				_ultima_posicao_conhecida = Vector3.ZERO
				_ir_para(E.RETORNAR, 0.0)
		E.PERSEGUIR:
			if not ve and _sem_visada > PERDA_DE_VISADA:
				_ir_para(E.ALERTA, 0.0)
			elif ve:
				var d: float = global_position.distance_to(jogador.global_position)
				if d <= _alcance() and _cd_ataque <= 0.0:
					_iniciar_ataque()
				elif d < _alcance() * 0.55 and _quer_recuar():
					_ir_para(E.RECUAR, 0.6)
		E.RECUAR:
			if _t_estado >= _dur_estado:
				_ir_para(E.PERSEGUIR, 0.0)
		E.RETORNAR:
			if ve and not longe_de_casa:
				_alertar()
			elif global_position.distance_to(_lar) < 1.2:
				_ir_para(E.OCIOSO, 0.0)

func _alertar() -> void:
	if _estado != E.PERSEGUIR:
		_ir_para(E.PERSEGUIR, 0.0)

func _quer_recuar() -> bool:
	return str(config.get("classe", "corpo_a_corpo")) == "distancia"

func _alcance() -> float:
	return float(config.get("alcance", 1.9)) * escala_visual + 0.6

func _agir(jogador: Node3D, delta: float) -> void:
	var vel := float(config["vel"]) * _fase_mult_vel()
	match _estado:
		E.OCIOSO:
			_frear(delta)
		E.PATRULHA:
			_andar_para(_alvo_patrulha, vel * 0.35, delta)
		E.ALERTA:
			if _ultima_posicao_conhecida != Vector3.ZERO \
					and global_position.distance_to(_ultima_posicao_conhecida) > 1.0:
				_andar_para(_ultima_posicao_conhecida, vel * 0.7, delta)
			else:
				_frear(delta)
				rotation.y += delta * 1.6   # procura em volta
		E.PERSEGUIR:
			if jogador:
				var d: float = global_position.distance_to(jogador.global_position)
				if d > _alcance() * 0.9:
					_andar_para(jogador.global_position, vel, delta)
				else:
					_frear(delta)
					_encarar(jogador.global_position, delta)
			else:
				_frear(delta)
		E.RECUAR:
			if jogador:
				var fuga := global_position + (global_position - jogador.global_position).normalized() * 3.0
				_andar_para(fuga, vel * 0.8, delta)
				_encarar(jogador.global_position, delta)
		E.RETORNAR:
			_andar_para(_lar, vel * 0.6, delta)
		E.ATAQUE:
			_frear(delta)
			_passo_ataque(jogador, delta)
		E.ATORDOADO:
			_frear(delta, 6.0)
		E.MORTE:
			_frear(delta)

func _andar_para(alvo: Vector3, vel: float, delta: float) -> void:
	var para := alvo - global_position
	para.y = 0.0
	if para.length() < 0.05:
		_frear(delta)
		return
	var dir := para.normalized()
	var v := Vector2(velocity.x, velocity.z).move_toward(
		Vector2(dir.x, dir.z) * vel, 14.0 * delta)
	velocity.x = v.x
	velocity.z = v.y
	_encarar(alvo, delta)

func _encarar(alvo: Vector3, delta: float) -> void:
	var para := alvo - global_position
	para.y = 0.0
	if para.length() < 0.05:
		return
	rotation.y = lerp_angle(rotation.y, atan2(para.x, para.z), 1.0 - exp(-9.0 * delta))

func _frear(delta: float, taxa: float = 18.0) -> void:
	var v := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, taxa * delta)
	velocity.x = v.x
	velocity.z = v.y

## Empurra inimigos que ocupam o mesmo ponto: sem isso a horda empilha.
func _separar(delta: float) -> void:
	var empurrao := Vector3.ZERO
	for outro in get_tree().get_nodes_in_group("inimigos"):
		if outro == self or not is_instance_valid(outro) or outro.morto:
			continue
		var para: Vector3 = global_position - outro.global_position
		para.y = 0.0
		var d := para.length()
		var raio: float = SEPARACAO_RAIO * maxf(escala_visual, outro.escala_visual)
		if d > 0.001 and d < raio:
			empurrao += para.normalized() * (1.0 - d / raio)
	if empurrao.length() > 0.001:
		velocity.x += empurrao.x * SEPARACAO_FORCA * delta * 60.0 * delta
		velocity.z += empurrao.z * SEPARACAO_FORCA * delta * 60.0 * delta

# ----------------------------------------------------------------- fases

## limiar de HP (fração) para ENTRAR na fase, multiplicador de velocidade,
## multiplicador de dano, cor do rim light, grito.
const FASES_CHEFE := [
	[1.00, 1.00, 1.00, Color("75bde8"), ""],
	[0.65, 1.22, 1.25, Color("e8a04a"), "A fúria desperta"],
	[0.30, 1.45, 1.55, Color("e2483c"), "Última investida"],
]

func _e_chefe() -> bool:
	return bool(config.get("chefe", false))

func _fase_mult_vel() -> float:
	return float(FASES_CHEFE[_fase - 1][1])

func _fase_mult_dano() -> float:
	return float(FASES_CHEFE[_fase - 1][2])

## Checa a virada DEPOIS de aplicar o dano. Nunca volta de fase: curar o chefe
## não devolveria a leitura visual e confundiria o jogador.
func _checar_fase() -> void:
	if not _e_chefe() or morto:
		return
	var razao := hp / maxf(hp_max, 0.001)
	var desejada := _fase
	for i in range(FASES_CHEFE.size()):
		if razao <= float(FASES_CHEFE[i][0]):
			desejada = i + 1
	if desejada > _fase:
		_entrar_fase(desejada)

func _entrar_fase(n: int) -> void:
	_fase = n
	var dados: Array = FASES_CHEFE[n - 1]
	# Janela de rugido: o chefe para, grita e telegrafa a mudança. Sem isso a
	# virada acontece no meio de um combo e o jogador não lê nada.
	_rugido = 1.1
	_poise = 0.0
	_golpe_aplicado = true
	_ir_para(E.OCIOSO, _rugido)
	velocity.x = 0.0
	velocity.z = 0.0
	if anim:
		if anim.tem("Provocar"):
			anim.ir_para("Provocar")
		elif anim.tem("Dano"):
			anim.ir_para("Dano")
	if _luz_chefe:
		_luz_chefe.light_color = dados[3]
		_luz_chefe.light_energy = 2.2 + 0.9 * float(n - 1)
	_aviso.visible = true
	_aviso.scale = Vector3.ONE * escala_visual * 2.6
	AudioManager.sfx("boss_fase")
	EventBus.boss_fase.emit(str(_barra.titulo), _fase, FASES_CHEFE.size())
	if str(dados[4]) != "":
		EventBus.toast.emit("%s — %s" % [_barra.titulo, dados[4]], Color(dados[3]))
	print("[chefe] fase ", _fase, "/", FASES_CHEFE.size(), " hp=", snappedf(hp, 0.1))

# ---------------------------------------------------------------- ataque

func _iniciar_ataque() -> void:
	_golpe_aplicado = false
	var dur: float = 0.85
	if anim and anim.tem("Ataque"):
		dur = clampf(anim.duracao("Ataque", 0.85), 0.6, 1.4)
	_ir_para(E.ATAQUE, dur)
	if anim:
		anim.ir_para("Ataque")
	_aviso.visible = true
	_aviso.scale = Vector3.ONE * escala_visual

func _passo_ataque(jogador: Node3D, _delta: float) -> void:
	var f: float = clampf(_t_estado / maxf(_dur_estado, 0.001), 0.0, 1.0)
	var antecipacao: float = float(config.get("antecipacao", 0.45))
	if f < antecipacao:
		# Telegrafo: o anel cresce enquanto o golpe é carregado.
		_aviso.visible = true
		_aviso.scale = Vector3.ONE * escala_visual * (0.6 + f / antecipacao * 0.9)
	else:
		_aviso.visible = false
	if not _golpe_aplicado and f >= antecipacao:
		_golpe_aplicado = true
		AudioManager.sfx("swing")
		if jogador and global_position.distance_to(jogador.global_position) <= _alcance() + 0.5:
			var arco := frente()
			var para: Vector3 = jogador.global_position - global_position
			para.y = 0.0
			if arco.dot(para.normalized()) > 0.2:
				jogador.receber_dano(int(round(float(config["dano"]) * _fase_mult_dano())))
	if _t_estado >= _dur_estado:
		_aviso.visible = false
		_cd_ataque = float(config.get("cd_ataque", 1.4))
		_ir_para(E.PERSEGUIR, 0.0)

# -------------------------------------------------------------- animação

func _atualizar_animacao(delta: float) -> void:
	if anim == null:
		return
	var v := Vector2(velocity.x, velocity.z).length()
	var andando: bool = _estado in [E.PATRULHA, E.ALERTA, E.PERSEGUIR, E.RECUAR, E.RETORNAR, E.OCIOSO]
	anim.definir_velocidade(v if andando else 0.0, delta)
	if andando:
		anim.ir_para(AnimMaquina.LOCOMOCAO)

func _ir_para(novo: int, duracao: float) -> void:
	if _estado == novo:
		return
	_estado = novo
	_t_estado = 0.0
	_dur_estado = maxf(duracao, 0.0001)

# ------------------------------------------------------------------ dano

func receber_dano(valor: int) -> void:
	if morto:
		return
	# Telemetria conta a luta a partir do PRIMEIRO dano; do spawn mediria a
	# caminhada até o inimigo, não o combate.
	Telemetria.marcar_combate(get_instance_id())
	hp -= float(valor)
	EventBus.dano_no_inimigo.emit(global_position, valor)
	_barra.visible = true
	_barra.set_ratio(hp / hp_max)
	if bool(config.get("chefe", false)):
		EventBus.boss_ativo.emit(str(_barra.titulo), hp, hp_max)
	AudioManager.sfx("hit")
	_flash = 0.16
	# Ser atingido revela o jogador mesmo pelas costas.
	var jogador := _jogador()
	if jogador:
		_ultima_posicao_conhecida = jogador.global_position
		_sem_visada = 0.0
	if hp <= 0.0:
		_morrer()
		return
	_checar_fase()
	if _rugido > 0.0:
		# Durante o rugido o chefe não entra em stagger: a virada de fase é
		# leitura, não janela de punição infinita.
		return
	# Passivo de machado (§13): o mesmo dano acumula mais poise, então a família
	# pesada atordoa antes mesmo batendo menos vezes.
	_poise += float(valor) * (1.0 + Maestria.bonus("poise_dano_pct"))
	var limite := float(config.get("poise", 0.0))
	if limite <= 0.0:
		limite = hp_max * 0.18
	if _poise >= limite:
		_poise = 0.0
		_atordoar(jogador)
	elif anim and anim.tem("Dano") and _estado != E.ATAQUE:
		anim.ir_para("Dano")

## Stagger de verdade: knockback, clip próprio e janela sem ação.
func _atordoar(jogador: Node3D) -> void:
	var dur: float = 0.55
	var estado_anim := "Repelido"
	if anim == null or not anim.tem(estado_anim):
		estado_anim = "Dano"
	if anim and anim.tem(estado_anim):
		dur = clampf(anim.duracao(estado_anim, 0.55), 0.3, 0.9)
		anim.ir_para(estado_anim)
	_aviso.visible = false
	_ir_para(E.ATORDOADO, dur)
	if jogador:
		var dir: Vector3 = (global_position - jogador.global_position)
		dir.y = 0.0
		if dir.length() > 0.01:
			# Empurrão curto e legível: com 5 m/s o inimigo saía do alcance do
			# combo e a luta virava perseguição.
			var forca: float = 2.6 / maxf(escala_visual, 0.5)
			velocity.x = dir.normalized().x * forca
			velocity.z = dir.normalized().z * forca

func _atualizar_flash(delta: float) -> void:
	if _flash <= 0.0:
		return
	_flash = maxf(_flash - delta, 0.0)
	var mistura: float = clampf(_flash / 0.16, 0.0, 1.0)
	for mat in _material_base:
		if mat is BaseMaterial3D:
			mat.emission_enabled = mistura > 0.01
			mat.emission = Color("ff5555")
			mat.emission_energy_multiplier = mistura * 2.2

func _morrer() -> void:
	morto = true
	_ir_para(E.MORTE, 2.0)
	_aviso.visible = false
	if anim:
		anim.ir_para(AnimMaquina.MORTE)
	collision_layer = 0
	collision_mask = 0
	if bool(config.get("chefe", false)):
		EventBus.boss_encerrado.emit()
		MundoPersistente.registrar_boss(variante, Exploracao.regiao_atual)
	var ouro: int = int(config["ouro"]) + InventoryManager.ouro_extra_por_kill()
	GameState.ganhar_xp(int(config["xp"]))
	GameState.ganhar_ouro(ouro)
	GameState.registrar_kill(variante)
	EventBus.inimigo_morto.emit(int(config["xp"]), ouro, global_position, variante)
	# drop de equipamento
	# Material com categoria: o ferreiro precisa saber de que bicho veio.
	if randf() < (1.0 if bool(config.get("chefe", false)) else 0.45):
		var categoria := ReceitaDB.categoria_de(str(config.get("base", "rato")))
		var quantos: int = 3 if bool(config.get("chefe", false)) else 1
		Fx.spawn_pickup(global_position + Vector3(0.4, 0, 0),
			ReceitaDB.material(categoria, quantos))
	var chance := 1.0 if bool(config.get("chefe", false)) else 0.12
	if randf() < chance:
		# Região e horário entram no loot (§13). O bioma vem do mundo que está
		# na tela; na vila a chave fica vazia e o sorteio cai na tabela base.
		var bioma := ""
		var mundo := get_tree().current_scene
		if mundo and "bioma_atual" in mundo:
			bioma = str(mundo.bioma_atual)
		var chefe := bool(config.get("chefe", false))
		var item := ItemDB.gerar_item(
			ItemDB.sortear_tipo(bioma),
			ItemDB.sortear_raridade_contextual(bioma, chefe),
			chefe)
		Fx.spawn_pickup(global_position, item)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(_modelo, "scale", Vector3.ONE * 0.01, 0.5)
	tw.tween_callback(queue_free)
