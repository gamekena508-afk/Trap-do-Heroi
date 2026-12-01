class_name AnimMaquina
extends RefCounted
## Autoridade única de animação do humanoide: um AnimationTree com máquina de
## estados e um blend space de locomoção dirigido pela velocidade real.
##
## Substitui a seleção de clip por `AnimationPlayer.play()` espalhada pelo
## gameplay, que não tinha transição, não tinha blend e caía em `Idle_A` no ar.

const LOCOMOCAO := "Locomocao"
const MORTE := "Morte"
## Nome dos nós da raiz. A máquina de estados fica DENTRO de um BlendTree, com
## um TimeScale por cima, para dar hit stop sem desligar a AnimationTree.
const NO_MAQUINA := "Maquina"
const NO_ESCALA := "Ritmo"
const CAMINHO_PLAYBACK := "parameters/%s/playback" % NO_MAQUINA
const CAMINHO_ESCALA := "parameters/%s/scale" % NO_ESCALA

## nome do estado -> clip (já dentro da AnimationLibrary `acao`).
const ESTADOS := {
	"Pulo": "Jump_Start",
	"Ar": "Jump_Air",
	"Pouso": "Jump_Land",
	"Pouso_Forte": "Land_Three_Point",
	"Rolar": "Roll",
	"Recuar": "Backflip",
	"Esquiva_Esq": "Dodge_Left",
	"Esquiva_Dir": "Dodge_Right",
	"Golpe_A": "Sword_Regular_A",
	"Golpe_B": "Sword_Regular_B",
	"Golpe_C": "Sword_Regular_C",
	"Golpe_Ar": "Sword_Attack_Air",
	"Bloqueio": "Sword_Block",
	"Dano": "Hit_Chest",
	"Repelido": "Hit_Knockback",
	"Interagir": "Interact",
	"Beber": "Consume",
	"Vitoria": "Victory",
	"Morte": "Death_A",
}

## Estados que ficam no ar/segurados até o código mandar sair.
const PERMANECE := ["Ar", "Bloqueio", "Defender", "Voar", "Morte"]

## Mapa alternativo para rigs humanoides inimigos.
const ESTADOS_INIMIGO := {
	"Ataque": "Sword_Attack",
	"Ataque_B": "Sword_Regular_B",
	"Defender": "Sword_Block",
	"Rolar": "Roll",
	"Recuar": "Backflip",
	"Dano": "Hit_Chest",
	"Repelido": "Hit_Knockback",
	"Vitoria": "Victory",
	"Morte": "Death_A",
}

## Mapa para criaturas com esqueleto próprio (dragões).
const ESTADOS_CRIATURA := {
	"Ataque": "Fly_Flap",
	"Voar": "Fly_Flap",
	"Planar": "Fly_Glide",
	"Dano": "Fly_Flap",
	"Morte": "Fly_Glide",
}

var tree: AnimationTree
var playback: AnimationNodeStateMachinePlayback
var duracoes := {}          ## nome do estado -> duração do clip em segundos
var estados_ativos := {}    ## estados que realmente existem (clip presente)

var _sm: AnimationNodeStateMachine
var _ap: AnimationPlayer
var _mapa := {}
var _raiz: AnimationNodeBlendTree
var _escala_tempo := 1.0

## Máquina já montada por rig: o grafo é idêntico entre instâncias do mesmo
## modelo, e `AnimationNodeStateMachine` é Resource — dá para compartilhar.
## Os parâmetros (blend_position, playback) continuam por AnimationTree.
static var _cache_grafo: Dictionary = {}

static func limpar_cache() -> void:
	_cache_grafo.clear()
var _blend := 0.0

## Monta a árvore sobre um AnimationPlayer já abastecido pela AnimLib.
## [pontos] é a lista [clip, velocidade] do blend space de locomoção.
static func construir(ap: AnimationPlayer, pontos: Array,
		mapa: Dictionary = ESTADOS, chave_rig: String = "") -> AnimMaquina:
	if ap == null:
		return null
	if chave_rig != "" and _cache_grafo.has(chave_rig):
		return _do_cache(ap, chave_rig)
	var m := AnimMaquina.new()
	m._ap = ap
	m._mapa = mapa
	m._sm = AnimationNodeStateMachine.new()
	m._sm.state_machine_type = AnimationNodeStateMachine.STATE_MACHINE_TYPE_ROOT
	m._sm.allow_transition_to_self = false

	var blend := AnimationNodeBlendSpace1D.new()
	blend.min_space = 0.0
	blend.max_space = 0.0
	blend.blend_mode = AnimationNodeBlendSpace1D.BLEND_MODE_INTERPOLATED
	blend.sync = true
	var adicionados := 0
	for p in pontos:
		var clip: String = p[0]
		var vel: float = p[1]
		if not ap.has_animation("%s/%s" % [AnimLib.LIB, clip]):
			continue
		var no := AnimationNodeAnimation.new()
		no.animation = "%s/%s" % [AnimLib.LIB, clip]
		blend.add_blend_point(no, vel, -1, clip)
		blend.max_space = maxf(blend.max_space, vel)
		adicionados += 1
	if adicionados == 0:
		return null
	m._sm.add_node(LOCOMOCAO, blend, Vector2(0, 0))

	var col := 0
	for estado in mapa:
		var clip: String = mapa[estado]
		var caminho := "%s/%s" % [AnimLib.LIB, clip]
		if not ap.has_animation(caminho):
			continue
		var no := AnimationNodeAnimation.new()
		no.animation = caminho
		col += 1
		m._sm.add_node(estado, no, Vector2(220.0 * (col % 4), 120.0 * (col / 4 + 1)))
		m.estados_ativos[estado] = true
		m.duracoes[estado] = ap.get_animation(caminho).length

	m._ligar_transicoes()

	m.tree = AnimationTree.new()
	m.tree.name = "ArvoreAnim"
	m.tree.tree_root = m._montar_raiz()
	ap.get_parent().add_child(m.tree)
	m.tree.root_node = m.tree.get_path_to(ap.get_node(ap.root_node))
	m.tree.anim_player = m.tree.get_path_to(ap)
	m.tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	m.tree.active = true
	m.playback = m.tree.get("parameters/playback")
	if m.playback:
		m.playback.start(LOCOMOCAO)
	if chave_rig != "":
		_cache_grafo[chave_rig] = {"grafo": m._sm, "estados": m.estados_ativos,
			"duracoes": m.duracoes, "mapa": mapa}
	return m

static func _do_cache(ap: AnimationPlayer, chave_rig: String) -> AnimMaquina:
	var c: Dictionary = _cache_grafo[chave_rig]
	var m := AnimMaquina.new()
	m._ap = ap
	m._mapa = c["mapa"]
	m._sm = c["grafo"]
	m.estados_ativos = c["estados"]
	m.duracoes = c["duracoes"]
	m.tree = AnimationTree.new()
	m.tree.name = "ArvoreAnim"
	ap.get_parent().add_child(m.tree)
	# A lista de `parameters/...` só é montada depois que a árvore entra na
	# cena; definir a raiz antes deixava `parameters/Maquina/playback` nulo.
	m.tree.tree_root = m._montar_raiz()
	m.tree.root_node = m.tree.get_path_to(ap.get_node(ap.root_node))
	m.tree.anim_player = m.tree.get_path_to(ap)
	m.tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	m.tree.active = true
	m.definir_escala_tempo(1.0)
	if m._pb():
		m.playback.start(LOCOMOCAO)
	return m

## Raiz: Maquina -> Ritmo (TimeScale) -> saída.
##
## DEFEITO CORRIGIDO em 2026-08-26: o hit stop desligava `AnimationTree.active`,
## e árvore desligada devolve o esqueleto para a POSE DE DESCANSO — a T-pose que
## o Pai viu piscar toda vez que o golpe acertava.
func _montar_raiz() -> AnimationNodeBlendTree:
	_raiz = AnimationNodeBlendTree.new()
	_raiz.add_node(NO_MAQUINA, _sm, Vector2(0, 0))
	var escala := AnimationNodeTimeScale.new()
	_raiz.add_node(NO_ESCALA, escala, Vector2(260, 0))
	_raiz.connect_node(NO_ESCALA, 0, NO_MAQUINA)
	_raiz.connect_node("output", 0, NO_ESCALA)
	return _raiz

## Liga ou desliga a árvore inteira.
##
## ⚠️ Desligar devolve o esqueleto à POSE DE DESCANSO — foi isso que causou a
## T-pose piscando no ataque. Só chame com `false` quando o modelo estiver
## comprovadamente invisível; para congelar sem apagar a pose, use
## `definir_escala_tempo(0.0)`.
func ativo(v: bool) -> void:
	if tree and tree.active != v:
		tree.active = v

## Congela o grafo SEM apagar a pose e SEM custo por quadro.
##
## BISSECÇÃO MEDIDA em 2026-08-28 (quadros lentos no fluxo real):
##   base ......................... 20
##   sem inimigos ................. 10  (reproduzido: 10, 10)
##   sem a física deles ........... 18
##   **sem a AnimationTree deles .. 11**
##
## Ou seja: o custo é o **grafo de animação**, um por inimigo, processado todo
## quadro. `definir_escala_tempo(0.0)` congela a pose mas **não economiza nada**
## — a árvore continua sendo avaliada.
##
## `active = false` economiza, mas devolve o esqueleto à pose de descanso (foi a
## T-pose que já mordeu antes). A saída é o modo MANUAL: o grafo para de ser
## avaliado sozinho e a pose fica exatamente onde estava.
func congelar(v: bool) -> void:
	if tree == null:
		return
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL \
		if v else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE

## 1.0 = tempo normal; 0.0 congela a animação SEM apagar a pose.
func definir_escala_tempo(valor: float) -> void:
	_escala_tempo = maxf(valor, 0.0)
	if tree:
		tree.set(CAMINHO_ESCALA, _escala_tempo)

func _ligar_transicoes() -> void:
	# A recuperação da aterrissagem é cancelável: quem toca o chão e já aperta
	# esquiva ou golpe não pode ficar preso esperando o clip de pouso.
	for origem in [LOCOMOCAO, "Pouso", "Pouso_Forte"]:
		for estado in estados_ativos:
			if estado != origem:
				_transicao(origem, estado, 0.08)
	for estado in estados_ativos:
		# Regra geral: clipe que REPETE segura o estado até o código mandar sair;
		# clipe de um tiro só volta sozinho ao acabar.
		#
		# DEFEITO CORRIGIDO em 2026-08-26: sem isso, o NPC trabalhando entrava
		# em ciclo visível — tocava o clipe de trabalho, era devolvido para a
		# locomoção pela transição automática, e o gameplay o mandava trabalhar
		# de novo no quadro seguinte. O Pai viu isso como "animação estranha".
		_transicao(estado, LOCOMOCAO, 0.12, not _segura(estado))
	# Cadeia aérea.
	_transicao("Pulo", "Ar", 0.10, true)
	_transicao("Ar", "Pouso", 0.06)
	_transicao("Ar", "Pouso_Forte", 0.06)
	_transicao("Ar", "Golpe_Ar", 0.06)
	# Pulo curto: aterrissar antes de o clip de saída acabar não pode travar.
	_transicao("Pulo", "Pouso", 0.06)
	_transicao("Pulo", "Pouso_Forte", 0.06)
	_transicao("Golpe_Ar", "Ar", 0.10, true)
	_transicao("Ar", LOCOMOCAO, 0.12)
	_transicao("Pulo", LOCOMOCAO, 0.12)
	# Cadeia de combo e seus cancelamentos legítimos.
	_transicao("Golpe_A", "Golpe_B", 0.07)
	_transicao("Golpe_B", "Golpe_C", 0.07)
	for golpe in ["Golpe_A", "Golpe_B", "Golpe_C", "Golpe_Ar"]:
		_transicao(golpe, "Rolar", 0.06)
		_transicao(golpe, "Recuar", 0.06)
		_transicao(golpe, "Dano", 0.05)
		_transicao(golpe, "Repelido", 0.05)
	_transicao("Bloqueio", LOCOMOCAO, 0.12)
	_transicao("Bloqueio", "Dano", 0.05)
	# A morte interrompe qualquer estado.
	for estado in estados_ativos:
		if estado != MORTE:
			_transicao(estado, MORTE, 0.12)

## Um estado segura quando está na lista fixa ou quando o clipe é em loop.
func _segura(estado: String) -> bool:
	if PERMANECE.has(estado):
		return true
	var clip: String = _mapa.get(estado, "")
	if clip == "":
		return false
	var caminho := "%s/%s" % [AnimLib.LIB, clip]
	if _ap == null or not _ap.has_animation(caminho):
		return false
	return _ap.get_animation(caminho).loop_mode != Animation.LOOP_NONE

func _transicao(de: String, para: String, xfade: float, automatica: bool = false) -> void:
	if de != LOCOMOCAO and not estados_ativos.has(de):
		return
	if para != LOCOMOCAO and not estados_ativos.has(para):
		return
	if _sm.has_transition(de, para):
		return
	var t := AnimationNodeStateMachineTransition.new()
	t.xfade_time = xfade
	if automatica:
		t.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
		t.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	else:
		t.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
		t.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED
	t.priority = 1
	_sm.add_transition(de, para, t)

## Direciona o blend space pela velocidade horizontal medida no chão.
func definir_velocidade(v: float, delta: float) -> void:
	if tree == null:
		return
	# Suavização exponencial: independente da taxa de quadros.
	_blend = lerpf(_blend, v, 1.0 - exp(-18.0 * delta))
	tree.set("parameters/%s/%s/blend_position" % [NO_MAQUINA, LOCOMOCAO], _blend)

func escala_tempo() -> float:
	return _escala_tempo

func velocidade_animada() -> float:
	return _blend

## O playback é buscado sob demanda: dependendo do momento em que a árvore
## entra na cena, `tree.get()` ainda devolve nulo no quadro da construção.
func _pb() -> AnimationNodeStateMachinePlayback:
	if playback == null and tree != null:
		playback = tree.get(CAMINHO_PLAYBACK)
	return playback

func ir_para(estado: String) -> bool:
	if _pb() == null:
		return false
	if estado != LOCOMOCAO and not estados_ativos.has(estado):
		return false
	playback.travel(estado)
	return true

func tem(estado: String) -> bool:
	return estados_ativos.has(estado)

func duracao(estado: String, padrao: float = 0.4) -> float:
	return duracoes.get(estado, padrao)

func estado_atual() -> String:
	if _pb() == null:
		return ""
	return String(playback.get_current_node())
