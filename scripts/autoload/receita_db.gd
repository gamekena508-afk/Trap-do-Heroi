extends Node
## Receitas do ferreiro: descoberta, materiais por categoria, prévia do item
## final, progressão do ferreiro e ligação com bioma, monstro e missão.

signal receita_descoberta(id: String)
signal ferreiro_subiu(nivel: int)
signal forjado(id: String, item: Dictionary)

## Categorias de material que o jogo distingue.
const CATEGORIAS := {
	"sucata": "Sucata",
	"couro": "Couro",
	"osso": "Osso",
	"cristal": "Estilhaço de Cristal",
	"escama": "Escama de Dragão",
	"madeira": "Madeira",
	"resina": "Resina",
}

## Preço de venda por unidade no mercador (ordem do Pai, 2026-08-26: o que se
## colhe na floresta tem de ser vendido na cidade).
const PRECO_MATERIAL := {
	"sucata": 6, "couro": 9, "osso": 7,
	"cristal": 22, "escama": 45, "madeira": 4, "resina": 12,
}

func preco_material(categoria: String) -> int:
	return int(PRECO_MATERIAL.get(categoria, 5))

const RECEITAS := [
	{
		"id": "espada_ferro", "nome": "Espada de Ferro", "tipo": "arma",
		"raridade": 1, "nivel_ferreiro": 1,
		"custo": {"sucata": 4}, "ouro": 40,
		"descoberta": "inicial",
		"resumo": "Lâmina simples, mas confiável.",
	},
	{
		"id": "couraça_couro", "nome": "Couraça de Couro", "tipo": "torso",
		"raridade": 1, "nivel_ferreiro": 1,
		"custo": {"couro": 3, "sucata": 2}, "ouro": 35,
		"descoberta": "inicial",
		"resumo": "Leve, aguenta mordida de rato.",
	},
	{
		"id": "elmo_osso", "nome": "Elmo de Osso", "tipo": "elmo",
		"raridade": 2, "nivel_ferreiro": 2,
		"custo": {"osso": 4, "couro": 2}, "ouro": 90,
		"descoberta": "matar:goblin",
		"resumo": "Os goblins usam. Funciona.",
	},
	{
		"id": "escudo_cristal", "nome": "Escudo de Cristal", "tipo": "escudo",
		"raridade": 2, "nivel_ferreiro": 2,
		"custo": {"cristal": 3, "sucata": 4}, "ouro": 140,
		"descoberta": "regiao:vila",
		"resumo": "Reflete o brilho do anel protetor.",
	},
	{
		"id": "lamina_caos", "nome": "Lâmina do Caos", "tipo": "arma",
		"raridade": 3, "nivel_ferreiro": 3,
		"custo": {"sucata": 8, "cristal": 4, "osso": 4}, "ouro": 400,
		"descoberta": "matar:cavaleiro_caos",
		"resumo": "Feita do que sobrou do cavaleiro.",
	},
	{
		"id": "peitoral_dragao", "nome": "Peitoral de Escamas", "tipo": "torso",
		"raridade": 3, "nivel_ferreiro": 4,
		"custo": {"escama": 6, "couro": 4}, "ouro": 800,
		"descoberta": "matar:vharkul",
		"resumo": "O que protegia o dragão agora protege você.",
	},
	{
		"id": "arco_teixo", "nome": "Arco de Teixo", "tipo": "arma",
		"raridade": 1, "nivel_ferreiro": 1,
		"custo": {"madeira": 6, "resina": 2}, "ouro": 60,
		"descoberta": "coletar:madeira",
		"resumo": "Feito da madeira boa da floresta.",
	},
	{
		"id": "escudo_carvalho", "nome": "Escudo de Carvalho", "tipo": "escudo",
		"raridade": 1, "nivel_ferreiro": 1,
		"custo": {"madeira": 8, "sucata": 2}, "ouro": 45,
		"descoberta": "coletar:madeira",
		"resumo": "Pesado, mas segura machado.",
	},
	{
		"id": "pocao_forte", "nome": "Poção Reforçada", "tipo": "pocao",
		"raridade": 1, "nivel_ferreiro": 1,
		"custo": {"cristal": 1}, "ouro": 25,
		"descoberta": "quest:2",
		"resumo": "Cura mais e cabe no cinto.",
	},
]

## Qual material cada inimigo derruba.
const DROP_POR_BASE := {
	"rato": "osso",
	"goblin": "couro",
	"cavaleiro": "sucata",
	"dragao_jovem": "escama",
	"dragao_anciao": "escama",
}

var nivel_ferreiro := 1
var xp_ferreiro := 0
var descobertas := {}

func _ready() -> void:
	resetar()
	EventBus.inimigo_morto.connect(_ao_matar)
	QuestDB.concluida.connect(_ao_quest)

func resetar() -> void:
	nivel_ferreiro = 1
	xp_ferreiro = 0
	descobertas.clear()
	for r in RECEITAS:
		if str(r.get("descoberta", "")) == "inicial":
			descobertas[str(r["id"])] = true

func definicao(id: String) -> Dictionary:
	for r in RECEITAS:
		if str(r["id"]) == id:
			return r
	return {}

func conhecida(id: String) -> bool:
	return descobertas.has(id)

func descobrir(id: String) -> void:
	if descobertas.has(id) or definicao(id).is_empty():
		return
	descobertas[id] = true
	receita_descoberta.emit(id)
	EventBus.toast.emit("Nova receita: %s" % str(definicao(id)["nome"]),
		Color("e8b23a"))

func xp_para_subir() -> int:
	return 80 * nivel_ferreiro

## Motivo textual quando não dá para forjar — nada de botão morto sem explicação.
func impedimento(id: String) -> String:
	var r := definicao(id)
	if r.is_empty():
		return "Receita desconhecida."
	if not conhecida(id):
		return "Você ainda não aprendeu esta receita."
	if nivel_ferreiro < int(r.get("nivel_ferreiro", 1)):
		return "Precisa de ferreiro nível %d." % int(r["nivel_ferreiro"])
	if GameState.ouro < int(r.get("ouro", 0)):
		return "Faltam %d de ouro." % (int(r["ouro"]) - GameState.ouro)
	for cat in r.get("custo", {}):
		var precisa := int(r["custo"][cat])
		var tem := contar_material(str(cat))
		if tem < precisa:
			return "Faltam %d de %s." % [precisa - tem, CATEGORIAS.get(cat, cat)]
	if InventoryManager.espacos_livres() <= 0:
		return "Mochila cheia."
	return ""

func pode_forjar(id: String) -> bool:
	return impedimento(id).is_empty()

## Prévia do item que sairá, sem gerar nada nem gastar recurso.
func previa(id: String) -> Dictionary:
	var r := definicao(id)
	if r.is_empty():
		return {}
	var item := ItemDB.gerar_item(str(r["tipo"]), int(r.get("raridade", 0)))
	item["nome"] = str(r["nome"])
	return item

func forjar(id: String) -> Dictionary:
	var motivo := impedimento(id)
	if not motivo.is_empty():
		EventBus.toast.emit(motivo, Color("c9463d"))
		AudioManager.sfx("hit")
		return {}
	var r := definicao(id)
	GameState.ganhar_ouro(-int(r.get("ouro", 0)))
	for cat in r.get("custo", {}):
		gastar_material(str(cat), int(r["custo"][cat]))
	var item := ItemDB.gerar_item(str(r["tipo"]), int(r.get("raridade", 0)))
	item["nome"] = str(r["nome"])
	if str(r["tipo"]) == "pocao":
		GameState.pocoes += 2
		EventBus.pocoes_mudou.emit(GameState.pocoes)
	else:
		InventoryManager.adicionar(item)
	xp_ferreiro += 10 * int(r.get("nivel_ferreiro", 1))
	while xp_ferreiro >= xp_para_subir() and nivel_ferreiro < 5:
		xp_ferreiro -= xp_para_subir()
		nivel_ferreiro += 1
		ferreiro_subiu.emit(nivel_ferreiro)
		EventBus.toast.emit("O ferreiro melhorou: nível %d" % nivel_ferreiro,
			Color("e8b23a"))
	forjado.emit(id, item)
	AudioManager.sfx("bau")
	return item

# ------------------------------------------------------------- materiais

func contar_material(categoria: String) -> int:
	var t := 0
	for it in InventoryManager.mochila:
		if it != null and str(it.get("tipo", "")) == "material" \
				and str(it.get("categoria", "sucata")) == categoria:
			t += int(it.get("qtd", 1))
	return t

func gastar_material(categoria: String, quantidade: int) -> bool:
	if contar_material(categoria) < quantidade:
		return false
	var falta := quantidade
	for i in InventoryManager.TAM:
		var it = InventoryManager.mochila[i]
		if it == null or str(it.get("tipo", "")) != "material":
			continue
		if str(it.get("categoria", "sucata")) != categoria:
			continue
		var gasto: int = mini(int(it.get("qtd", 1)), falta)
		it["qtd"] = int(it.get("qtd", 1)) - gasto
		falta -= gasto
		if int(it["qtd"]) <= 0:
			InventoryManager.mochila[i] = null
		if falta <= 0:
			break
	EventBus.materiais_mudou.emit(InventoryManager.contar_materiais())
	return true

func material(categoria: String, quantidade: int = 1) -> Dictionary:
	return {
		"id": -1, "tipo": "material", "categoria": categoria,
		"raridade": 0, "qtd": quantidade, "nivel_up": 0,
		"nome": CATEGORIAS.get(categoria, categoria),
	}

func categoria_de(base: String) -> String:
	return str(DROP_POR_BASE.get(base, "sucata"))

# ------------------------------------------------------------- descobertas

func _ao_matar(_xp: int, _ouro: int, _pos: Vector3, variante: String) -> void:
	for r in RECEITAS:
		var chave := str(r.get("descoberta", ""))
		if chave.begins_with("matar:") and variante.contains(chave.substr(6)):
			descobrir(str(r["id"]))

## Receita que se aprende ao colher um material pela primeira vez.
func descobrir_por_coleta(categoria: String) -> void:
	for r in RECEITAS:
		if str(r.get("descoberta", "")) == "coletar:%s" % categoria:
			descobrir(str(r["id"]))

func _ao_quest(id: int) -> void:
	for r in RECEITAS:
		var chave := str(r.get("descoberta", ""))
		if chave == "quest:%d" % id:
			descobrir(str(r["id"]))

func descobrir_por_regiao(regiao: String) -> void:
	for r in RECEITAS:
		if str(r.get("descoberta", "")) == "regiao:%s" % regiao:
			descobrir(str(r["id"]))

# ------------------------------------------------------------ persistência

func para_dicionario() -> Dictionary:
	return {"nivel": nivel_ferreiro, "xp": xp_ferreiro,
		"descobertas": descobertas.keys()}

func de_dicionario(d: Dictionary) -> void:
	if typeof(d) != TYPE_DICTIONARY:
		return
	resetar()
	# Migração: save sem ferreiro mantém o nível inicial e as receitas básicas.
	nivel_ferreiro = int(d.get("nivel", 1))
	xp_ferreiro = int(d.get("xp", 0))
	for k in d.get("descobertas", []):
		descobertas[str(k)] = true
