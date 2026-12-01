extends Node
## Estado da partida (dados puros). Cenas e UI leem daqui.

var seed_mundo: int = 0
var nivel: int = 1
var xp: int = 0
var ouro: int = 0
var materiais: int = 0
var pocoes: int = 3
var quests: Dictionary = {}      # id -> "ativa" | "done"
var kills: Dictionary = {}       # variante -> qtd
var posicao_salva: Vector3 = Vector3.ZERO
var hp_atual: float = -1.0       # -1 = cheio
var veio_da_floresta: bool = false
var boss_derrotado: bool = false

func nova_partida() -> void:
	seed_mundo = randi() % 1000000
	nivel = 1
	xp = 0
	ouro = 30
	materiais = 0
	pocoes = 3
	kills = {}
	posicao_salva = Vector3.ZERO
	hp_atual = -1.0
	veio_da_floresta = false
	boss_derrotado = false
	# Subsistemas do mundo vivo nascem junto com a partida.
	RelogioMundo.definir_hora(8.0)
	RelogioMundo.dia = 1
	Exploracao.resetar()
	QuestDB.resetar()
	Equipe.resetar()
	CristaisManager.restaurar_todos()
	CristaisManager.onda_defesa = 0
	MundoPersistente.nova(seed_mundo)
	Habilidades.resetar()
	Maestria.resetar()
	Codex.resetar()
	Telemetria.resetar()

func xp_necessario() -> int:
	return int(round(50.0 * pow(float(nivel), 1.5)))

func ganhar_xp(v: int) -> void:
	xp += v
	while xp >= xp_necessario():
		xp -= xp_necessario()
		nivel += 1
		hp_atual = -1.0
		EventBus.level_up.emit(nivel)

func hp_max() -> int:
	var base := 100.0 + 20.0 * float(nivel - 1) + float(InventoryManager.bonus_hp())
	return int(round(base * (1.0 + Habilidades.bonus("hp_pct"))))

func dano_base() -> float:
	return (10.0 + 4.0 * float(nivel - 1)) * (1.0 + Habilidades.bonus("dano_pct"))

func ganhar_ouro(v: int) -> void:
	# O bônus só vale para GANHO. Aplicar em `v` negativo daria desconto em
	# compra, que não é o que "Faro de Mercado" promete.
	if v > 0:
		v = int(round(float(v) * (1.0 + Habilidades.bonus("ouro_pct"))))
	ouro = maxi(ouro + v, 0)
	EventBus.ouro_mudou.emit(ouro)

func registrar_kill(variante: String) -> void:
	kills[variante] = int(kills.get(variante, 0)) + 1
	EventBus.quest_progresso.emit(0, 0, 0, "")  # HUD de quests reage via Quests
