class_name Recurso
extends Area3D
## Nó de recurso colhível do mundo: árvore que vira madeira, veio que vira
## minério, moita que vira resina.
##
## Ordem do Pai, 2026-08-26: "faz as árvores poder ser coletada e vendida na
## cidade". Colher é interação `[E]`, deixa marca no lugar (toco), entrega o
## material na mochila e **persiste no save** — não renasce ao voltar ao chunk.

signal colhido(categoria: String, quantidade: int)

## Tipo -> [categoria, quantidade min, max, segundos de colheita, texto].
const TIPOS := {
	"arvore": ["madeira", 2, 4, 1.6, "Derrubar árvore"],
	"arvore_seca": ["madeira", 1, 2, 1.1, "Derrubar árvore seca"],
	"resina": ["resina", 1, 2, 1.2, "Raspar resina"],
	"pedra": ["sucata", 1, 3, 1.8, "Quebrar pedra"],
}

var tipo := "arvore"
var chave_persistente := ""
var prompt_texto := "Colher"
var colhendo := false

var _visual: Node3D
var _toco: Node3D
var _rng := RandomNumberGenerator.new()

func configurar(novo_tipo: String, visual: Node3D, chave: String) -> void:
	tipo = novo_tipo
	_visual = visual
	chave_persistente = chave
	prompt_texto = str(TIPOS.get(tipo, TIPOS["arvore"])[4])
	_rng.seed = hash(chave_persistente)
	# A checagem de "já colhido" vive AQUI, não no `_ready`: quem cria o nó
	# chama `add_child` antes de `configurar`, então no `_ready` a chave ainda
	# está vazia e a árvore derrubada renascia ao voltar ao chunk.
	if chave_persistente != "" and MundoPersistente.recurso_coletado(chave_persistente):
		_virar_marca(false)

func _ready() -> void:
	add_to_group("recursos")
	add_to_group("interagivel")
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	var col := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 1.2
	forma.height = 2.4
	col.shape = forma
	col.position = Vector3(0, 1.2, 0)
	add_child(col)

## DEFEITO RELATADO pelo Pai em 2026-08-26, jogando: "não consigo atacar as
## árvores pra coletar madeira".
##
## Duas causas, medidas:
##   1. `tests/diag_bugs.json` mostrou a árvore colhível mais próxima a **67,5 m**
##      do ponto onde o herói nasce — a clareira do portal limpava 60 m de raio.
##      Corrigido em `floresta.gd`.
##   2. A colheita só respondia a `[E]`. Mas o gesto que o jogador tenta é
##      **golpear** — é o que se faz com um machado na mão. A regra do produto
##      estava certa e a expectativa também; faltava a segunda porta.
##
## Agora a árvore tem resistência: cada golpe tira uma parte, e o último derruba.
## `[E]` continua funcionando para quem prefere segurar a tecla.
var golpes_recebidos := 0

## Quantos golpes derrubam. Machado derruba mais rápido — é o que a família
## promete, e sem isso "progressão por arma" não chega na coleta.
func golpes_necessarios() -> int:
	var base: int = 4 if tipo == "arvore" else 2
	if Maestria.familia_atual == "machado":
		base = maxi(base - 2, 1)
	return base

## Chamado pelo golpe do herói. Devolve `true` quando o golpe contou.
func receber_golpe() -> bool:
	if colhendo or _ja_colhido():
		return false
	golpes_recebidos += 1
	var faltam := golpes_necessarios() - golpes_recebidos
	AudioManager.sfx("hit")
	if _visual:
		# Tremida curta: sem retorno visível o jogador acha que não acertou.
		var tw := create_tween()
		tw.tween_property(_visual, "rotation:z", 0.06, 0.05)
		tw.tween_property(_visual, "rotation:z", -0.04, 0.06)
		tw.tween_property(_visual, "rotation:z", 0.0, 0.05)
	if faltam > 0:
		EventBus.dano_no_inimigo.emit(global_position + Vector3(0, 1.4, 0), 0)
		return true
	interagir()
	return true

func interagir() -> void:
	if colhendo or _ja_colhido():
		return
	colhendo = true
	var dados: Array = TIPOS.get(tipo, TIPOS["arvore"])
	var duracao: float = float(dados[3])
	EventBus.toast.emit("%s..." % prompt_texto, Color("cbb79a"))
	AudioManager.sfx("hit")
	var heroi = get_tree().get_first_node_in_group("heroi")
	if heroi and heroi.anim and heroi.anim.tem("Interagir"):
		heroi.anim.ir_para("Interagir")
	# Balanço antes de cair: dá leitura de que a árvore está sendo derrubada.
	if _visual and is_instance_valid(_visual):
		var tw := create_tween()
		tw.tween_property(_visual, "rotation:z", 0.10, duracao * 0.45)
		tw.tween_property(_visual, "rotation:z", -0.08, duracao * 0.35)
		tw.tween_callback(func(): AudioManager.sfx("swing"))
	await get_tree().create_timer(duracao).timeout
	if not is_instance_valid(self):
		return
	var categoria := str(dados[0])
	var quantidade := _rng.randi_range(int(dados[1]), int(dados[2]))
	# "Mão de Lenhador" (§13): o bônus entra na quantidade sorteada, não no
	# intervalo, senão o nó também mudaria o mínimo e o máximo do recurso.
	quantidade += int(Habilidades.bonus("colheita_extra"))
	InventoryManager.adicionar(ReceitaDB.material(categoria, quantidade))
	ReceitaDB.descobrir_por_coleta(categoria)
	if chave_persistente != "":
		MundoPersistente.coletar_recurso(chave_persistente)
	Fx.texto_flutuante(global_position,
		"+%d %s" % [quantidade, ReceitaDB.CATEGORIAS.get(categoria, categoria)],
		Color("d8c48a"))
	Fx.poeira(global_position, 10, Color("8a6a42"))
	colhido.emit(categoria, quantidade)
	_virar_marca(true)
	colhendo = false

func _ja_colhido() -> bool:
	return chave_persistente != "" \
		and MundoPersistente.recurso_coletado(chave_persistente)

## Troca o visual pela marca do que foi colhido. Nada é apagado sem deixar
## rastro no mundo: árvore derrubada vira toco.
func _virar_marca(com_queda: bool) -> void:
	prompt_texto = ""
	remove_from_group("interagivel")
	if _visual and is_instance_valid(_visual):
		if com_queda:
			var tw := create_tween()
			tw.tween_property(_visual, "rotation:z", deg_to_rad(-82.0), 0.9) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_interval(1.4)
			tw.tween_property(_visual, "scale", Vector3.ONE * 0.01, 0.6)
			tw.tween_callback(_visual.queue_free)
		else:
			_visual.queue_free()
	if _toco == null and tipo.begins_with("arvore"):
		_toco = _construir_toco()
		add_child(_toco)

func _construir_toco() -> Node3D:
	var gerado := CenarioLib.criar("toco")
	if gerado != null:
		gerado.name = "Toco"
		return gerado
	var n := Node3D.new()
	n.name = "Toco"
	n.add_child(VilaArte.cilindro(0.34, 0.42, 0.5, Vector3(0, 0.25, 0),
		Color("4b3525"), 9))
	n.add_child(VilaArte.cilindro(0.3, 0.3, 0.06, Vector3(0, 0.52, 0),
		Color("9a7a52"), 9))
	return n
