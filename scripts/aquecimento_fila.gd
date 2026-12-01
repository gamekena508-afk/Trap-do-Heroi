class_name AquecimentoFila
extends Node
## Aquecimento distribuído em quadros (§20/§37).
##
## MEDIDO: a versão de uma tacada só levava ~580 ms e produzia o pior quadro da
## corrida. Aqui a mesma lista é consumida a `por_quadro` itens por quadro, e o
## jogador entra na cena com o mundo já respondendo.
##
## ⚠️ O que NÃO pode mudar: a referência às `PackedScene` continua retida por
## `Aquecimento._retidas`. Aquecer sem segurar a referência não aquece nada — o
## cache do Godot solta o recurso e o pico volta igual. Isso já foi medido uma
## vez (112 ms de novo) e não vai ser redescoberto.

var regiao := "floresta"
var por_quadro := 1

var _fila: Array = []
var _berco: Node3D
var _t0 := 0
var _feitos: Array = []

## Quem precisa esperar o aquecimento terminar pergunta aqui.
##
## MEDIDO: distribuir o aquecimento sozinho **piorou a floresta** (mínimo 7 -> 5,
## picos 2 -> 8), porque ele passou a disputar quadro com a geração de chunk.
## A vila melhorou muito (55 -> 89) porque lá não há chunk competindo.
##
## A ordem certa é: aquece primeiro, gera depois. Um bloqueio de 500 ms com o
## jogador parado custa menos que 8 quadros de 130 ms com ele andando.
static var terminado := false

## Regiões já aquecidas nesta execução. O cache de recurso e o de shader são
## globais, então aquecer duas vezes a mesma região é puro desperdício de quadro.
static var _prontas := {}

static func ja_aquecida(regiao: String) -> bool:
	return bool(_prontas.get(regiao, false))

func _ready() -> void:
	if ja_aquecida(regiao):
		terminado = true
		queue_free()
		return
	terminado = false
	_t0 = Time.get_ticks_usec()
	_berco = Node3D.new()
	_berco.name = "AquecimentoBerco"
	# Visível e minúsculo: invisível aquece o recurso mas NÃO o shader, e a
	# compilação de shader era metade do problema.
	_berco.position = Vector3(0, 0.4, 0)
	_berco.scale = Vector3.ONE * 0.004
	add_child(_berco)

	for base in Aquecimento.POR_REGIAO.get(regiao, []):
		_fila.append(["modelo", base])
	for peca in Aquecimento.CENARIO:
		_fila.append(["cenario", peca])
	set_process(true)

func _process(_d: float) -> void:
	var n := 0
	while n < por_quadro and not _fila.is_empty():
		var item: Array = _fila.pop_front()
		if str(item[0]) == "modelo":
			_aquecer_modelo(str(item[1]))
		else:
			_aquecer_cenario(str(item[1]))
		n += 1
	if _fila.is_empty():
		terminado = true
		_prontas[regiao] = true
		var ms := (Time.get_ticks_usec() - _t0) / 1000.0
		print("[aquecimento] %s: %s em %.1f ms distribuídos" % [regiao, str(_feitos), ms])
		# O berço vive mais alguns quadros para o desenho acontecer de verdade.
		var t := get_tree().create_timer(0.6)
		t.timeout.connect(func():
			if is_instance_valid(_berco):
				_berco.queue_free()
			queue_free())
		set_process(false)

func _aquecer_modelo(base: String) -> void:
	for caminho in [
		"res://assets/modelos/%s/%s_rigged.glb" % [base, base],
		"res://assets/modelos/%s/%s_rigged_anime.glb" % [base, base],
		"res://assets/modelos/%s/%s.glb" % [base, base],
	]:
		if not ResourceLoader.exists(caminho):
			continue
		Aquecimento._reter(caminho)
		var no := ModelLib.carregar(caminho, 1.8)
		_berco.add_child(no)
		var ap := no.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			var esq := no.find_child("Skeleton3D", true, false) as Skeleton3D
			var humano: bool = esq != null and esq.find_bone("hand_r") >= 0
			if humano:
				AnimLib.preparar(ap, base, Inimigo.CLIPS_PROPRIOS_HUMANOIDE,
					Inimigo.CLIPS_HUMANOIDE)
			else:
				AnimLib.preparar(ap, base, Inimigo.CLIPS_PROPRIOS_CRIATURA,
					PackedStringArray())
		_feitos.append(base)
		return

func _aquecer_cenario(peca: String) -> void:
	if not CenarioLib.tem(peca):
		return
	var dados: Array = CenarioLib.PECAS[peca]
	Aquecimento._reter("%s/%s" % [CenarioLib.PASTA, dados[0]])
	var n2 := CenarioLib.criar(peca)
	if n2:
		_berco.add_child(n2)
		_feitos.append(peca)
