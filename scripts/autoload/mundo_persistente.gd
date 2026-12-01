extends Node
## Mundo vivo persistente: seed, chunks visitados, baús, recursos, acampamentos,
## hordas, bosses por região e alterações de cidade.
##
## A simulação distante roda por passos de tempo do relógio do mundo, não por
## quadro: um acampamento longe evolui do mesmo jeito com o jogador presente ou
## do outro lado do mapa. Nada é apagado por conveniência — só por regra.

signal acampamento_mudou(chave: String)
signal horda_criada(id: int)
signal horda_chegou(id: int, alvo: String)
signal horda_dispersada(id: int)

const VERSAO_GERADOR := 1
const PASSO_SIMULACAO := 0.25          ## horas de jogo por passo
const CHUNK := 40.0
const RAIO_SIMULACAO_PROXIMA := 120.0  ## além disso, só simulação de dados

var seed_mundo := 0
var versao_gerador := VERSAO_GERADOR
var chunks_visitados := {}     ## "regiao|cx,cz" -> true
var baus_abertos := {}         ## chave -> true
var recursos_coletados := {}   ## chave -> true
var acampamentos := {}         ## chave -> Dictionary
var hordas := []               ## Array[Dictionary]
var bosses_derrotados := {}    ## variante|regiao -> true
var alteracoes_cidade := {}    ## chave -> valor

var _proximo_id_horda := 1
var _acumulado := 0.0
var _hora_anterior := -1.0

func _ready() -> void:
	RelogioMundo.hora_mudou.connect(_ao_passar_hora)

func nova(seed_valor: int) -> void:
	seed_mundo = seed_valor
	versao_gerador = VERSAO_GERADOR
	chunks_visitados.clear()
	baus_abertos.clear()
	recursos_coletados.clear()
	acampamentos.clear()
	hordas.clear()
	bosses_derrotados.clear()
	alteracoes_cidade.clear()
	_proximo_id_horda = 1
	_semear_acampamentos()

## Acampamentos nascem do seed: mesma semente, mesmos lugares, sempre.
func _semear_acampamentos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_mundo * 7919 + 13
	for i in 6:
		var ang := rng.randf() * TAU
		var raio := rng.randf_range(90.0, 300.0)
		var chave := "acamp_%d" % i
		acampamentos[chave] = {
			"chave": chave,
			"regiao": "floresta",
			"pos": [sin(ang) * raio, cos(ang) * raio],
			"nivel": 1,
			"populacao": rng.randi_range(3, 6),
			"recursos": 0.0,
			"destruido": false,
			"subacampamento_de": "",
		}

# ---------------------------------------------------------------- registros

func chave_chunk(regiao: String, c: Vector2i) -> String:
	return "%s|%d,%d" % [regiao, c.x, c.y]

func marcar_chunk(regiao: String, c: Vector2i) -> void:
	chunks_visitados[chave_chunk(regiao, c)] = true

func chunk_visitado(regiao: String, c: Vector2i) -> bool:
	return chunks_visitados.has(chave_chunk(regiao, c))

func abrir_bau(chave: String) -> void:
	baus_abertos[chave] = true

func bau_aberto(chave: String) -> bool:
	return baus_abertos.has(chave)

func coletar_recurso(chave: String) -> void:
	recursos_coletados[chave] = true

func recurso_coletado(chave: String) -> bool:
	return recursos_coletados.has(chave)

func registrar_boss(variante: String, regiao: String) -> void:
	bosses_derrotados["%s|%s" % [variante, regiao]] = true

func boss_derrotado(variante: String, regiao: String) -> bool:
	return bosses_derrotados.has("%s|%s" % [variante, regiao])

func alterar_cidade(chave: String, valor) -> void:
	alteracoes_cidade[chave] = valor

## Marca genérica de partida (cinemática já vista, evento já disparado).
## Vive no mesmo dicionário de `alteracoes_cidade` porque ele já é salvo,
## carregado e limpo em `nova()` — criar um segundo saco seria mais uma coisa
## para alguém esquecer de persistir.
func gravar_marca(chave: String, valor) -> void:
	alteracoes_cidade["marca|%s" % chave] = valor

func ler_marca(chave: String, padrao = false):
	return alteracoes_cidade.get("marca|%s" % chave, padrao)

# -------------------------------------------------------- acampamentos

func destruir_acampamento(chave: String) -> void:
	if not acampamentos.has(chave):
		return
	acampamentos[chave]["destruido"] = true
	acampamentos[chave]["populacao"] = 0
	acampamentos[chave]["recursos"] = 0.0
	# Hordas que saíram dali perdem a origem e se dispersam.
	for h in hordas.duplicate():
		if str(h.get("origem", "")) == chave:
			hordas.erase(h)
			horda_dispersada.emit(int(h.get("id", 0)))
	acampamento_mudou.emit(chave)
	EventBus.toast.emit("Acampamento destruído. A região respira.", Color("7ab648"))

func acampamentos_ativos() -> Array:
	var lista: Array = []
	for chave in acampamentos:
		if not bool(acampamentos[chave].get("destruido", false)):
			lista.append(acampamentos[chave])
	return lista

# ------------------------------------------------------------------ hordas

func criar_horda(origem: String, pos: Vector2, composicao: Array, alvo: String) -> int:
	var id := _proximo_id_horda
	_proximo_id_horda += 1
	hordas.append({
		"id": id,
		"origem": origem,
		"regiao": "floresta",
		"pos": [pos.x, pos.y],
		"alvo": alvo,
		"destino": [0.0, 0.0],
		"lider": composicao[0] if composicao.size() > 0 else "goblin",
		"composicao": composicao,
		"estado": "marchando",
		"forca": composicao.size(),
	})
	horda_criada.emit(id)
	return id

func hordas_ativas() -> Array:
	return hordas

func horda_por_id(id: int) -> Dictionary:
	for h in hordas:
		if int(h.get("id", -1)) == id:
			return h
	return {}

func remover_horda(id: int, motivo: String) -> void:
	for h in hordas.duplicate():
		if int(h.get("id", -1)) == id:
			hordas.erase(h)
			horda_dispersada.emit(id)
			push_warning("[mundo] horda %d removida: %s" % [id, motivo])
			return

# ------------------------------------------------------- simulação distante

func _ao_passar_hora(hora: float) -> void:
	if _hora_anterior < 0.0:
		_hora_anterior = hora
		return
	var delta := hora - _hora_anterior
	if delta < 0.0:
		delta += 24.0
	_hora_anterior = hora
	_acumulado += delta
	while _acumulado >= PASSO_SIMULACAO:
		_acumulado -= PASSO_SIMULACAO
		_passo(PASSO_SIMULACAO)

func _passo(horas: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_mundo + int(RelogioMundo.dia) * 1000 + int(RelogioMundo.hora * 10.0)
	_evoluir_acampamentos(horas, rng)
	_mover_hordas(horas)

func _evoluir_acampamentos(horas: float, rng: RandomNumberGenerator) -> void:
	for chave in acampamentos:
		var a: Dictionary = acampamentos[chave]
		if bool(a.get("destruido", false)):
			continue
		a["recursos"] = float(a.get("recursos", 0.0)) + horas * (1.0 + 0.4 * int(a["nivel"]))
		# Reforço: junta gente até o teto do nível.
		var teto := 4 + int(a["nivel"]) * 3
		if float(a["recursos"]) >= 6.0 and int(a["populacao"]) < teto:
			a["recursos"] = float(a["recursos"]) - 6.0
			a["populacao"] = int(a["populacao"]) + 1
			acampamento_mudou.emit(chave)
		# Sobe de nível quando lota.
		if int(a["populacao"]) >= teto and float(a["recursos"]) >= 14.0 and int(a["nivel"]) < 4:
			a["recursos"] = float(a["recursos"]) - 14.0
			a["nivel"] = int(a["nivel"]) + 1
			acampamento_mudou.emit(chave)
			EventBus.toast.emit("Um acampamento cresceu na floresta.", Color("c9463d"))
		# Expansão: cria subacampamento.
		if int(a["nivel"]) >= 3 and float(a["recursos"]) >= 24.0 \
				and acampamentos.size() < 14:
			a["recursos"] = float(a["recursos"]) - 24.0
			_criar_subacampamento(chave, a, rng)
		# Horda parte à noite, com gente sobrando.
		if RelogioMundo.e_noite() and int(a["populacao"]) >= 5 and hordas.size() < 6:
			var quantos: int = mini(int(a["populacao"]) - 2, 4)
			a["populacao"] = int(a["populacao"]) - quantos
			var composicao: Array = []
			for i in quantos:
				composicao.append(_tropa(int(a["nivel"]), rng))
			var pos: Array = a.get("pos", [0.0, 0.0])
			criar_horda(chave, Vector2(float(pos[0]), float(pos[1])),
				composicao, "vila")
			acampamento_mudou.emit(chave)

func _criar_subacampamento(pai: String, a: Dictionary, rng: RandomNumberGenerator) -> void:
	var pos: Array = a.get("pos", [0.0, 0.0])
	var ang := rng.randf() * TAU
	var chave := "%s_sub%d" % [pai, acampamentos.size()]
	acampamentos[chave] = {
		"chave": chave,
		"regiao": str(a.get("regiao", "floresta")),
		"pos": [float(pos[0]) + cos(ang) * 45.0, float(pos[1]) + sin(ang) * 45.0],
		"nivel": 1,
		"populacao": 3,
		"recursos": 0.0,
		"destruido": false,
		"subacampamento_de": pai,
	}
	acampamento_mudou.emit(chave)

func _tropa(nivel: int, rng: RandomNumberGenerator) -> String:
	var pool := ["rato_guerreiro", "goblin"]
	if nivel >= 2:
		pool = ["goblin", "demi_humano", "rato_guerreiro"]
	if nivel >= 3:
		pool = ["orc", "goblin", "cavaleiro_trevas"]
	if nivel >= 4:
		pool = ["cavaleiro_trevas", "orc", "cavaleiro_vermelho"]
	return pool[rng.randi() % pool.size()]

func _mover_hordas(horas: float) -> void:
	for h in hordas.duplicate():
		if str(h.get("estado", "")) != "marchando":
			continue
		var pos := Vector2(float(h["pos"][0]), float(h["pos"][1]))
		var destino := Vector2(0.0, 0.0)   # a vila fica na origem
		var passo := 22.0 * horas          # metros por hora de jogo
		var para := destino - pos
		if para.length() <= passo:
			h["pos"] = [destino.x, destino.y]
			h["estado"] = "atacando"
			horda_chegou.emit(int(h["id"]), str(h.get("alvo", "vila")))
			_atacar_cidade(h)
		else:
			pos += para.normalized() * passo
			h["pos"] = [pos.x, pos.y]

func _atacar_cidade(h: Dictionary) -> void:
	if CristaisManager.area_segura():
		# Proteção de pé: a horda quebra contra o anel de cristais.
		var alvo := randi() % maxi(CristaisManager.integridades.size(), 1)
		CristaisManager.danificar(alvo, 12.0 * float(h.get("forca", 3)))
		h["estado"] = "repelida"
	else:
		CristaisManager.iniciar_defesa()
		h["estado"] = "dentro"
	EventBus.toast.emit("Uma horda alcançou Carvalho!", Color("c9463d"))

## Distância a partir da qual só a simulação de dados roda.
func perto_do_jogador(pos: Vector2) -> bool:
	var heroi = get_tree().get_first_node_in_group("heroi")
	if heroi == null:
		return false
	return Vector2(heroi.global_position.x, heroi.global_position.z).distance_to(pos) \
		<= RAIO_SIMULACAO_PROXIMA

# ------------------------------------------------------------ persistência

func para_dicionario() -> Dictionary:
	return {
		"seed": seed_mundo,
		"versao_gerador": versao_gerador,
		"chunks": chunks_visitados.keys(),
		"baus": baus_abertos.keys(),
		"recursos": recursos_coletados.keys(),
		"acampamentos": acampamentos,
		"hordas": hordas,
		"bosses": bosses_derrotados.keys(),
		"cidade": alteracoes_cidade,
		"proximo_id_horda": _proximo_id_horda,
	}

func de_dicionario(d: Dictionary) -> void:
	if typeof(d) != TYPE_DICTIONARY or d.is_empty():
		nova(GameState.seed_mundo)
		return
	seed_mundo = int(d.get("seed", GameState.seed_mundo))
	var versao_salva := int(d.get("versao_gerador", 0))
	if versao_salva != VERSAO_GERADOR:
		# Migração de gerador: o mundo procedural muda de forma, então o que
		# depende de geometria é refeito e o que é decisão do jogador fica.
		push_warning("[mundo] gerador %d -> %d: regenerando terreno, preservando "
			% [versao_salva, VERSAO_GERADOR] + "baús, bosses e cidade")
		nova(seed_mundo)
		for k in d.get("baus", []):
			baus_abertos[str(k)] = true
		for k in d.get("bosses", []):
			bosses_derrotados[str(k)] = true
		alteracoes_cidade = d.get("cidade", {})
		versao_gerador = VERSAO_GERADOR
		return
	versao_gerador = versao_salva
	chunks_visitados.clear()
	for k in d.get("chunks", []):
		chunks_visitados[str(k)] = true
	baus_abertos.clear()
	for k in d.get("baus", []):
		baus_abertos[str(k)] = true
	recursos_coletados.clear()
	for k in d.get("recursos", []):
		recursos_coletados[str(k)] = true
	acampamentos = d.get("acampamentos", {})
	hordas = d.get("hordas", [])
	bosses_derrotados.clear()
	for k in d.get("bosses", []):
		bosses_derrotados[str(k)] = true
	alteracoes_cidade = d.get("cidade", {})
	_proximo_id_horda = int(d.get("proximo_id_horda", 1))
	if acampamentos.is_empty():
		_semear_acampamentos()
