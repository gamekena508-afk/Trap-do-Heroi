extends Node
## Relógio do mundo: hora, fase do dia e eventos por faixa de horário.
##
## É a única fonte de verdade do horário. Céu, NPCs, cristais, inimigos e HUD
## leem daqui; ninguém guarda uma cópia do horário.

signal hora_mudou(hora: float)
signal fase_mudou(fase: String, anterior: String)
signal dia_virou(dia: int)

## Um ciclo completo de 24 h em segundos reais.
const DURACAO_CICLO_PADRAO := 1200.0
const FASES := {
	"madrugada": [0.0, 5.0],
	"amanhecer": [5.0, 7.5],
	"dia": [7.5, 17.0],
	"entardecer": [17.0, 19.5],
	"noite": [19.5, 24.0],
}

var duracao_ciclo := DURACAO_CICLO_PADRAO
var hora := 8.0
var dia := 1
var pausado := false

var _fase := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_fase = fase()

func _process(delta: float) -> void:
	if pausado or duracao_ciclo <= 0.0:
		return
	avancar(delta * 24.0 / duracao_ciclo)

## Avança o relógio em horas de jogo. Usado pelo `_process` e pelos testes.
func avancar(horas: float) -> void:
	hora += horas
	while hora >= 24.0:
		hora -= 24.0
		dia += 1
		dia_virou.emit(dia)
	hora_mudou.emit(hora)
	var nova := fase()
	if nova != _fase:
		var anterior := _fase
		_fase = nova
		fase_mudou.emit(nova, anterior)

func definir_hora(nova_hora: float) -> void:
	hora = fposmod(nova_hora, 24.0)
	hora_mudou.emit(hora)
	var nova := fase()
	if nova != _fase:
		var anterior := _fase
		_fase = nova
		fase_mudou.emit(nova, anterior)

func fase() -> String:
	for nome in FASES:
		var faixa: Array = FASES[nome]
		if hora >= faixa[0] and hora < faixa[1]:
			return nome
	return "noite"

func e_noite() -> bool:
	return hora >= 19.5 or hora < 5.0

## 0 = escuro total, 1 = sol a pino. Curva suave, sem degrau nas bordas.
func fator_luz() -> float:
	# Nascer às 6h, pôr às 18h30.
	if hora <= 5.0 or hora >= 20.0:
		return 0.0
	if hora < 7.5:
		return smoothstep(5.0, 7.5, hora)
	if hora > 17.0:
		return 1.0 - smoothstep(17.0, 20.0, hora)
	return 1.0

## Elevação do sol em graus (negativa = abaixo do horizonte).
func elevacao_sol() -> float:
	return sin((hora - 6.0) / 12.0 * PI) * 68.0

func azimute_sol() -> float:
	return lerpf(-110.0, 110.0, clampf((hora - 6.0) / 12.0, -1.0, 2.0))

func hora_formatada() -> String:
	var h := int(hora)
	var m := int((hora - float(h)) * 60.0)
	return "%02d:%02d" % [h, m]

func para_dicionario() -> Dictionary:
	return {"hora": hora, "dia": dia, "duracao_ciclo": duracao_ciclo}

func de_dicionario(d: Dictionary) -> void:
	# Migração de estado: save antigo não tem relógio nenhum.
	if typeof(d) != TYPE_DICTIONARY:
		return
	hora = float(d.get("hora", 8.0))
	dia = int(d.get("dia", 1))
	duracao_ciclo = float(d.get("duracao_ciclo", DURACAO_CICLO_PADRAO))
	_fase = fase()
	hora_mudou.emit(hora)
	fase_mudou.emit(_fase, "")
