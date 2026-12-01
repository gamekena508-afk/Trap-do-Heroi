class_name BossIntro
extends Node3D
## Apresentação do chefe com câmera controlada (§29).
##
## O documento pede "introdução e câmera controlada". A versão preguiçosa disso é
## um texto na tela. O que faz diferença é **mostrar a criatura**: a câmera sai
## do jogador, corre até o chefe, orbita, e o nome entra por cima.
##
## Três decisões que vieram de defeito, não de gosto:
##
## 1. **A câmera da cinemática é OUTRA câmera.** Mexer na do herói obriga a
##    desfazer a bagunça depois, e qualquer saída antecipada (morte, pausa,
##    troca de cena) deixaria o jogador olhando para o lugar errado. Uma câmera
##    própria basta soltar `current` para tudo voltar sozinho.
## 2. **A introdução acontece UMA vez por partida**, gravada em
##    `MundoPersistente`. Refazer a cada aproximação viraria pedágio.
## 3. **Dá para pular.** Segunda morte no mesmo chefe com cinemática obrigatória
##    é o jeito mais rápido de fazer alguém fechar o jogo.

signal terminou

const DURACAO := 4.6
const RAIO_GATILHO := 22.0

var chefe: Node3D
var nome_chefe := "VHARKUL"
var chave := "intro_chefe"

var _cam: Camera3D
var _t := 0.0
var _rodando := false
var _painel: CanvasLayer
var _lbl: Label
var _sub: Label
var _cam_antiga: Camera3D

func _ready() -> void:
	set_process(true)

## Já foi vista nesta partida?
func ja_vista() -> bool:
	return MundoPersistente.ler_marca(chave, false)

func _process(delta: float) -> void:
	if _rodando:
		_passo(delta)
		return
	if chefe == null or not is_instance_valid(chefe) or ja_vista():
		return
	var heroi := get_tree().get_first_node_in_group("heroi")
	if heroi == null or heroi.morto:
		return
	if heroi.global_position.distance_to(chefe.global_position) <= RAIO_GATILHO:
		iniciar()

func iniciar() -> void:
	if _rodando or chefe == null or not is_instance_valid(chefe):
		return
	var heroi := get_tree().get_first_node_in_group("heroi")
	if heroi == null:
		return
	_rodando = true
	_t = 0.0
	MundoPersistente.gravar_marca(chave, true)

	# Guarda quem estava com a câmera para devolver exatamente a ela.
	#
	# ⚠️ MEDIDO: `current = true` no mesmo quadro da criação NÃO troca a câmera —
	# o teste registrou a mesma `@Camera3D@` antes e durante. O nó precisa estar
	# na árvore e o viewport precisa processar a mudança, então a ativação vai
	# para o fim do quadro.
	_cam_antiga = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 44.0
	_cam.near = 0.08
	add_child(_cam)
	_cam.make_current.call_deferred()

	# O herói fica parado do jeito que a conversa já para: reusa a mesma trava
	# em vez de inventar um segundo caminho de bloqueio.
	Dialogo.ativo = true

	_montar_cartao()
	AudioManager.definir_contexto("chefe", true)
	AudioManager.sfx("boss_fase")
	EventBus.prova.emit("intro_chefe")
	print("[intro] chefe apresentado: ", nome_chefe)

func _passo(delta: float) -> void:
	_t += delta
	var f: float = clampf(_t / DURACAO, 0.0, 1.0)
	if is_instance_valid(chefe) and is_instance_valid(_cam):
		var altura: float = float(chefe.get("_altura_modelo")) if "_altura_modelo" in chefe else 3.0
		altura *= float(chefe.get("escala_visual")) if "escala_visual" in chefe else 1.0
		var alvo := chefe.global_position + Vector3(0, altura * 0.55, 0)
		# Órbita fechando: começa longe e baixo, termina perto e acima da cabeça.
		var ang: float = -0.9 + f * 2.1
		var dist: float = lerpf(altura * 4.2, altura * 2.0, f)
		var y: float = lerpf(altura * 0.15, altura * 1.05, f * f)
		_cam.global_position = chefe.global_position \
			+ Vector3(sin(ang) * dist, y, cos(ang) * dist)
		_cam.look_at(alvo)
	# Pular: qualquer tecla de ação encerra.
	if Input.is_action_just_pressed("atacar") or Input.is_action_just_pressed("pausa") \
			or Input.is_action_just_pressed("interagir"):
		f = 1.0
	if f >= 1.0:
		_encerrar()

func _encerrar() -> void:
	if not _rodando:
		return
	_rodando = false
	Dialogo.ativo = false
	# Devolve ANTES de destruir: soltar `current` e só depois apontar de volta
	# deixa um quadro em que o viewport escolhe sozinho, e ele escolheu errado.
	if is_instance_valid(_cam_antiga):
		_cam_antiga.make_current()
	if is_instance_valid(_cam):
		_cam.queue_free()
	else:
		var heroi := get_tree().get_first_node_in_group("heroi")
		if heroi and "camera" in heroi and is_instance_valid(heroi.camera):
			heroi.camera.current = true
	if _painel:
		var tw := create_tween()
		tw.tween_property(_painel, "offset", Vector2(0, -180), 0.5)
		tw.tween_callback(_painel.queue_free)
		_painel = null
	terminou.emit()

func _montar_cartao() -> void:
	_painel = CanvasLayer.new()
	_painel.layer = 90
	add_child(_painel)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	col.position = Vector2(0, -190)
	col.add_theme_constant_override("separation", 4)
	_painel.add_child(col)
	_lbl = UITema.hud_texto(nome_chefe, 62, UITema.SANGUE)
	_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_lbl)
	_sub = UITema.hud_texto("o que dorme sob Carvalho", 24, UITema.PERGAMINHO)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_sub)
	var dica := UITema.hud_texto("J para pular", 16, UITema.METAL)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(dica)
	_painel.offset = Vector2(0, 120)
	var tw := create_tween()
	tw.tween_property(_painel, "offset", Vector2.ZERO, 0.6) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
