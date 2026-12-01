class_name CenarioLib
extends RefCounted
## Ponte entre a arte gerada e a geometria procedural.
##
## Regra de substituição: cada peça de cenário tem **um** ponto de troca. Se o
## GLB gerado no Neural4D existir em `assets/modelos/cenario/`, ele é usado; se
## não existir, cai na peça procedural de `VilaArte`. O jogo nunca fica sem a
## peça, e trocar arte não exige mexer na cena.
##
## Ordem do Pai, 2026-08-26: cenário e item se geram no Neural4D.

const PASTA := "res://assets/modelos/cenario"

## nome lógico -> [arquivo, altura alvo em metros, distância de sumiço]
const PECAS := {
	# Distância de sumiço apertada no que é pequeno: medido em 2026-08-26, a
	# arte gerada levou a floresta de 711 mil para 2,37 M de triângulos.
	"arvore": ["arvore_copada.glb", 4.2, 55.0],
	"arvore_seca": ["arvore_seca.glb", 4.0, 55.0],
	"arvore_jovem": ["arvore_jovem.glb", 2.4, 42.0],
	"pedra": ["pedra_musgo.glb", 1.4, 30.0],
	"arbusto": ["arbusto.glb", 1.0, 26.0],
	"toco": ["toco.glb", 0.6, 26.0],
	"barril": ["barril.glb", 0.9, 30.0],
	"caixote": ["caixote.glb", 0.8, 30.0],
	"casa": ["casa_vila.glb", 5.0, 140.0],
	# Adereços autorais da vila (§7). Distância generosa no que é marco visual
	# — portão e placa orientam o jogador de longe; banco e carroça, não.
	"carroca": ["carroca.glb", 1.6, 60.0],
	"placa": ["placa_madeira.glb", 2.2, 70.0],
	"banco": ["banco_madeira.glb", 0.9, 34.0],
	"portao": ["portao.glb", 4.4, 150.0],
}

static var _existe_cache := {}

## Existe arte gerada para esta peça?
static func tem(nome: String) -> bool:
	if _existe_cache.has(nome):
		return _existe_cache[nome]
	var dados: Array = PECAS.get(nome, [])
	var ok := false
	if dados.size() == 3:
		ok = ResourceLoader.exists("%s/%s" % [PASTA, dados[0]])
	_existe_cache[nome] = ok
	return ok

## Instancia a arte gerada, já normalizada e com corte por distância.
## Devolve `null` quando não há arte — quem chama usa a peça procedural.
static func criar(nome: String, escala: float = 1.0) -> Node3D:
	if not tem(nome):
		return null
	var dados: Array = PECAS[nome]
	var no := ModelLib.carregar("%s/%s" % [PASTA, dados[0]], float(dados[1]) * escala)
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var g := mi as GeometryInstance3D
		g.visibility_range_end = float(dados[2])
		g.visibility_range_end_margin = 10.0
		g.lod_bias = 0.5
	return no

## Quantas peças já têm arte gerada — usado pelo relatório e pelo teste.
static func inventario() -> Dictionary:
	var com := []
	var sem := []
	for nome in PECAS:
		if tem(nome):
			com.append(nome)
		else:
			sem.append(nome)
	return {"total": PECAS.size(), "com_arte": com, "sem_arte": sem}

static func limpar_cache() -> void:
	_existe_cache.clear()
