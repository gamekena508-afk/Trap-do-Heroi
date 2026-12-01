class_name AcessorioLib
extends RefCounted
## Acessórios presos por osso — a separação de peças que funciona de verdade.
##
## Ordem do Pai, 2026-08-26: personagem tem de vir com peças separadas para
## animar sem bugar.
##
## Medido no mesmo dia: o Meshy entrega **malha única** e fatiá-la dá 726 cacos
## inúteis (`tests/pecas_elfa_arqueira.json`). Então a separação acontece aqui:
## o corpo nasce limpo (sem arma, sem capa) e o acessório é um GLB próprio,
## gerado no Neural4D, pendurado num `BoneAttachment3D`. Assim ele acompanha a
## animação sem deformar, e trocar equipamento não exige gerar o corpo de novo.

const PASTA := "res://assets/modelos/cenario"

## EIXO DO OSSO — MEDIDO em 2026-08-26; duas hipóteses minhas caíram aqui.
##
## 1. "Existe um Euler certo por peça, igual para todo rig." **Falso.**
##    `aldeao_rigged_anime` tem `hand_r` com Y=(-1, 0, 0), eixo limpo;
##    `elfa_rigged` tem Y=(-0.92, -0.23, 0.32). O Mesh2Motion ajustou a elfa em
##    pose natural, não em T-pose, então o mesmo número erra num dos dois.
##
## 2. "Declarar no espaço do MUNDO e converter pela inversa da pose do osso."
##    **Não sobrevive à animação**: a compensação é calculada uma vez, na pose
##    de descanso, e a mão se move. Foi descartada antes de entrar.
##
## O que fica: deslocamento e rotação vivem no **espaço do osso**, calibrados
## por captura. Quem fecha o laço é o `centro_mundo` de cada peça em
## `tests/inventario_inimigos.json` — não o olho. Exemplo real desta sessão:
## cajado em y=-1.35 pôs o centro em 2,97 m (peça voando); y=+0.60 pôs em
## 1,14 m, que é a mão. Ajustar peça nova = mudar o número, capturar, ler.
##
## ARMADILHA: escrever `peca.basis` direto **apaga a escala** que o `ModelLib`
## aplicou para normalizar a altura, e a peça some da tela sem um único erro no
## log. Por isso a rotação vai por `rotation_degrees`.
##
## nome -> [arquivo, osso, altura em metros,
##          deslocamento NO OSSO, rotação NO OSSO em graus]
const ACESSORIOS := {
	"arco": ["arco_elfico.glb", "hand_l", 1.05,
		Vector3(0.0, -0.50, 0.0), Vector3(0.0, 0.0, 14.0)],
	"aljava": ["aljava.glb", "spine_03", 0.55,
		Vector3(-0.12, 0.10, -0.18), Vector3(18.0, 0.0, 20.0)],
	# MEDIDO: o GLB do cajado entra com o cristal para BAIXO, então o 180 em X
	# não é enfeite — é o que põe o cristal no alto.
	"cajado": ["cajado.glb", "hand_r", 1.65,
		Vector3(0.0, 0.60, 0.0), Vector3(180.0, 0.0, 8.0)],
	"elmo_guarda": ["elmo_guarda.glb", "head", 0.30,
		Vector3(0.0, 0.10, 0.02), Vector3.ZERO],
	"lanca": ["lanca.glb", "hand_r", 2.05,
		Vector3(0.0, -0.70, 0.0), Vector3(0.0, 0.0, 6.0)],
	"mochila": ["mochila_mercador.glb", "spine_03", 0.50,
		Vector3(0.0, 0.05, -0.16), Vector3(10.0, 0.0, 0.0)],
	"chapeu_palha": ["chapeu_palha.glb", "head", 0.22,
		Vector3(0.0, 0.11, 0.0), Vector3(6.0, 0.0, 0.0)],
	"martelo": ["martelo_ferreiro.glb", "hand_r", 0.72,
		Vector3(0.0, -0.12, 0.0), Vector3(0.0, 0.0, 12.0)],
}

## Acessório por função de NPC. Silhueta própria sem gerar um corpo por função:
## o Pai apontou que guarda, mercador e aldeão eram o mesmo modelo recolorido.
const POR_FUNCAO_NPC := {
	"guarda": ["elmo_guarda", "lanca"],
	"mercador": ["mochila"],
	"aldeao": ["chapeu_palha"],
	"ferreiro": ["martelo"],
}

## Quais variantes de inimigo carregam o quê.
const POR_VARIANTE := {
	"elfa_arqueira": ["arco", "aljava"],
	"elfa_sombria": ["arco", "aljava"],
	"elfa_matriarca": ["cajado"],
	"maga_fogo": ["cajado"],
	"elfa_maga": ["cajado"],
}

static func tem(nome: String) -> bool:
	var d: Array = ACESSORIOS.get(nome, [])
	return d.size() == 5 and ResourceLoader.exists("%s/%s" % [PASTA, d[0]])

## Pendura os acessórios de uma FUNÇÃO de NPC.
static func equipar_npc(modelo: Node3D, funcao: String) -> int:
	return _pendurar(modelo, POR_FUNCAO_NPC.get(funcao, []))

## Pendura os acessórios da variante no esqueleto. Devolve quantos entraram.
static func equipar(modelo: Node3D, variante: String) -> int:
	return _pendurar(modelo, POR_VARIANTE.get(variante, []))

static func _pendurar(modelo: Node3D, lista: Array) -> int:
	if lista.is_empty() or modelo == null:
		return 0
	var esqueleto := modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto == null:
		return 0
	var postos := 0
	for nome in lista:
		if not tem(str(nome)):
			continue
		var d: Array = ACESSORIOS[nome]
		var osso := str(d[1])
		if esqueleto.find_bone(osso) < 0:
			continue
		var ponto := BoneAttachment3D.new()
		ponto.name = "Acessorio_%s" % nome
		ponto.bone_name = osso
		esqueleto.add_child(ponto)
		var peca := ModelLib.carregar("%s/%s" % [PASTA, d[0]], float(d[2]))
		peca.position = d[3]
		peca.rotation_degrees = d[4]
		# O acessório some antes do corpo: é detalhe, não silhueta.
		for mi in peca.find_children("*", "MeshInstance3D", true, false):
			var g := mi as GeometryInstance3D
			g.visibility_range_end = 40.0
			g.visibility_range_end_margin = 8.0
		ponto.add_child(peca)
		postos += 1
	return postos

static func inventario() -> Dictionary:
	var com := []
	var sem := []
	for nome in ACESSORIOS:
		if tem(nome):
			com.append(nome)
		else:
			sem.append(nome)
	return {"total": ACESSORIOS.size(), "com_arte": com, "sem_arte": sem}
