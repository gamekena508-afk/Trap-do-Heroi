extends Node
## Missões: aceitar/recusar, pré-requisitos, etapas encadeadas, recompensa com
## prévia, diário por estado e persistência de cada etapa.

signal disponivel(id: int)
signal aceita(id: int)
signal recusada(id: int)
signal etapa_avancou(id: int, etapa: int, atual: int, meta: int)
signal concluida(id: int)

const DISPONIVEL := "disponivel"
const ATIVA := "ativa"
const CONCLUIDA := "done"
const RECUSADA := "recusada"

## Cada etapa: tipo em {matar, coletar, descobrir, falar, chefe}.
const QUESTS := [
	{
		"id": 1, "titulo": "Praga de Ratos", "regiao": "floresta", "historia": false,
		"resumo": "Os ratos saíram do subterrâneo e cercaram as hortas.",
		"prereq": [],
		"etapas": [
			{"tipo": "matar", "chave": "rato", "meta": 8,
				"desc": "Mate 8 ratos na floresta"},
			{"tipo": "falar", "chave": "guarda", "meta": 1,
				"desc": "Avise o Guarda Rui"},
		],
		"recompensa": {"ouro": 100, "pocoes": 1},
	},
	{
		"id": 2, "titulo": "Dentes pra Ferreiro", "regiao": "vila", "historia": false,
		"resumo": "Brunno precisa de material para reforjar as lâminas da guarda.",
		"prereq": [],
		"etapas": [
			{"tipo": "coletar", "chave": "material", "meta": 5,
				"desc": "Colete 5 materiais de forja"},
			{"tipo": "falar", "chave": "ferreiro", "meta": 1,
				"desc": "Entregue ao Ferreiro Brunno"},
		],
		"recompensa": {"pocoes": 3, "materiais": 0},
	},
	{
		"id": 3, "titulo": "O Acampamento", "regiao": "floresta", "historia": false,
		"resumo": "Alguma coisa organizou os monstros em acampamento.",
		"prereq": [1],
		"etapas": [
			{"tipo": "chefe", "chave": "", "meta": 1,
				"desc": "Derrote um chefe na floresta"},
		],
		"recompensa": {"ouro": 250, "item": {"tipo": "arma", "raridade": 2}},
	},
	{
		"id": 4, "titulo": "Sombra na Clareira", "regiao": "floresta", "historia": true,
		"resumo": "O Cavaleiro do Caos guarda o caminho para o sul.",
		"prereq": [3],
		"etapas": [
			{"tipo": "descobrir", "chave": "clareira", "meta": 1,
				"desc": "Encontre a clareira"},
			{"tipo": "matar", "chave": "cavaleiro_caos", "meta": 1,
				"desc": "Derrote o Cavaleiro do Caos"},
		],
		"recompensa": {"ouro": 500, "item": {"tipo": "escudo", "raridade": 2}},
	},
	{
		"id": 5, "titulo": "Vharkul", "regiao": "floresta", "historia": true,
		"resumo": "O Dragão Ancião rachou o primeiro cristal de Carvalho.",
		"prereq": [4],
		"etapas": [
			{"tipo": "matar", "chave": "vharkul", "meta": 1,
				"desc": "Derrote o Dragão Ancião"},
		],
		"recompensa": {"ouro": 1500, "item": {"tipo": "arma", "raridade": 3}},
	},
]

var estados := {}   ## id -> {"estado": ..., "etapa": int, "progresso": int}

func _ready() -> void:
	resetar()
	EventBus.inimigo_morto.connect(_ao_matar)
	EventBus.item_pegado.connect(_ao_pegar)
	Exploracao.ponto_descoberto.connect(_ao_descobrir)

func resetar() -> void:
	estados.clear()
	for q in QUESTS:
		estados[int(q["id"])] = {"estado": DISPONIVEL, "etapa": 0, "progresso": 0}
	# A primeira já começa aceita para não deixar o jogador sem rumo.
	estados[1]["estado"] = ATIVA
	_espelhar()

func definicao(id: int) -> Dictionary:
	for q in QUESTS:
		if int(q["id"]) == id:
			return q
	return {}

func titulo_de(id: int) -> String:
	return str(definicao(id).get("titulo", "Missão %d" % id))

func estado_de(id: int) -> String:
	return str(estados.get(id, {}).get("estado", DISPONIVEL))

func pode_aceitar(id: int) -> bool:
	if estado_de(id) not in [DISPONIVEL, RECUSADA]:
		return false
	for pre in definicao(id).get("prereq", []):
		if estado_de(int(pre)) != CONCLUIDA:
			return false
	return true

func aceitar(id: int) -> bool:
	if not pode_aceitar(id):
		return false
	estados[id]["estado"] = ATIVA
	estados[id]["etapa"] = 0
	estados[id]["progresso"] = 0
	aceita.emit(id)
	EventBus.toast.emit("Missão aceita: %s" % titulo_de(id), Color("e8b23a"))
	_espelhar()
	return true

func recusar(id: int) -> bool:
	if estado_de(id) != DISPONIVEL:
		return false
	estados[id]["estado"] = RECUSADA
	recusada.emit(id)
	_espelhar()
	return true

func etapa_atual(id: int) -> Dictionary:
	var q := definicao(id)
	var etapas: Array = q.get("etapas", [])
	var i := int(estados.get(id, {}).get("etapa", 0))
	if i < 0 or i >= etapas.size():
		return {}
	return etapas[i]

## Id da missão ativa, ou -1. O minimapa precisa disto para apontar o objetivo:
## sem um alvo, o marcador de prioridade não tem para onde apontar.
func quest_ativa_id() -> int:
	for q in QUESTS:
		if estado_de(int(q["id"])) == ATIVA:
			return int(q["id"])
	return -1

func objetivo_ativo() -> String:
	for q in QUESTS:
		var id := int(q["id"])
		if estado_de(id) != ATIVA:
			continue
		var e := etapa_atual(id)
		if e.is_empty():
			continue
		return "%s — %s (%d/%d)" % [titulo_de(id), str(e.get("desc", "")),
			int(estados[id]["progresso"]), int(e.get("meta", 1))]
	return "Sem missão ativa"

## Prévia legível da recompensa, usada no diário antes de aceitar.
func previa_recompensa(id: int) -> String:
	var r: Dictionary = definicao(id).get("recompensa", {})
	var partes: Array[String] = []
	if int(r.get("ouro", 0)) > 0:
		partes.append("%d ouro" % int(r["ouro"]))
	if int(r.get("pocoes", 0)) > 0:
		partes.append("%d poções" % int(r["pocoes"]))
	if r.has("item"):
		var it: Dictionary = r["item"]
		partes.append(ItemDB.nome_completo(str(it.get("tipo", "arma")),
			int(it.get("raridade", 0))))
	return " · ".join(partes) if partes.size() > 0 else "—"

# ------------------------------------------------------------------ progresso

func _avancar(id: int, tipo: String, chave: String, quanto: int = 1) -> void:
	if estado_de(id) != ATIVA:
		return
	var e := etapa_atual(id)
	if e.is_empty() or str(e.get("tipo", "")) != tipo:
		return
	var esperada := str(e.get("chave", ""))
	if esperada != "" and not chave.contains(esperada) and esperada != chave:
		return
	estados[id]["progresso"] = int(estados[id]["progresso"]) + quanto
	var meta := int(e.get("meta", 1))
	etapa_avancou.emit(id, int(estados[id]["etapa"]),
		int(estados[id]["progresso"]), meta)
	EventBus.quest_progresso.emit(id, int(estados[id]["progresso"]), meta, titulo_de(id))
	if int(estados[id]["progresso"]) >= meta:
		_proxima_etapa(id)

func _proxima_etapa(id: int) -> void:
	var etapas: Array = definicao(id).get("etapas", [])
	estados[id]["etapa"] = int(estados[id]["etapa"]) + 1
	estados[id]["progresso"] = 0
	if int(estados[id]["etapa"]) >= etapas.size():
		_concluir(id)
	else:
		EventBus.toast.emit("Etapa concluída: %s" % titulo_de(id), Color("7ab648"))
		_espelhar()

func _concluir(id: int) -> void:
	estados[id]["estado"] = CONCLUIDA
	var r: Dictionary = definicao(id).get("recompensa", {})
	if int(r.get("ouro", 0)) > 0:
		GameState.ganhar_ouro(int(r["ouro"]))
	if int(r.get("pocoes", 0)) > 0:
		GameState.pocoes += int(r["pocoes"])
		EventBus.pocoes_mudou.emit(GameState.pocoes)
	if r.has("item"):
		var it: Dictionary = r["item"]
		InventoryManager.adicionar(ItemDB.gerar_item(str(it.get("tipo", "arma")),
			int(it.get("raridade", 1))))
	concluida.emit(id)
	EventBus.toast.emit("Missão concluída: %s" % titulo_de(id), Color("e8b23a"))
	AudioManager.sfx("levelup")
	# libera as que dependiam dela
	for q in QUESTS:
		var outro := int(q["id"])
		if estado_de(outro) == DISPONIVEL and pode_aceitar(outro):
			disponivel.emit(outro)
	_espelhar()

func _ao_matar(_xp: int, _ouro: int, _pos: Vector3, variante: String) -> void:
	var cfg := EnemyDB.get_config(variante)
	for q in QUESTS:
		var id := int(q["id"])
		_avancar(id, "matar", variante)
		if bool(cfg.get("chefe", false)):
			_avancar(id, "chefe", "")

func _ao_pegar(item: Dictionary) -> void:
	for q in QUESTS:
		_avancar(int(q["id"]), "coletar", str(item.get("tipo", "")))

func _ao_descobrir(chave: String) -> void:
	for q in QUESTS:
		_avancar(int(q["id"]), "descobrir", chave)

## Chamado pelo diálogo quando o NPC certo é procurado.
func reportar_conversa(tipo_npc: String) -> void:
	for q in QUESTS:
		_avancar(int(q["id"]), "falar", tipo_npc)

# ---------------------------------------------------------------- persistência

## Mantém `GameState.quests` em espelho para o código antigo continuar lendo.
func _espelhar() -> void:
	GameState.quests.clear()
	for id in estados:
		GameState.quests[id] = estados[id]["estado"]

func para_dicionario() -> Dictionary:
	return {"estados": estados}

func de_dicionario(d: Dictionary) -> void:
	if typeof(d) != TYPE_DICTIONARY:
		return
	resetar()
	var carregado = d.get("estados", null)
	if typeof(carregado) != TYPE_DICTIONARY:
		# Migração: save antigo guardava só id -> "ativa"/"done".
		var legado = d.get("quests", null)
		if typeof(legado) == TYPE_DICTIONARY:
			for k in legado:
				var id := int(k)
				if estados.has(id):
					estados[id]["estado"] = str(legado[k])
		_espelhar()
		return
	for k in carregado:
		var id := int(k)
		if not estados.has(id):
			continue
		var e = carregado[k]
		if typeof(e) == TYPE_DICTIONARY:
			estados[id]["estado"] = str(e.get("estado", DISPONIVEL))
			estados[id]["etapa"] = int(e.get("etapa", 0))
			estados[id]["progresso"] = int(e.get("progresso", 0))
		else:
			estados[id]["estado"] = str(e)
	_espelhar()
