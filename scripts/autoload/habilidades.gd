extends Node
## Árvore de habilidades (§13).
##
## O documento do Pai cobra "progressão de atributos com decisões reais, não só
## números subindo". Número subindo não é decisão: se todo nó acaba comprado, a
## escolha é só a ORDEM. Então esta árvore tem duas travas de verdade:
##
## 1. **Ápice exclusivo.** Cada ramo termina num ápice; comprar um **tranca os
##    outros dois para sempre naquela partida**. É a escolha que define a build.
## 2. **Orçamento fechado.** Pontos só vêm de nível, e o total possível é menor
##    que o custo da árvore inteira. MEDIDO pelo caso `habilidades` do
##    `HERO_MUNDO`: **35 pontos no nível 30 contra 42 de custo**. Dá para fechar
##    dois ramos, não três.
##
##    ⚠️ A primeira versão desta tabela custava 27 e o docstring afirmava 39 —
##    número que eu nunca calculei. O teste derrubou a afirmação. Por isso o caso
##    compara `pontos_totais()` com `custo_total_arvore()` de verdade: se alguém
##    afrouxar a curva ou baratear um nó, a bateria quebra na hora.
##
## Respec existe, custa ouro e **não devolve o ápice**: desfazer a build inteira
## de graça transformaria a decisão em enfeite.

signal ponto_gasto(id: String)
signal apice_escolhido(id: String)
signal pontos_mudaram(disponiveis: int)

const RAMOS := {
	"lamina": "Lâmina",
	"guarda": "Guarda",
	"trilha": "Trilha",
}

## id -> { ramo, nome, descricao, custo, nivel_min, requer, apice, efeito }
##
## `efeito` é um par [chave, valor] somado em `bonus()`. Chave nova só entra
## aqui e em quem lê — nunca espalhada por `if` no código de jogo.
const NOS := {
	# ------------------------------------------------------------- lâmina
	"lam_1": {"ramo": "lamina", "nome": "Fio Afiado", "custo": 1, "nivel_min": 2,
		"requer": [], "apice": false, "descricao": "+8 % de dano em golpe corpo a corpo.",
		"efeito": ["dano_pct", 0.08]},
	"lam_2": {"ramo": "lamina", "nome": "Terceiro Golpe", "custo": 3, "nivel_min": 5,
		"requer": ["lam_1"], "apice": false, "descricao": "O fim do combo bate 25 % mais forte.",
		"efeito": ["dano_final_combo_pct", 0.25]},
	"lam_3": {"ramo": "lamina", "nome": "Corte Profundo", "custo": 4, "nivel_min": 9,
		"requer": ["lam_2"], "apice": false, "descricao": "+12 % de chance de crítico.",
		"efeito": ["critico_pct", 0.12]},
	"lam_apice": {"ramo": "lamina", "nome": "Execução", "custo": 6, "nivel_min": 14,
		"requer": ["lam_3"], "apice": true,
		"descricao": "Inimigo abaixo de 20 % de vida morre de um golpe. Tranca os outros ápices.",
		"efeito": ["execucao_limite", 0.20]},

	# ------------------------------------------------------------- guarda
	"gua_1": {"ramo": "guarda", "nome": "Couro Curtido", "custo": 1, "nivel_min": 2,
		"requer": [], "apice": false, "descricao": "+15 % de vida máxima.",
		"efeito": ["hp_pct", 0.15]},
	"gua_2": {"ramo": "guarda", "nome": "Pé Firme", "custo": 3, "nivel_min": 5,
		"requer": ["gua_1"], "apice": false, "descricao": "Leva 20 % menos dano enquanto bloqueia.",
		"efeito": ["reducao_bloqueio_pct", 0.20]},
	"gua_3": {"ramo": "guarda", "nome": "Leitura", "custo": 4, "nivel_min": 9,
		"requer": ["gua_2"], "apice": false, "descricao": "Janela de aparo 40 % maior.",
		"efeito": ["janela_aparo_pct", 0.40]},
	"gua_apice": {"ramo": "guarda", "nome": "Contragolpe", "custo": 6, "nivel_min": 14,
		"requer": ["gua_3"], "apice": true,
		"descricao": "Aparo devolve 60 % do dano ao atacante. Tranca os outros ápices.",
		"efeito": ["contragolpe_pct", 0.60]},

	# ------------------------------------------------------------- trilha
	"tri_1": {"ramo": "trilha", "nome": "Passo Leve", "custo": 1, "nivel_min": 2,
		"requer": [], "apice": false, "descricao": "Esquiva recarrega 20 % mais rápido.",
		"efeito": ["cd_esquiva_pct", -0.20]},
	"tri_2": {"ramo": "trilha", "nome": "Mão de Lenhador", "custo": 3, "nivel_min": 5,
		"requer": ["tri_1"], "apice": false, "descricao": "Colheita rende +1 material.",
		"efeito": ["colheita_extra", 1.0]},
	"tri_3": {"ramo": "trilha", "nome": "Faro de Mercado", "custo": 4, "nivel_min": 9,
		"requer": ["tri_2"], "apice": false, "descricao": "+25 % de ouro por venda e por inimigo.",
		"efeito": ["ouro_pct", 0.25]},
	"tri_apice": {"ramo": "trilha", "nome": "Segundo Fôlego", "custo": 6, "nivel_min": 14,
		"requer": ["tri_3"], "apice": true,
		"descricao": "Uma vez por descanso, sobrevive a um golpe fatal com 1 de vida. Tranca os outros ápices.",
		"efeito": ["segundo_folego", 1.0]},
}

const CUSTO_RESPEC := 250

var comprados: Dictionary = {}      ## id -> true
var apice: String = ""              ## ápice escolhido nesta partida
var pontos_gastos: int = 0

func _ready() -> void:
	EventBus.level_up.connect(func(_n): pontos_mudaram.emit(disponiveis()))

# --------------------------------------------------------------- orçamento

## 1 ponto por nível a partir do 2, +1 extra a cada 5 níveis.
## MEDIDO: nível 30 dá **35** pontos; a árvore inteira custa **42**.
## (A frase anterior aqui dizia 34 e 39 — dois números que eu nunca calculei.)
func pontos_totais() -> int:
	var n: int = GameState.nivel
	if n < 2:
		return 0
	return (n - 1) + int(n / 5)

func custo_total_arvore() -> int:
	var t := 0
	for id in NOS:
		t += int(NOS[id]["custo"])
	return t

func disponiveis() -> int:
	return maxi(pontos_totais() - pontos_gastos, 0)

# ----------------------------------------------------------------- compra

## Por que este nó não pode ser comprado agora. String vazia = pode.
func motivo_bloqueio(id: String) -> String:
	if not NOS.has(id):
		return "nó inexistente"
	if comprados.has(id):
		return "já comprado"
	var no: Dictionary = NOS[id]
	if GameState.nivel < int(no["nivel_min"]):
		return "exige nível %d" % int(no["nivel_min"])
	for req in no["requer"]:
		if not comprados.has(req):
			return "exige %s" % str(NOS[req]["nome"])
	if bool(no["apice"]) and apice != "" and apice != id:
		return "ápice já escolhido: %s" % str(NOS[apice]["nome"])
	if disponiveis() < int(no["custo"]):
		return "faltam pontos (%d de %d)" % [disponiveis(), int(no["custo"])]
	return ""

func pode_comprar(id: String) -> bool:
	return motivo_bloqueio(id) == ""

func comprar(id: String) -> bool:
	if not pode_comprar(id):
		return false
	var no: Dictionary = NOS[id]
	comprados[id] = true
	pontos_gastos += int(no["custo"])
	if bool(no["apice"]):
		apice = id
		apice_escolhido.emit(id)
		EventBus.toast.emit("Caminho escolhido: %s" % str(no["nome"]), Color("e8c66a"))
	ponto_gasto.emit(id)
	pontos_mudaram.emit(disponiveis())
	return true

## Respec: devolve os pontos dos nós comuns e cobra ouro.
## **Não** devolve o ápice — a decisão que define a build tem de doer.
func respec() -> bool:
	if GameState.ouro < CUSTO_RESPEC:
		return false
	if comprados.is_empty():
		return false
	GameState.ganhar_ouro(-CUSTO_RESPEC)
	var mantidos := {}
	var gasto := 0
	for id in comprados:
		if bool(NOS[id]["apice"]):
			mantidos[id] = true
			gasto += int(NOS[id]["custo"])
	comprados = mantidos
	pontos_gastos = gasto
	pontos_mudaram.emit(disponiveis())
	EventBus.toast.emit("Habilidades redistribuídas", Color("9fd6e8"))
	return true

# ----------------------------------------------------------------- efeito

## Soma de todos os efeitos comprados para uma chave. Zero quando ninguém dá.
func bonus(chave: String) -> float:
	var t := 0.0
	for id in comprados:
		var ef: Array = NOS[id]["efeito"]
		if str(ef[0]) == chave:
			t += float(ef[1])
	return t

func tem(chave: String) -> bool:
	return bonus(chave) != 0.0

# ------------------------------------------------------------------ save

func resetar() -> void:
	comprados = {}
	apice = ""
	pontos_gastos = 0
	pontos_mudaram.emit(disponiveis())

func para_dicionario() -> Dictionary:
	return {"comprados": comprados.keys(), "apice": apice, "gastos": pontos_gastos}

func de_dicionario(d: Dictionary) -> void:
	# MIGRAÇÃO: save antigo não tem esta chave. Sem o `typeof`, um save v1
	# entraria com `comprados` nulo e a árvore quebraria na primeira leitura.
	if typeof(d) != TYPE_DICTIONARY:
		resetar()
		return
	comprados = {}
	var lista = d.get("comprados", [])
	if typeof(lista) == TYPE_ARRAY:
		for id in lista:
			if NOS.has(str(id)):
				comprados[str(id)] = true
	apice = str(d.get("apice", ""))
	if apice != "" and not NOS.has(apice):
		apice = ""
	# O gasto é RECALCULADO, nunca confiado: um save adulterado daria pontos
	# infinitos, e recomputar da lista custa nada.
	pontos_gastos = 0
	for id in comprados:
		pontos_gastos += int(NOS[id]["custo"])
	pontos_mudaram.emit(disponiveis())
