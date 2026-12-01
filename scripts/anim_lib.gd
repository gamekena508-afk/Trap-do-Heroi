class_name AnimLib
## Transfere clips reais da biblioteca Mesh2Motion para um rig do jogo.
##
## Medido em 2026-08-26: os clips exportados pelo Mesh2Motion no herói são
## iguais aos da biblioteca (delta máximo 0,034 apenas em translação de fit),
## e os 66 nomes de osso batem 1:1. Por isso a transferência é uma reescrita
## de caminho de track, não um retarget com perda.

const BIBLIOTECA_HUMANO := "res://assets/animacoes/humano_acoes.glb"
## Nome da AnimationLibrary criada no AnimationPlayer de destino.
const LIB := "acao"

## Ossos cuja TRANSLAÇÃO ainda vale a pena transferir. O quadril carrega o
## agachamento e o balanço vertical do passo; qualquer outro osso translada
## porque o rig de origem tem outro tamanho, e aí o membro estica.
const OSSOS_COM_POSICAO := ["hips", "pelvis", "root"]

## Ossos cuja ROTAÇÃO precisa ser ATENUADA em criatura de proporção não humana.
##
## DEFEITO RELATADO pelo Pai em 2026-08-28 e confirmado em
## `tests/provas/inimigos/goblin_atacando.png`: no ataque, a cabeça do goblin
## **afunda no tronco**; ao andar, o crânio tomba para trás e borra.
##
## Causa: o clipe vem de um humano, cujo pescoço é longo e a cabeça pequena. A
## mesma rotação aplicada a um goblin — cabeça enorme, pescoço curto — enterra a
## face no peito. Não é peso de skin errado: a auditoria em Blender deu
## `max_influencias=4`, `peso_ruim=0` numa malha de 21 407 vértices.
##
## Correção: a rotação desses ossos é interpolada em direção à identidade. O
## movimento continua legível, mas limitado ao que a silhueta suporta.
const OSSOS_SENSIVEIS := ["head", "neck_01", "neck_02", "neck"]
const ATENUACAO_CABECA := 0.35

## Clips que precisam repetir para sempre.
const EM_LOOP := {
	"Idle_A": true, "Idle_Subtle": true, "Idle_Sword": true, "Idle_Talking": true,
	"Idle_FoldArms": true, "Idle_Lantern": true, "Idle_Shield": true,
	"Idle_Hurt": true, "Walk": true, "Walk_Formal": true, "Walk_Female": true,
	"Walk_Backwards": true, "Jog": true, "Sprint": true, "Run_Anime": true,
	"Strafe_left": true, "Strafe_right": true, "Jump_Air": true,
	"Crouch_Idle": true, "Crouch_Walk": true, "Sitting_Idle": true,
	"Sleeping": true, "Sword_Block": true, "Chop_Tree": true,
	"Farm_Harvest": true, "Farm_Watering": true, "Fixing_Kneeling": true,
	"Push": true, "Meditate": true,
}

## Duração de jogo, em segundos, para clips cuja velocidade original não serve.
## Medido em 2026-08-26: `Jump_Start` vinha com 1,67 s e `Roll` com 1,83 s —
## tempo suficiente para o pulo inteiro terminar antes de o clip sair do lugar.
const DURACAO_ALVO := {
	"Jump_Start": 0.30, "Jump_Air": 0.60, "Jump_Land": 0.32,
	"Land_Three_Point": 0.55,
	"Roll": 0.62, "Backflip": 0.70, "Dodge_Left": 0.45, "Dodge_Right": 0.45,
	"Sword_Regular_A": 0.42, "Sword_Regular_B": 0.45, "Sword_Regular_C": 0.62,
	"Sword_Attack_Air": 0.55, "Sword_Regular_Combo": 1.20,
	"Hit_Chest": 0.35, "Hit_Head": 0.35, "Hit_Knockback": 0.55,
	"Interact": 0.90, "Consume": 0.90, "Chest_Open": 1.10, "PickUp": 0.90,
	"Sword_Attack": 0.90,
	"Victory": 1.60, "Death_A": 2.20, "Death_B": 2.20,
	"Greeting": 1.60, "Yes": 1.20, "Head_Nod": 1.20, "Reject": 1.20,
}

static var _cache_biblioteca: Dictionary = {}
## Biblioteca já montada por rig: o segundo goblin não precisa reduplicar
## nove clipes de 129 tracks. Medido em 2026-08-26: era a maior parte do
## tranco de FPS ao gerar chunk (mínimo de 6 FPS na floresta).
static var _cache_por_rig: Dictionary = {}

## Lê os clips de um GLB de biblioteca uma única vez por execução.
static func clips_de(caminho: String) -> Dictionary:
	if _cache_biblioteca.has(caminho):
		return _cache_biblioteca[caminho]
	var mapa := {}
	if ResourceLoader.exists(caminho):
		var cena := (load(caminho) as PackedScene).instantiate()
		var ap := cena.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			for nome in ap.get_animation_list():
				mapa[nome] = ap.get_animation(nome)
		cena.queue_free()
	_cache_biblioteca[caminho] = mapa
	return mapa

## Caminho de nó, relativo à raiz do AnimationPlayer, até o Skeleton3D.
static func prefixo_esqueleto(ap: AnimationPlayer) -> String:
	var raiz := ap.get_node_or_null(ap.root_node)
	if raiz == null:
		return ""
	var esq := raiz.find_child("Skeleton3D", true, false) as Skeleton3D
	if esq == null:
		return ""
	return String(raiz.get_path_to(esq))

## Copia [nomes] da biblioteca para o AnimationPlayer, reescrevendo o caminho
## de cada track de osso. Devolve a lista realmente instalada (sem prefixo).
static func injetar(ap: AnimationPlayer, nomes: PackedStringArray,
		caminho: String = BIBLIOTECA_HUMANO,
		ignorar_raiz: bool = true) -> PackedStringArray:
	var instalados := PackedStringArray()
	if ap == null:
		return instalados
	var raiz := ap.get_node_or_null(ap.root_node)
	if raiz == null:
		return instalados
	var esq := raiz.find_child("Skeleton3D", true, false) as Skeleton3D
	if esq == null:
		return instalados
	var prefixo := String(raiz.get_path_to(esq))
	var biblioteca := clips_de(caminho)
	var lib := _lib_destino(ap)
	for nome in nomes:
		if not biblioteca.has(nome):
			continue
		var copia := _reescrever(biblioteca[nome] as Animation, nome, esq, prefixo, ignorar_raiz)
		if copia == null:
			continue
		if lib.has_animation(nome):
			lib.remove_animation(nome)
		lib.add_animation(nome, copia)
		instalados.append(nome)
	return instalados

## Move clips que já existem no próprio rig para a mesma biblioteca de destino,
## para que a máquina de estados use um único espaço de nomes.
static func adotar_proprios(ap: AnimationPlayer, nomes: PackedStringArray,
		esq: Skeleton3D = null) -> PackedStringArray:
	var adotados := PackedStringArray()
	if ap == null:
		return adotados
	var lib := _lib_destino(ap)
	# ⚠️ CAMINHO QUE EU TINHA IGNORADO: o clipe que enterrava a cabeça do goblin
	# é do PRÓPRIO rig, adotado aqui, e não um clipe transferido. Corrigir só a
	# transferência não mudou um pixel da captura — os dois PNG saíram com hash
	# idêntico, e foi isso que me obrigou a procurar o caminho certo.
	var fator := _fator_cabeca(esq)
	for nome in nomes:
		if not ap.has_animation(nome) or lib.has_animation(nome):
			continue
		var copia: Animation = ap.get_animation(nome).duplicate(true)
		if fator < 1.0:
			_atenuar_ossos(copia, OSSOS_SENSIVEIS, fator)
		copia.loop_mode = Animation.LOOP_LINEAR if EM_LOOP.has(nome) else Animation.LOOP_NONE
		retimear(copia, nome)
		lib.add_animation(nome, copia)
		adotados.append(nome)
	return adotados

## Quanto da rotação de pescoço/cabeça este rig aguenta.
##
## A regra é geométrica, não uma lista de nomes de bicho: mede a altura da
## cabeça (`head` -> `head_leaf`) contra a altura total do esqueleto. Um humano
## fica perto de 12 %; o goblin, de cabeça enorme, passa disso, e a mesma
## rotação que num humano só abaixa o queixo nele enfia a face no peito.
##
## 1.0 = clipe intacto.
static func _fator_cabeca(esq: Skeleton3D) -> float:
	if esq == null:
		return 1.0
	var i_head := esq.find_bone("head")
	var i_leaf := esq.find_bone("head_leaf")
	var i_raiz := esq.find_bone("root")
	if i_head < 0 or i_leaf < 0:
		return 1.0
	var topo := esq.get_bone_global_rest(i_leaf).origin
	var base := esq.get_bone_global_rest(i_head).origin
	var altura_cabeca: float = absf(topo.y - base.y)
	var altura_total: float = absf(topo.y - (esq.get_bone_global_rest(i_raiz).origin.y
		if i_raiz >= 0 else 0.0))
	if altura_total < 0.001:
		return 1.0
	var proporcao := altura_cabeca / altura_total
	if proporcao <= 0.16:
		return 1.0
	# Acima de 16 % a atenuação entra proporcional ao exagero, com piso.
	return clampf(0.16 / proporcao, 0.30, 1.0)

static func _atenuar_ossos(anim: Animation, ossos: Array, fator: float) -> void:
	for i in range(anim.get_track_count()):
		if anim.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var osso := anim.track_get_path(i).get_concatenated_subnames()
		if ossos.has(osso):
			_atenuar_rotacao(anim, i, fator)

## Puxa cada chave de rotação em direção à identidade. `fator` 1.0 mantém o
## clipe original; 0.0 congela o osso na pose de descanso.
static func _atenuar_rotacao(anim: Animation, faixa: int, fator: float) -> void:
	for k in range(anim.track_get_key_count(faixa)):
		var q = anim.track_get_key_value(faixa, k)
		if q is Quaternion:
			anim.track_set_key_value(faixa, k,
				Quaternion.IDENTITY.slerp(q, fator).normalized())

static func _lib_destino(ap: AnimationPlayer) -> AnimationLibrary:
	if ap.has_animation_library(LIB):
		return ap.get_animation_library(LIB)
	var lib := AnimationLibrary.new()
	ap.add_animation_library(LIB, lib)
	return lib

static func _reescrever(origem: Animation, nome: String, esq: Skeleton3D,
		prefixo: String, ignorar_raiz: bool) -> Animation:
	var copia: Animation = origem.duplicate(true)
	var total := copia.get_track_count()
	var removidas := 0
	for i in range(copia.get_track_count() - 1, -1, -1):
		var caminho := copia.track_get_path(i)
		var osso := caminho.get_concatenated_subnames()
		if osso.is_empty() or esq.find_bone(osso) < 0:
			copia.remove_track(i)
			removidas += 1
			continue
		# O deslocamento do mundo é do gameplay, não do clip: sem isso o
		# personagem escorrega junto com o root motion embutido.
		if ignorar_raiz and osso == "root":
			copia.remove_track(i)
			continue
		# DEFEITO RELATADO pelo Pai em 2026-08-28, jogando: "monstro tipo goblin,
		# quando anda, vai se distorcendo por falha nos ossos".
		#
		# Visto em `tests/provas/inimigos/goblin_andando.png`: o crânio INFLA e o
		# pescoço colapsa. Inflar não é pose errada — é escala.
		#
		# Causa: a transferência copiava TODAS as trilhas, inclusive
		# `TYPE_SCALE_3D` e `TYPE_POSITION_3D` de osso. Reescrever o caminho não
		# muda o conteúdo: a posição do osso do rig de ORIGEM é imposta a um rig
		# de proporções diferentes (o goblin tem cabeça enorme e membros curtos),
		# e a escala do osso de origem multiplica a do destino.
		#
		# Entre rigs de mesma topologia e proporções diferentes, só a ROTAÇÃO é
		# transferível. Posição só faz sentido no quadril, que carrega o
		# agachamento e o balanço do passo.
		# ⚠️ ARMADILHA MEDIDA em 2026-08-28: estas remoções são DELIBERADAS e não
		# podem entrar na conta de `removidas`. Elas entraram, o guarda de
		# "rig de outra espécie" (20 %) disparou, `_reescrever` passou a devolver
		# `null` e o HERÓI ficou sem pulo, sem rolamento e sem aterrissagem —
		# `HERO_GAUNTLET` reprovou em cinco casos de uma vez.
		#
		# `removidas` mede uma coisa só: osso que NÃO EXISTE no destino.
		var tipo := copia.track_get_type(i)
		if tipo == Animation.TYPE_SCALE_3D:
			copia.remove_track(i)
			continue
		if tipo == Animation.TYPE_POSITION_3D and not OSSOS_COM_POSICAO.has(osso):
			copia.remove_track(i)
			continue
		if OSSOS_SENSIVEIS.has(osso) and tipo == Animation.TYPE_ROTATION_3D:
			_atenuar_rotacao(copia, i, ATENUACAO_CABECA)
		copia.track_set_path(i, NodePath("%s:%s" % [prefixo, osso]))
	# Rig de outra espécie: aplicar meia dúzia de ossos coincidentes deformaria
	# a criatura. Só transfere quando o esqueleto é realmente o mesmo.
	if total == 0 or float(removidas) / float(total) > 0.2:
		return null
	copia.resource_name = nome
	copia.loop_mode = Animation.LOOP_LINEAR if EM_LOOP.has(nome) else Animation.LOOP_NONE
	retimear(copia, nome)
	return copia


## Ajusta a duração do clip ao tempo de jogo, escalando o tempo de cada chave.
## Um clip de 1,67 s para um pulo de 0,30 s deixaria a máquina de estados presa
## esperando o fim da animação.
static func retimear(clip: Animation, nome: String) -> void:
	if not DURACAO_ALVO.has(nome) or clip.length <= 0.0001:
		return
	var alvo: float = DURACAO_ALVO[nome]
	var fator := alvo / clip.length
	if is_equal_approx(fator, 1.0):
		return
	for t in clip.get_track_count():
		var n := clip.track_get_key_count(t)
		if n == 0:
			continue
		# Encolher exige percorrer do início; esticar, do fim. Assim nenhuma
		# chave passa a vizinha durante a reescrita.
		var indices := range(n) if fator < 1.0 else range(n - 1, -1, -1)
		for i in indices:
			clip.track_set_key_time(t, i, clip.track_get_key_time(t, i) * fator)
	clip.length = alvo


## Monta (ou reaproveita) a AnimationLibrary de um rig inteiro de uma vez.
## [chave_rig] identifica o modelo: todos os goblins compartilham o resultado.
static func preparar(ap: AnimationPlayer, chave_rig: String,
		proprios: PackedStringArray, biblioteca: PackedStringArray,
		caminho: String = BIBLIOTECA_HUMANO) -> bool:
	if ap == null:
		return false
	if _cache_por_rig.has(chave_rig):
		var lib: AnimationLibrary = _cache_por_rig[chave_rig]
		if ap.has_animation_library(LIB):
			ap.remove_animation_library(LIB)
		ap.add_animation_library(LIB, lib)
		return true
	# O esqueleto é encontrado a partir do próprio `AnimationPlayer`: sem ele
	# não dá para medir a proporção da cabeça e a atenuação vira chute.
	var raiz := ap.get_parent()
	var esq: Skeleton3D = null
	while raiz != null and esq == null:
		esq = raiz.find_child("Skeleton3D", true, false) as Skeleton3D
		raiz = raiz.get_parent()
	adotar_proprios(ap, proprios, esq)
	injetar(ap, biblioteca, caminho)
	if ap.has_animation_library(LIB):
		_cache_por_rig[chave_rig] = ap.get_animation_library(LIB)
		return true
	return false

static func limpar_cache() -> void:
	_cache_biblioteca.clear()
	_cache_por_rig.clear()
