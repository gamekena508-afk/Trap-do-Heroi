class_name Aquecimento
extends RefCounted
## Carga fria de modelo, feita ANTES do jogador ter o controle.
##
## MEDIDO em 2026-08-28, na GPU real, com `HERO_PERF=1`:
##
##   spawn_inimigo_rato_guerreiro    : médio  9,61 ms   **pior 136,19 ms**
##   spawn_inimigo_cavaleiro_vermelho: médio 136,13 ms  (uma única chamada)
##   spawn_inimigo_goblin            : médio 11,28 ms   **pior 128,60 ms**
##   spawn_inimigo_rato_arqueiro     : médio  3,12 ms   pior   4,77 ms
##   spawn_inimigo_orc               : médio  2,92 ms   pior   3,57 ms
##
## O padrão salta aos olhos: o **primeiro** inimigo de cada malha custa ~130 ms;
## do segundo em diante custa 2–3 ms. `rato_arqueiro` e `orc` já nascem baratos
## porque reaproveitam a base de `rato` e `goblin`, carregadas antes.
##
## Ou seja: não era "muitos inimigos", era **carga fria no meio do jogo**. Diluir
## a criação em fila não resolvia — uma peça sozinha já estourava o quadro.
##
## Aqui a carga acontece uma vez, na entrada da cena, enquanto ninguém está
## jogando. Depois disso o cache de recurso do Godot e o cache por rig do
## `AnimLib` respondem em milissegundos.

## Modelos que vale a pena aquecer, por região.
const POR_REGIAO := {
	"floresta": ["rato", "goblin", "orc", "cavaleiro", "elfa"],
	"vila": ["aldeao", "anao", "vaca"],
}

## Peças de cenário: a primeira árvore de cada espécie também custa ~24 ms.
const CENARIO := ["arvore", "arvore_seca", "arvore_jovem", "pedra", "arbusto"]

## ⚠️ ARMADILHA MEDIDA: a primeira versão instanciava e chamava `queue_free()`
## sem guardar nada. O pico continuou em 112 ms
## (`[bench] inimigo/carregar: pior=112.57 ms`), porque o cache de recurso do
## Godot solta a `PackedScene` assim que ninguém mais a referencia. Aquecer sem
## SEGURAR a referência não aquece nada.
##
## Por isso `_retidas` existe e nunca é limpa durante a partida.
static var _retidas: Array[PackedScene] = []

## Carrega e RETÉM cada malha. O efeito que importa não é o nó — é a
## `PackedScene` continuar viva.
##
## `pai` precisa estar na árvore: `ModelLib.carregar` mede AABB por transformação
## global, e fora da árvore isso volta errado.
## Versão INCREMENTAL: distribui a carga em vários quadros em vez de bloquear.
##
## MEDIDO em 2026-08-28: `preparar()` levava ~580 ms num único quadro, e o
## primeiro quadro da floresta custava 139 a 150 ms. Era o maior travamento que
## sobrava — e o motivo de a floresta não segurar 30 nem 120 FPS, porque um
## bloqueio absoluto custa mais quadros quanto maior o teto.
##
## O nó devolvido se apaga sozinho ao terminar.
static func preparar_em_fila(pai: Node, regiao: String, por_quadro: int = 1) -> Node:
	var n := Node.new()
	n.name = "AquecimentoFila"
	n.set_script(preload("res://scripts/aquecimento_fila.gd"))
	n.set("regiao", regiao)
	n.set("por_quadro", maxi(por_quadro, 1))
	pai.add_child(n)
	return n

static func preparar(pai: Node, regiao: String) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var feitos := []
	var berco := Node3D.new()
	berco.name = "AquecimentoBerco"
	# HIPÓTESE EM TESTE (2026-08-28): depois de aquecer malha e animação, o pico
	# do quadro continuou (mínimo de 9 FPS na floresta) e NENHUMA fase medida
	# passava de 21 ms. Sobra o que o código do jogo não enxerga: a compilação
	# de shader, que o Godot faz na primeira vez que o material é DESENHADO.
	#
	# Por isso o berço agora é visível — minúsculo e perto do chão, mas dentro
	# do campo de visão. Invisível, ele aquecia o recurso e não o shader.
	berco.position = Vector3(0, 0.4, 118.0)
	berco.scale = Vector3.ONE * 0.004
	pai.add_child(berco)

	for base in POR_REGIAO.get(regiao, []):
		for caminho in [
			"res://assets/modelos/%s/%s_rigged.glb" % [base, base],
			"res://assets/modelos/%s/%s_rigged_anime.glb" % [base, base],
			"res://assets/modelos/%s/%s.glb" % [base, base],
		]:
			if not ResourceLoader.exists(caminho):
				continue
			_reter(caminho)
			var n := ModelLib.carregar(caminho, 1.8)
			berco.add_child(n)
			# Aquecer a malha não aquece a ANIMAÇÃO: medido, `anim_total` seguia
			# em 33,9 ms no primeiro inimigo de cada rig. `AnimLib` guarda a
			# biblioteca transferida por chave de rig, então basta construir uma
			# vez aqui para o primeiro do jogo já achar pronto.
			var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap:
				# A chave de rig é a MESMA que `Inimigo` usa (`config["base"]`),
				# senão o cache aquecido não serve para ninguém.
				var esq := n.find_child("Skeleton3D", true, false) as Skeleton3D
				var humano: bool = esq != null and esq.find_bone("hand_r") >= 0
				if humano:
					AnimLib.preparar(ap, base, Inimigo.CLIPS_PROPRIOS_HUMANOIDE,
						Inimigo.CLIPS_HUMANOIDE)
				else:
					AnimLib.preparar(ap, base, Inimigo.CLIPS_PROPRIOS_CRIATURA,
						PackedStringArray())
			feitos.append(base)
			break

	for peca in CENARIO:
		if not CenarioLib.tem(peca):
			continue
		var dados: Array = CenarioLib.PECAS[peca]
		_reter("%s/%s" % [CenarioLib.PASTA, dados[0]])
		var n2 := CenarioLib.criar(peca)
		if n2:
			berco.add_child(n2)
			feitos.append(peca)

	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	# Vive alguns quadros para o desenho acontecer de verdade; depois some. O
	# cache de recurso e o de shader permanecem, que é o ponto do exercício.
	var t := pai.get_tree().create_timer(0.8)
	t.timeout.connect(func():
		if is_instance_valid(berco):
			berco.queue_free())
	# Marca a região: se o menu já aqueceu, a cena não repete, e vice-versa.
	AquecimentoFila._prontas[regiao] = true
	AquecimentoFila.terminado = true
	return {"regiao": regiao, "aquecidos": feitos, "ms": snappedf(ms, 0.01),
		"retidas": _retidas.size()}

## Guarda a `PackedScene` para o cache não soltar. Sem isso o aquecimento é
## teatro: mede-se o mesmo pico depois.
static func _reter(caminho: String) -> void:
	if not ResourceLoader.exists(caminho):
		return
	var ps := load(caminho) as PackedScene
	if ps and not _retidas.has(ps):
		_retidas.append(ps)
