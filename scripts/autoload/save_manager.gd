extends Node
## Salvamento versionado, atômico e com backup recuperável.
##
## v1 era um JSON único sobrescrito direto: queda de energia no meio da escrita
## deixava o arquivo pela metade e o jogo perdia tudo. Agora a escrita é
## `tmp -> rename`, o anterior vira `.bak`, e um arquivo inválido cai para o
## backup em vez de virar partida nova silenciosa.

signal salvo(slot: int)
signal carregado(slot: int, versao: int)
signal falhou(motivo: String)

const VERSAO := 4
const SLOTS := 3

var slot_atual := 0
var ultimo_erro := ""

func _ready() -> void:
	# A troca de nome muda user://. Copia saves legados sem sobrescrever.
	var atual := ProjectSettings.globalize_path("user://").trim_suffix("/")
	var legado := atual.get_base_dir().path_join("Hero Hero")
	for nome in ["save.json", "save_0.json", "save_1.json", "save_2.json", "save_0.json.bak", "save_1.json.bak", "save_2.json.bak"]:
		var origem := legado.path_join(nome)
		var destino := atual.path_join(nome)
		if FileAccess.file_exists(origem) and not FileAccess.file_exists(destino):
			DirAccess.copy_absolute(origem, destino)

func caminho(slot: int = -1) -> String:
	var s := slot_atual if slot < 0 else slot
	return "user://save_%d.json" % s

func caminho_backup(slot: int = -1) -> String:
	return caminho(slot) + ".bak"

func caminho_legado() -> String:
	return "user://save.json"

# ------------------------------------------------------------------- salvar

func salvar(slot: int = -1) -> bool:
	var s := slot_atual if slot < 0 else slot
	var dados := _coletar()
	var texto := JSON.stringify(dados)
	var tmp := caminho(s) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		_erro("não consegui abrir %s para escrita" % tmp)
		return false
	f.store_string(texto)
	f.close()
	# Só troca o arquivo bom depois que o novo está inteiro no disco.
	if FileAccess.file_exists(caminho(s)):
		var anterior := FileAccess.get_file_as_string(caminho(s))
		var b := FileAccess.open(caminho_backup(s), FileAccess.WRITE)
		if b:
			b.store_string(anterior)
			b.close()
	var dir := DirAccess.open("user://")
	if dir == null:
		_erro("não consegui abrir user://")
		return false
	dir.remove(caminho(s).get_file())
	var erro := dir.rename(tmp.get_file(), caminho(s).get_file())
	if erro != OK:
		_erro("rename falhou (%d)" % erro)
		return false
	salvo.emit(s)
	return true

func _coletar() -> Dictionary:
	return {
		"versao": VERSAO,
		"equipe": Equipe.para_dicionario(),
		"carimbo": Time.get_datetime_string_from_system(true),
		"seed": GameState.seed_mundo,
		"nivel": GameState.nivel,
		"xp": GameState.xp,
		"ouro": GameState.ouro,
		"materiais": GameState.materiais,
		"pocoes": GameState.pocoes,
		"kills": GameState.kills,
		"habilidades": Habilidades.para_dicionario(),
		"maestria": Maestria.para_dicionario(),
		"codex": Codex.para_dicionario(),
		"posicao": [GameState.posicao_salva.x, GameState.posicao_salva.y,
			GameState.posicao_salva.z],
		"hp_atual": GameState.hp_atual,
		"boss": GameState.boss_derrotado,
		"mochila": InventoryManager.mochila,
		"equipado": InventoryManager.equipado,
		"hotbar": InventoryManager.hotbar,
		"hotbar_sel": InventoryManager.hotbar_sel,
		"relogio": RelogioMundo.para_dicionario(),
		"cristais": CristaisManager.para_dicionario(),
		"exploracao": Exploracao.para_dicionario(),
		"quests": QuestDB.para_dicionario(),
		"mundo": MundoPersistente.para_dicionario(),
		"ferreiro": ReceitaDB.para_dicionario(),
	}

# ----------------------------------------------------------------- carregar

func tem_save(slot: int = -1) -> bool:
	var s := slot_atual if slot < 0 else slot
	return FileAccess.file_exists(caminho(s)) \
		or FileAccess.file_exists(caminho_backup(s)) \
		or (s == 0 and FileAccess.file_exists(caminho_legado()))

## Resumo de um slot para a tela de carregar, sem aplicar nada.
func resumo(slot: int) -> Dictionary:
	var d := _ler_qualquer(slot)
	if d.is_empty():
		return {}
	return {
		"slot": slot,
		"versao": int(d.get("versao", 1)),
		"nivel": int(d.get("nivel", 1)),
		"ouro": int(d.get("ouro", 0)),
		"carimbo": str(d.get("carimbo", "")),
		"dia": int(d.get("relogio", {}).get("dia", 1)),
	}

func carregar(slot: int = -1) -> bool:
	var s := slot_atual if slot < 0 else slot
	var d := _ler_qualquer(s)
	if d.is_empty():
		return false
	slot_atual = s
	var versao := int(d.get("versao", 1))
	if versao < VERSAO:
		d = _migrar(d, versao)
	_aplicar(d)
	carregado.emit(s, versao)
	return true

## Lê o arquivo principal; se estiver corrompido, tenta o backup, e por último
## o save único da v1.
func _ler_qualquer(slot: int) -> Dictionary:
	for caminho_tentativa in [caminho(slot), caminho_backup(slot),
			caminho_legado() if slot == 0 else ""]:
		if caminho_tentativa == "" or not FileAccess.file_exists(caminho_tentativa):
			continue
		var texto := FileAccess.get_file_as_string(caminho_tentativa)
		var d = JSON.parse_string(texto)
		if typeof(d) == TYPE_DICTIONARY and d.has("nivel"):
			return d
		_erro("arquivo inválido: %s" % caminho_tentativa)
	return {}

## Migração explícita entre versões de schema.
func _migrar(d: Dictionary, de: int) -> Dictionary:
	var novo := d.duplicate(true)
	if de < 2:
		# v1 não tinha relógio, cristais, névoa, hotbar nem etapas de missão.
		novo["relogio"] = {"hora": 8.0, "dia": 1}
		novo["cristais"] = {"integridades": [], "onda_defesa": 0}
		novo["exploracao"] = {"celulas": [], "pontos": []}
		novo["hotbar"] = [{"tipo": "pocao"}, null, null]
		novo["hotbar_sel"] = 0
		novo["mundo"] = {}
		novo["ferreiro"] = {}
		# quests da v1 eram id -> "ativa"/"done"
		novo["quests"] = {"quests": d.get("quests", {})}
	if de < 3:
		# v2 não tinha árvore de habilidades. Save antigo entra sem nenhum nó
		# comprado e com os pontos do nível dele disponíveis — nada é perdido e
		# nada é dado de graça.
		novo["habilidades"] = {"comprados": [], "apice": "", "gastos": 0}
		novo["maestria"] = {"uso": {}, "atual": "espada"}
		novo["codex"] = {"abertos": {}}
	if de < 4:
		novo["equipe"] = {}
	novo["versao"] = VERSAO
	return novo

func _aplicar(d: Dictionary) -> void:
	GameState.seed_mundo = int(d.get("seed", 1))
	GameState.nivel = int(d.get("nivel", 1))
	GameState.xp = int(d.get("xp", 0))
	GameState.ouro = int(d.get("ouro", 0))
	GameState.materiais = int(d.get("materiais", 0))
	GameState.pocoes = int(d.get("pocoes", 3))
	GameState.kills = d.get("kills", {})
	GameState.boss_derrotado = bool(d.get("boss", false))
	var p: Array = d.get("posicao", [0, 0, 0])
	GameState.posicao_salva = Vector3(float(p[0]), float(p[1]), float(p[2]))
	GameState.hp_atual = float(d.get("hp_atual", -1.0))
	var mochila = d.get("mochila", [])
	InventoryManager.mochila.clear()
	for i in InventoryManager.TAM:
		InventoryManager.mochila.append(mochila[i] if i < mochila.size() else null)
	var eq = d.get("equipado", {})
	for k in InventoryManager.equipado:
		InventoryManager.equipado[k] = eq.get(k, null)
	var hb = d.get("hotbar", null)
	if typeof(hb) == TYPE_ARRAY and hb.size() == InventoryManager.HOTBAR_TAM:
		InventoryManager.hotbar = hb
	InventoryManager.hotbar_sel = int(d.get("hotbar_sel", 0))
	RelogioMundo.de_dicionario(d.get("relogio", {}))
	CristaisManager.de_dicionario(d.get("cristais", {}))
	Exploracao.de_dicionario(d.get("exploracao", {}))
	QuestDB.de_dicionario(d.get("quests", {}))
	MundoPersistente.de_dicionario(d.get("mundo", {}))
	ReceitaDB.de_dicionario(d.get("ferreiro", {}))
	Habilidades.de_dicionario(d.get("habilidades", {}))
	Maestria.de_dicionario(d.get("maestria", {}))
	Codex.de_dicionario(d.get("codex", {}))
	Equipe.de_dicionario(d.get("equipe", {}))
	EventBus.ouro_mudou.emit(GameState.ouro)
	EventBus.pocoes_mudou.emit(GameState.pocoes)
	EventBus.hotbar_mudou.emit()

func apagar(slot: int = -1) -> void:
	var s := slot_atual if slot < 0 else slot
	for c in [caminho(s), caminho_backup(s)]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
	if s == 0 and FileAccess.file_exists(caminho_legado()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho_legado()))

func _erro(motivo: String) -> void:
	ultimo_erro = motivo
	push_warning("[save] %s" % motivo)
	falhou.emit(motivo)
