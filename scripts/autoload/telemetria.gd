extends Node
## Telemetria LOCAL (§13).
##
## O documento pede "telemetria local de tempo para subir de nível e derrotar
## inimigos". **Local** é a palavra que importa: nada sai desta máquina, nada vai
## para rede, nada carrega identificador do dono. É um arquivo JSON em
## `user://telemetria.json` que serve para o Pai olhar a curva e dizer se está
## chato ou rápido demais.
##
## Uma medição só entra quando o evento terminou. Tempo de kill contado a partir
## do primeiro dano NAQUELE inimigo — contar do spawn mediria caminhada, não luta.

const ARQUIVO := "user://telemetria.json"
const MAX_AMOSTRAS := 200

var por_nivel: Dictionary = {}     ## nível -> segundos gastos nele
var por_variante: Dictionary = {}  ## variante -> {mortes, soma_s, pior_s, melhor_s}
var sessao_s: float = 0.0
var mortes_do_heroi: int = 0

var _t_nivel: float = 0.0
var _nivel_corrente: int = 1
var _combate_iniciado: Dictionary = {}   ## id do inimigo -> ticks ms

func _ready() -> void:
	set_process(true)
	carregar()
	EventBus.level_up.connect(_on_level_up)
	EventBus.inimigo_morto.connect(_on_inimigo_morto)
	EventBus.heroi_morreu.connect(func(): mortes_do_heroi += 1)

func _process(delta: float) -> void:
	sessao_s += delta
	_t_nivel += delta

## Chamado pelo inimigo no PRIMEIRO dano recebido. Idempotente de propósito:
## o segundo golpe não pode reiniciar o cronômetro.
func marcar_combate(id: int) -> void:
	if not _combate_iniciado.has(id):
		_combate_iniciado[id] = Time.get_ticks_msec()

func _on_level_up(novo: int) -> void:
	var chave := str(_nivel_corrente)
	por_nivel[chave] = snappedf(float(por_nivel.get(chave, 0.0)) + _t_nivel, 0.01)
	_t_nivel = 0.0
	_nivel_corrente = novo
	salvar()

func _on_inimigo_morto(_xp: int, _ouro: int, _pos: Vector3, variante: String) -> void:
	# Sem marcação de combate a morte não entra: inimigo morto por queda ou por
	# reset de cena mediria zero e sujaria a média.
	var achado := -1
	for id in _combate_iniciado:
		achado = id
		break
	if achado < 0:
		return
	var dur := (Time.get_ticks_msec() - int(_combate_iniciado[achado])) / 1000.0
	_combate_iniciado.erase(achado)
	if dur <= 0.0 or dur > 600.0:
		return
	var d: Dictionary = por_variante.get(variante, {
		"mortes": 0, "soma_s": 0.0, "pior_s": 0.0, "melhor_s": 1e9})
	d["mortes"] = int(d["mortes"]) + 1
	d["soma_s"] = snappedf(float(d["soma_s"]) + dur, 0.01)
	d["pior_s"] = snappedf(maxf(float(d["pior_s"]), dur), 0.01)
	d["melhor_s"] = snappedf(minf(float(d["melhor_s"]), dur), 0.01)
	por_variante[variante] = d

func media_s(variante: String) -> float:
	var d: Dictionary = por_variante.get(variante, {})
	var n := int(d.get("mortes", 0))
	if n <= 0:
		return 0.0
	return snappedf(float(d["soma_s"]) / float(n), 0.01)

func resumo() -> Dictionary:
	var linhas := {}
	for v in por_variante:
		linhas[v] = {
			"mortes": por_variante[v]["mortes"],
			"media_s": media_s(v),
			"melhor_s": por_variante[v]["melhor_s"],
			"pior_s": por_variante[v]["pior_s"],
		}
	return {
		"sessao_s": snappedf(sessao_s, 0.01),
		"mortes_do_heroi": mortes_do_heroi,
		"segundos_por_nivel": por_nivel,
		"inimigos": linhas,
	}

func resetar() -> void:
	por_nivel = {}
	por_variante = {}
	mortes_do_heroi = 0
	_t_nivel = 0.0
	_nivel_corrente = GameState.nivel
	_combate_iniciado.clear()

func salvar() -> void:
	# Escrita atômica: um corte de energia no meio do `store_string` deixaria um
	# JSON truncado, e o próximo boot perderia a série inteira.
	var tmp := ARQUIVO + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(resumo(), "\t"))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),
		ProjectSettings.globalize_path(ARQUIVO))

func carregar() -> void:
	if not FileAccess.file_exists(ARQUIVO):
		return
	var f := FileAccess.open(ARQUIVO, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(d) != TYPE_DICTIONARY:
		return
	var pn = d.get("segundos_por_nivel", {})
	if typeof(pn) == TYPE_DICTIONARY:
		por_nivel = pn
	mortes_do_heroi = int(d.get("mortes_do_heroi", 0))
	var ini = d.get("inimigos", {})
	if typeof(ini) == TYPE_DICTIONARY:
		for v in ini:
			var l = ini[v]
			if typeof(l) != TYPE_DICTIONARY:
				continue
			var n := int(l.get("mortes", 0))
			por_variante[v] = {
				"mortes": n,
				"soma_s": float(l.get("media_s", 0.0)) * float(n),
				"pior_s": float(l.get("pior_s", 0.0)),
				"melhor_s": float(l.get("melhor_s", 1e9)),
			}
