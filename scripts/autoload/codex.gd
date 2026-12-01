extends Node
## Bestiário e diário de descobertas (§16).
##
## O documento cobra "codex/bestiário ou diário de descobertas" e "explicar
## Carvalho, cristais protetores e Vharkul dentro do jogo". As duas coisas são a
## mesma: lore que o jogador **destrava jogando**, não um texto despejado no
## menu.
##
## Regra que define este sistema: **nada nasce lido.** Uma entrada de monstro
## abre quando ele é morto pela primeira vez; uma de lugar, quando o lugar é
## visitado. O codex é registro do que aconteceu com ESTE jogador, e por isso
## conta história — um wiki completo desde o início não contaria nada.
##
## A segunda regra é o motivo de existir a coluna `revelacao`: matar o mesmo
## bicho várias vezes acrescenta uma linha nova ao verbete. Conhecimento cresce
## com a convivência, não com o primeiro encontro.

signal entrada_aberta(categoria: String, id: String)
signal entrada_aprofundada(categoria: String, id: String, nivel: int)

## Quantas mortes para cada nível de conhecimento do verbete.
const MARCOS := [1, 5, 20]

const BESTIARIO := {
	"rato_guerreiro": {
		"nome": "Rato-guerreiro",
		"texto": "Roedor do tamanho de um cão, endurecido pelo lixo das minas. "
			+ "Ataca em bando e foge sozinho.",
		"revelacao": [
			"Morde a canela e recua. Paciência vence.",
			"O bando se desfaz quando o maior cai — mate o da frente.",
			"Vieram das galerias fundas. Alguma coisa lá embaixo os expulsou.",
		],
	},
	"goblin": {
		"nome": "Goblin",
		"texto": "Baixo, verde e esperto o bastante para roubar o que não sabe usar. "
			+ "Carvalho perde uma cabra por semana para eles.",
		"revelacao": [
			"Ataca de lado, nunca de frente.",
			"Larga a arma e corre quando leva o segundo golpe.",
			"Os acampamentos deles crescem sozinhos. Destruir um atrasa; não resolve.",
		],
	},
	"orc": {
		"nome": "Orc",
		"texto": "Duas cabeças mais alto que um homem, com couro que já foi armadura "
			+ "de alguém.",
		"revelacao": [
			"Telegrafa o golpe com o ombro. Dá tempo de aparar.",
			"Não recua com dano. Recua com atordoamento.",
			"Usam ferro de Carvalho. Alguém andou negociando.",
		],
	},
	"elfa_arqueira": {
		"nome": "Arqueira élfica",
		"texto": "Guarda a fronteira da mata antiga. Não persegue quem recua.",
		"revelacao": [
			"Mantém distância. Fechar o espaço é o trabalho inteiro.",
			"Erra de propósito o primeiro tiro — é aviso, não erro.",
			"Elas não atacaram primeiro. Vieram depois que os cristais falharam.",
		],
	},
	"cavaleiro_trevas": {
		"nome": "Cavaleiro das trevas",
		"texto": "Armadura fechada, ninguém viu o rosto. Anda onde a névoa é mais densa.",
		"revelacao": [
			"Aparar funciona. Bloquear só adia.",
			"A armadura é velha e o brasão foi raspado.",
			"O brasão raspado era de Carvalho.",
		],
	},
	"vharkul": {
		"nome": "Vharkul",
		"texto": "O que dorme sob Carvalho. Os cristais nunca foram proteção contra "
			+ "o que vem de fora — são a tampa.",
		"revelacao": [
			"Muda de postura três vezes. Cada uma pede outra distância.",
			"Ruge antes de virar. O rugido é o aviso, não o ataque.",
			"Ele não quer sair. Quer que a vila pare de segurar a tampa.",
		],
	},
}

const LUGARES := {
	"vila": {
		"nome": "Carvalho",
		"texto": "Vila construída em volta de cinco cristais. Ninguém lembra quem os "
			+ "plantou; todos sabem que não se apagam.",
	},
	"clareira": {
		"nome": "Clareira do Portal",
		"texto": "O portal é mais velho que a vila. Aponta para dentro da mata, "
			+ "nunca para fora.",
	},
	"covil_vharkul": {
		"nome": "Covil de Vharkul",
		"texto": "Círculo de obeliscos queimados. A grama não volta ali.",
	},
}

const CRISTAIS := {
	"nome": "Os cinco cristais",
	"texto": "Brilham de dia e de noite, sem fonte. Quando um racha, a névoa entra "
		+ "por ele. Não protegem a vila do bosque: protegem o bosque da vila.",
}

var abertos: Dictionary = {}      ## "categoria|id" -> nível de conhecimento

func _ready() -> void:
	EventBus.inimigo_morto.connect(_on_inimigo_morto)
	EventBus.area_descoberta.connect(func(chave: String): abrir("lugar", chave))

func _on_inimigo_morto(_xp: int, _ouro: int, _pos: Vector3, variante: String) -> void:
	abrir("besta", variante)

## Abre ou aprofunda um verbete. Devolve `true` quando algo mudou de verdade —
## quem chama usa isso para decidir se avisa na tela.
func abrir(categoria: String, id: String) -> bool:
	if not _existe(categoria, id):
		return false
	var chave := "%s|%s" % [categoria, id]
	var novo := not abertos.has(chave)
	if novo:
		abertos[chave] = 1
		entrada_aberta.emit(categoria, id)
		EventBus.toast.emit("Codex: %s" % nome(categoria, id), Color("9fd6e8"))
		return true
	# Aprofundar só vale para besta: lugar não se conhece melhor visitando duas
	# vezes, mas monstro se conhece melhor lutando.
	if categoria != "besta":
		return false
	var mortes := int(GameState.kills.get(id, 0))
	var nivel := 1
	for m in MARCOS:
		if mortes >= m:
			nivel = MARCOS.find(m) + 1
	if nivel > int(abertos[chave]):
		abertos[chave] = nivel
		entrada_aprofundada.emit(categoria, id, nivel)
		EventBus.toast.emit("Codex aprofundado: %s" % nome(categoria, id),
			Color("c9a13a"))
		return true
	return false

func _existe(categoria: String, id: String) -> bool:
	match categoria:
		"besta": return BESTIARIO.has(id)
		"lugar": return LUGARES.has(id)
		"tema": return id == "cristais"
	return false

func nome(categoria: String, id: String) -> String:
	match categoria:
		"besta": return str(BESTIARIO.get(id, {}).get("nome", id))
		"lugar": return str(LUGARES.get(id, {}).get("nome", id))
		"tema": return str(CRISTAIS["nome"])
	return id

func nivel(categoria: String, id: String) -> int:
	return int(abertos.get("%s|%s" % [categoria, id], 0))

func aberto(categoria: String, id: String) -> bool:
	return nivel(categoria, id) > 0

## Texto do verbete no nível atual: a descrição base mais as revelações já
## conquistadas. Verbete fechado devolve vazio — quem não encontrou, não lê.
func texto(categoria: String, id: String) -> String:
	var n := nivel(categoria, id)
	if n <= 0:
		return ""
	match categoria:
		"besta":
			var d: Dictionary = BESTIARIO[id]
			var linhas := [str(d["texto"])]
			var rev: Array = d["revelacao"]
			for i in mini(n, rev.size()):
				linhas.append("• %s" % str(rev[i]))
			return "\n".join(linhas)
		"lugar":
			return str(LUGARES[id]["texto"])
		"tema":
			return str(CRISTAIS["texto"])
	return ""

## Quanto do codex está aberto — vira número na tela e no teste.
func progresso() -> Dictionary:
	var total := BESTIARIO.size() + LUGARES.size() + 1
	var vistos := 0
	for chave in abertos:
		if int(abertos[chave]) > 0:
			vistos += 1
	return {"abertos": vistos, "total": total,
		"pct": int(round(100.0 * float(vistos) / float(maxi(total, 1))))}

# ------------------------------------------------------------------ save

func resetar() -> void:
	abertos = {}

func para_dicionario() -> Dictionary:
	return {"abertos": abertos}

func de_dicionario(d: Dictionary) -> void:
	resetar()
	if typeof(d) != TYPE_DICTIONARY:
		return
	var a = d.get("abertos", {})
	if typeof(a) != TYPE_DICTIONARY:
		return
	for chave in a:
		var partes := str(chave).split("|")
		# Verbete que não existe mais na tabela é descartado em vez de estourar
		# na hora de desenhar a tela.
		if partes.size() == 2 and _existe(partes[0], partes[1]):
			abertos[str(chave)] = clampi(int(a[chave]), 1, MARCOS.size())
