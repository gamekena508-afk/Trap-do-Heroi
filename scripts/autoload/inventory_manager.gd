extends Node
## Mochila (grid 5x6 = 30 slots, com stack de consumíveis) + equipamento vestido.

const TAM := 30
## Exatamente três itens utilizáveis, como pede o contrato.
const HOTBAR_TAM := 3
const CD_POCAO := 1.2

var mochila: Array = []
var equipado: Dictionary = {"arma": null, "torso": null, "elmo": null, "escudo": null}
## Cada entrada é null, {"tipo":"pocao"} ou {"tipo":"mochila","indice":i}.
var hotbar: Array = [null, null, null]
var hotbar_sel := 0
var cooldowns: Array[float] = [0.0, 0.0, 0.0]
var favoritos := {}   ## id do item -> true

func _ready() -> void:
	for i in TAM:
		mochila.append(null)
	hotbar[0] = {"tipo": "pocao"}
	set_process(true)

func _process(delta: float) -> void:
	var mudou := false
	for i in HOTBAR_TAM:
		if cooldowns[i] > 0.0:
			cooldowns[i] = maxf(cooldowns[i] - delta, 0.0)
			mudou = true
	if mudou:
		EventBus.hotbar_mudou.emit()

func resetar() -> void:
	for i in TAM:
		mochila[i] = null
	for k in equipado.keys():
		equipado[k] = null
	hotbar = [{"tipo": "pocao"}, null, null]
	hotbar_sel = 0
	cooldowns = [0.0, 0.0, 0.0]
	favoritos.clear()
	EventBus.hotbar_mudou.emit()

# ------------------------------------------------------------------ hotbar

## Resolve o conteúdo de um slot: {item, quantidade, rotulo} ou vazio.
func slot_hotbar(slot: int) -> Dictionary:
	if slot < 0 or slot >= HOTBAR_TAM or hotbar[slot] == null:
		return {}
	var e: Dictionary = hotbar[slot]
	if str(e.get("tipo", "")) == "pocao":
		return {"nome": "Poção de Vida", "qtd": GameState.pocoes,
			"cor": Color("7ab648"), "desc": "Cura 50% do HP máximo",
			"cooldown": cooldowns[slot], "cooldown_max": CD_POCAO}
	var i := int(e.get("indice", -1))
	if i < 0 or i >= TAM or mochila[i] == null:
		return {}
	var it: Dictionary = mochila[i]
	return {"nome": str(it.get("nome", "Item")), "qtd": int(it.get("qtd", 1)),
		"cor": ItemDB.CORES_RARIDADE[int(it.get("raridade", 0))],
		"desc": ItemDB.desc(it), "cooldown": cooldowns[slot],
		"cooldown_max": CD_POCAO, "item": it}

func definir_hotbar(slot: int, indice_mochila: int) -> void:
	if slot < 0 or slot >= HOTBAR_TAM:
		return
	if indice_mochila < 0:
		hotbar[slot] = null
	else:
		hotbar[slot] = {"tipo": "mochila", "indice": indice_mochila}
	EventBus.hotbar_mudou.emit()

func selecionar_hotbar(slot: int) -> void:
	hotbar_sel = clampi(slot, 0, HOTBAR_TAM - 1)
	EventBus.hotbar_mudou.emit()

func girar_hotbar(passo: int) -> void:
	hotbar_sel = wrapi(hotbar_sel + passo, 0, HOTBAR_TAM)
	EventBus.hotbar_mudou.emit()

## Devolve falso e explica quando o uso não é possível.
func usar_hotbar(slot: int) -> bool:
	if slot < 0 or slot >= HOTBAR_TAM:
		return false
	if cooldowns[slot] > 0.0:
		EventBus.toast.emit("Ainda recarregando.", Color("c9a13a"))
		return false
	var dados := slot_hotbar(slot)
	if dados.is_empty():
		EventBus.toast.emit("Slot vazio.", Color("9aa0a6"))
		return false
	var e: Dictionary = hotbar[slot]
	if str(e.get("tipo", "")) == "pocao":
		var heroi = get_tree().get_first_node_in_group("heroi")
		if heroi == null:
			return false
		heroi._usar_pocao()
		cooldowns[slot] = CD_POCAO
		EventBus.hotbar_mudou.emit()
		return true
	var i := int(e.get("indice", -1))
	var it = mochila[i] if i >= 0 and i < TAM else null
	if it == null:
		return false
	var tipo := str(it.get("tipo", ""))
	if tipo in ["arma", "torso", "elmo", "escudo"]:
		equipar(i)
		var heroi = get_tree().get_first_node_in_group("heroi")
		if heroi:
			heroi.atualizar_visual_equipamento()
		cooldowns[slot] = 0.4
		EventBus.hotbar_mudou.emit()
		return true
	consumir(i)
	cooldowns[slot] = CD_POCAO
	EventBus.hotbar_mudou.emit()
	return true

## Coloca automaticamente o primeiro consumível encontrado nos slots livres.
func auto_preencher_hotbar() -> void:
	for slot in range(1, HOTBAR_TAM):
		if hotbar[slot] != null:
			continue
		for i in TAM:
			var it = mochila[i]
			if it != null and str(it.get("tipo", "")) in ["pocao", "material"]:
				if not _ja_na_hotbar(i):
					hotbar[slot] = {"tipo": "mochila", "indice": i}
					break
	EventBus.hotbar_mudou.emit()

func _ja_na_hotbar(indice: int) -> bool:
	for e in hotbar:
		if e != null and int(e.get("indice", -1)) == indice:
			return true
	return false

func alternar_favorito(indice: int) -> void:
	var it = mochila[indice] if indice >= 0 and indice < TAM else null
	if it == null:
		return
	var id := int(it.get("id", -1))
	if favoritos.has(id):
		favoritos.erase(id)
	else:
		favoritos[id] = true

func espacos_livres() -> int:
	var n := 0
	for it in mochila:
		if it == null:
			n += 1
	return n

## Comparação com o que já está vestido, para o tooltip.
func comparar_com_equipado(item: Dictionary) -> Array:
	var slot := str(item.get("tipo", ""))
	if not equipado.has(slot):
		return []
	var atual = equipado[slot]
	var linhas: Array = []
	for chave in ["dano_pct", "hp", "reducao_pct", "ouro_extra"]:
		if not item.has(chave) and (atual == null or not atual.has(chave)):
			continue
		var novo := ItemDB.stat(item, chave)
		var velho := ItemDB.stat(atual, chave) if atual != null else 0.0
		linhas.append({"chave": chave, "delta": novo - velho, "valor": novo})
	return linhas

func adicionar(item: Dictionary) -> bool:
	# stack de consumíveis/materiais
	if item.get("tipo", "") in ["pocao", "material"]:
		for i in TAM:
			var it = mochila[i]
			if it != null and it.get("tipo", "") == item["tipo"]:
				it["qtd"] = int(it.get("qtd", 1)) + int(item.get("qtd", 1))
				EventBus.item_pegado.emit(it)
				return true
	for i in TAM:
		if mochila[i] == null:
			mochila[i] = item
			EventBus.item_pegado.emit(item)
			return true
	EventBus.toast.emit("Mochila cheia!", Color("c9463d"))
	return false

func remover(indice: int) -> void:
	if indice >= 0 and indice < TAM:
		mochila[indice] = null

func consumir(indice: int) -> void:
	var it = mochila[indice]
	if it == null:
		return
	if it.get("tipo", "") == "pocao":
		it["qtd"] = int(it.get("qtd", 1)) - 1
		if int(it["qtd"]) <= 0:
			mochila[indice] = null
	elif it.get("tipo", "") == "material":
		it["qtd"] = int(it.get("qtd", 1)) - 1
		if int(it["qtd"]) <= 0:
			mochila[indice] = null

func equipar(indice: int) -> void:
	var it = mochila[indice]
	if it == null:
		return
	var slot: String = it["tipo"]
	if not equipado.has(slot):
		return
	var antigo = equipado[slot]
	equipado[slot] = it
	mochila[indice] = antigo
	# Equipar arma troca a FAMÍLIA (§13): é o que faz o combate mudar de jeito
	# ao pegar loot, em vez de só somar dano.
	if slot == "arma":
		var familia := Maestria.familia_do_item(it)
		if familia != "":
			Maestria.equipar(familia)
	EventBus.hp_heroi_mudou.emit(-1.0, GameState.hp_max())

func contar_materiais() -> int:
	var t := 0
	for it in mochila:
		if it != null and it.get("tipo", "") == "material":
			t += int(it.get("qtd", 1))
	return t

func gastar_materiais(qtd: int) -> bool:
	if contar_materiais() < qtd:
		return false
	var falta := qtd
	for i in TAM:
		var it = mochila[i]
		if it != null and it.get("tipo", "") == "material":
			var gasto := mini(int(it.get("qtd", 1)), falta)
			it["qtd"] = int(it.get("qtd", 1)) - gasto
			falta -= gasto
			if int(it["qtd"]) <= 0:
				mochila[i] = null
			if falta <= 0:
				break
	return true

func bonus_hp() -> int:
	var b := 0
	for slot in equipado:
		var it = equipado[slot]
		if it != null:
			b += int(ItemDB.stat(it, "hp"))
	return b

func mult_dano() -> float:
	var it = equipado["arma"]
	if it == null:
		return 1.0
	return 1.0 + ItemDB.stat(it, "dano_pct") / 100.0

func reducao_dano() -> float:
	var r := 0.0
	for slot in ["elmo", "escudo"]:
		var it = equipado[slot]
		if it != null:
			r += ItemDB.stat(it, "reducao_pct") / 100.0
	return minf(r, 0.6)

func ouro_extra_por_kill() -> int:
	var it = equipado["escudo"]
	if it == null:
		return 0
	return int(ItemDB.stat(it, "ouro_extra"))
