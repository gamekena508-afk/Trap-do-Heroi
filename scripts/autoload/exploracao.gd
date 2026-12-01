extends Node
## Névoa de guerra e pontos de interesse descobertos.
##
## Registra por célula de chunk qual pedaço do mundo o jogador já viu, esconde
## o resto no mapa e no minimapa, e persiste no save. A revelação é
## determinística: mesma posição, mesma célula, sempre.

signal celula_descoberta(regiao: String, cx: int, cz: int)
signal ponto_descoberto(chave: String)

const CELULA := 12.0
const RAIO_REVELACAO := 2   ## células reveladas em volta do jogador

## Pontos fixos conhecidos do mundo (os procedurais entram em tempo de jogo).
const PONTOS_FIXOS := {
	"vila_carvalho": {"nome": "Vila Carvalho", "regiao": "vila",
		"pos": [0.0, 0.0], "tipo": "cidade", "inicial": true},
	"portao_floresta": {"nome": "Portão da Floresta", "regiao": "vila",
		"pos": [0.0, 26.0], "tipo": "portal", "inicial": true},
	"clareira": {"nome": "Clareira", "regiao": "floresta",
		"pos": [0.0, 0.0], "tipo": "marco", "inicial": false},
	"portal_volta": {"nome": "Portal de Volta", "regiao": "floresta",
		"pos": [0.0, 128.0], "tipo": "portal", "inicial": false},
}

var visitadas := {}     ## "regiao|cx,cz" -> true
var pontos := {}        ## chave -> {nome, regiao, pos, tipo, descoberto}
var regiao_atual := "vila"

var _ultima_celula := Vector2i(9999, 9999)

func _ready() -> void:
	resetar()

func resetar() -> void:
	visitadas.clear()
	pontos.clear()
	for chave in PONTOS_FIXOS:
		var p: Dictionary = PONTOS_FIXOS[chave].duplicate(true)
		p["descoberto"] = bool(p.get("inicial", false))
		pontos[chave] = p
	_ultima_celula = Vector2i(9999, 9999)

func definir_regiao(nome: String) -> void:
	regiao_atual = nome
	_ultima_celula = Vector2i(9999, 9999)

static func celula_de(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / CELULA), floori(pos.z / CELULA))

func chave_celula(regiao: String, c: Vector2i) -> String:
	return "%s|%d,%d" % [regiao, c.x, c.y]

func conhecida(regiao: String, c: Vector2i) -> bool:
	return visitadas.has(chave_celula(regiao, c))

## Revela a vizinhança da posição. Barato: só age quando a célula muda.
func visitar(pos: Vector3) -> void:
	var c := celula_de(pos)
	if c == _ultima_celula:
		return
	_ultima_celula = c
	for dx in range(-RAIO_REVELACAO, RAIO_REVELACAO + 1):
		for dz in range(-RAIO_REVELACAO, RAIO_REVELACAO + 1):
			if dx * dx + dz * dz > RAIO_REVELACAO * RAIO_REVELACAO + 1:
				continue
			var alvo := Vector2i(c.x + dx, c.y + dz)
			var k := chave_celula(regiao_atual, alvo)
			if not visitadas.has(k):
				visitadas[k] = true
				celula_descoberta.emit(regiao_atual, alvo.x, alvo.y)
	_checar_pontos(pos)

func _checar_pontos(pos: Vector3) -> void:
	for chave in pontos:
		var p: Dictionary = pontos[chave]
		if bool(p.get("descoberto", false)) or str(p.get("regiao", "")) != regiao_atual:
			continue
		var lista: Array = p.get("pos", [0.0, 0.0])
		var alvo := Vector3(float(lista[0]), 0.0, float(lista[1]))
		if Vector2(pos.x - alvo.x, pos.z - alvo.z).length() <= CELULA * 2.5:
			p["descoberto"] = true
			ponto_descoberto.emit(chave)
			EventBus.toast.emit("Descoberto: %s" % str(p.get("nome", chave)),
				Color("e8b23a"))

func registrar_ponto(chave: String, nome: String, regiao: String, pos: Vector3,
		tipo: String, descoberto: bool = false) -> void:
	pontos[chave] = {"nome": nome, "regiao": regiao,
		"pos": [pos.x, pos.z], "tipo": tipo, "descoberto": descoberto}

func pontos_descobertos(regiao: String) -> Array:
	var lista: Array = []
	for chave in pontos:
		var p: Dictionary = pontos[chave]
		if bool(p.get("descoberto", false)) and str(p.get("regiao", "")) == regiao:
			# A chave viaja DENTRO do dicionário: quem consome a lista perdia a
			# identidade do ponto e não conseguia casar objetivo com lugar.
			var copia: Dictionary = p.duplicate()
			copia["chave"] = str(chave)
			lista.append(copia)
	return lista

func total_descoberto() -> int:
	return visitadas.size()

func para_dicionario() -> Dictionary:
	var descobertos: Array = []
	for chave in pontos:
		if bool(pontos[chave].get("descoberto", false)):
			descobertos.append(chave)
	return {"celulas": visitadas.keys(), "pontos": descobertos,
		"extras": _pontos_extras()}

func _pontos_extras() -> Array:
	var extras: Array = []
	for chave in pontos:
		if not PONTOS_FIXOS.has(chave):
			var p: Dictionary = pontos[chave].duplicate(true)
			p["chave"] = chave
			extras.append(p)
	return extras

func de_dicionario(d: Dictionary) -> void:
	if typeof(d) != TYPE_DICTIONARY:
		return
	resetar()
	# Migração: save anterior à névoa não tem os campos; o padrão vale.
	for k in d.get("celulas", []):
		visitadas[str(k)] = true
	for extra in d.get("extras", []):
		if typeof(extra) == TYPE_DICTIONARY and extra.has("chave"):
			pontos[str(extra["chave"])] = extra
	for chave in d.get("pontos", []):
		if pontos.has(str(chave)):
			pontos[str(chave)]["descoberto"] = true
