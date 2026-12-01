extends Node
## Arco da campanha e estado pós-jogo (§16).
##
## O documento cobra "campanha estruturada com começo, conflito e objetivo",
## "conclusão e estado pós-jogo" e "progressão de diálogos após eventos e
## bosses". As três são a mesma coisa vista de ângulos diferentes: **o mundo tem
## de saber em que ponto da história o jogador está**, e responder a isso.
##
## Decisão de projeto que evita um sistema paralelo: o ato **não é guardado**.
## Ele é DERIVADO do que já existe — missões concluídas, cristais, chefe morto.
## Guardar o ato num campo próprio criaria um segundo lugar onde a verdade mora,
## e mais cedo ou mais tarde os dois discordariam.

signal ato_mudou(ato: int, nome: String)

const CHEGADA := 0
const AMEACA := 1
const DESCOBERTA := 2
const CONFRONTO := 3
const DEPOIS := 4

const NOMES := ["Chegada", "A ameaça", "A descoberta", "O confronto",
	"Depois de Vharkul"]

## O que o jogador deveria estar perseguindo em cada ato. Vira texto no HUD e
## resposta de NPC — o jogador nunca fica sem saber para onde ir.
const NORTE := [
	"Conheça Carvalho e fale com o Guarda Rui.",
	"A mata está agitada. Limpe o que chega perto da vila.",
	"Os cristais não são o que a vila pensa. Descubra o que há sob Carvalho.",
	"Vharkul acordou. Termine o que os cristais só adiavam.",
	"Carvalho respira. O bosque, agora, é problema de quem ficar.",
]

var _ato_anterior := -1

func _ready() -> void:
	set_process(true)

func _process(_delta: float) -> void:
	var a := ato()
	if a != _ato_anterior:
		var antes := _ato_anterior
		_ato_anterior = a
		# O primeiro cálculo da partida não é "mudança": avisar na tela ali
		# daria um banner de ato logo no carregamento.
		if antes >= 0:
			ato_mudou.emit(a, NOMES[a])
			EventBus.toast.emit("%s" % NOMES[a], Color("e8c66a"))
			if a == DEPOIS:
				_encerrar()

## Derivado, nunca guardado.
func ato() -> int:
	if GameState.boss_derrotado or MundoPersistente.boss_derrotado("vharkul", "floresta"):
		return DEPOIS
	if _quest_feita(4):
		return CONFRONTO
	if CristaisManager.algum_danificado() if CristaisManager.has_method("algum_danificado") \
			else false:
		return DESCOBERTA
	if _quest_feita(1) or _quest_feita(2) or int(_total_kills()) >= 8:
		return AMEACA
	return CHEGADA

func nome_ato() -> String:
	return NOMES[ato()]

func norte() -> String:
	return NORTE[ato()]

func _quest_feita(id: int) -> bool:
	return str(GameState.quests.get(id, "")) == "done"

func _total_kills() -> int:
	var t := 0
	for k in GameState.kills:
		t += int(GameState.kills[k])
	return t

## Conclusão: o que muda quando Vharkul cai.
##
## Estado pós-jogo não é uma tela de créditos — é o mundo respondendo. O codex
## ganha o fecho, a vila fica em paz e o jogador continua podendo jogar.
func _encerrar() -> void:
	Codex.abrir("tema", "cristais")
	Codex.abrir("besta", "vharkul")
	EventBus.toast.emit("Carvalho está a salvo. Por enquanto.", Color("9fe8b0"))
	AudioManager.definir_contexto("chefe", false)
	print("[campanha] estado pós-jogo alcançado")

## Condição para diálogo e missão: "só depois do ato N".
func pelo_menos(a: int) -> bool:
	return ato() >= a
