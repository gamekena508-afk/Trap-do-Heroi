extends Node
## Banco de itens: tipos, raridades, geração de loot.

const RARIDADES := ["Comum", "Raro", "Épico", "Lendário"]
## Português concorda em gênero: "Espada Épica", não "Épico Espada".
const RARIDADES_F := ["Comum", "Rara", "Épica", "Lendária"]
const TIPOS_FEMININOS := ["arma", "torso", "pocao"]
const CORES_RARIDADE: Array[Color] = [Color("9aa0a6"), Color("4caf50"), Color("9c27b0"), Color("e8b23a")]
const MULT_STATS: Array[float] = [1.0, 1.25, 1.6, 2.1]

var contador_ids: int = 0

## Pity (§13). Sem garantia, 3 % de Lendário significa que existe jogador que
## abre cem baús e nunca vê um — e a curva de raridade vira só estatística no
## papel. Aqui a seca é contada e o piso sobe.
##
## Duas garantias, medidas pelo caso `loot_pity` do `HERO_MUNDO`:
##   - `SECA_RARO` sorteios seguidos sem nada acima de Comum forçam Raro;
##   - `SECA_EPICO` sorteios seguidos sem Épico ou acima forçam Épico.
## O contador zera no que ele garante e **não** zera no que é mais baixo:
## receber um Raro não deve adiar um Épico já quase devido.
const SECA_RARO := 8
const SECA_EPICO := 30

var seca_raro: int = 0
var seca_epico: int = 0

func sortear_raridade(bonus_bau: bool = false) -> int:
	var pesos: Array[float] = []
	if bonus_bau:
		pesos = [25.0, 40.0, 25.0, 10.0]
	else:
		pesos = [60.0, 25.0, 12.0, 3.0]
	var r := _rolar(pesos)
	if r < 2 and seca_epico + 1 >= SECA_EPICO:
		r = 2
	elif r < 1 and seca_raro + 1 >= SECA_RARO:
		r = 1
	seca_raro = 0 if r >= 1 else seca_raro + 1
	seca_epico = 0 if r >= 2 else seca_epico + 1
	return r

func _rolar(pesos: Array[float]) -> int:
	var total := 0.0
	for p in pesos:
		total += p
	var r := randf() * total
	for i in pesos.size():
		if r < pesos[i]:
			return i
		r -= pesos[i]
	return 0

## Tabela de loot por REGIÃO e por HORÁRIO (§13).
##
## O documento cobra "tabela de loot por inimigo, região, horário e boss". Sem
## isso, matar um goblin no pântano de madrugada dá exatamente o mesmo que no
## campo ao meio-dia — e a exploração deixa de ter motivo mecânico.
##
## Cada entrada é um par [peso extra por tipo, deslocamento de raridade].
## O deslocamento é somado à raridade sorteada e depois travado no intervalo:
## nunca gera raridade inválida, mesmo se alguém escrever +9 aqui.
const LOOT_POR_BIOMA := {
	"floresta": {"tipos": ["arma"], "raridade": 0},
	"campo":    {"tipos": ["escudo"], "raridade": 0},
	"montanha": {"tipos": ["elmo", "torso"], "raridade": 0},
	"pantano":  {"tipos": ["torso"], "raridade": 0},
	"ruinas":   {"tipos": ["arma", "elmo"], "raridade": 1},
	"covil":    {"tipos": ["arma", "escudo"], "raridade": 1},
}

## De madrugada cai mais coisa boa — é o pagamento por jogar no horário em que
## as hordas saem. `RelogioMundo` é a única fonte da hora; ler `Time` aqui
## mediria o relógio da máquina, não o do mundo.
const BONUS_NOTURNO_RARIDADE := 1

func fase_da_noite() -> bool:
	var f := str(RelogioMundo.fase())
	return f == "noite" or f == "madrugada"

## Sorteia o TIPO com o peso da região. Sem região conhecida, cai na lista base.
func sortear_tipo(bioma: String = "") -> String:
	var base := ["arma", "torso", "elmo", "escudo"]
	var d: Dictionary = LOOT_POR_BIOMA.get(bioma, {})
	var favoritos: Array = d.get("tipos", [])
	# O favorito entra DUAS vezes na urna em vez de virar regra: assim a região
	# inclina o resultado sem impedir o jogador de achar as outras peças.
	var urna := base.duplicate()
	for t in favoritos:
		urna.append(t)
		urna.append(t)
	return str(urna[randi() % urna.size()])

## Raridade já com o ajuste de região e horário, travada no intervalo válido.
func sortear_raridade_contextual(bioma: String = "", bonus_bau: bool = false) -> int:
	var r := sortear_raridade(bonus_bau)
	var d: Dictionary = LOOT_POR_BIOMA.get(bioma, {})
	r += int(d.get("raridade", 0))
	if fase_da_noite():
		r += BONUS_NOTURNO_RARIDADE
	return clampi(r, 0, RARIDADES.size() - 1)

func resetar_pity() -> void:
	seca_raro = 0
	seca_epico = 0

func gerar_item(tipo: String, raridade: int = -1, bonus_bau: bool = false) -> Dictionary:
	if raridade < 0:
		raridade = sortear_raridade(bonus_bau)
	contador_ids += 1
	var m: float = MULT_STATS[raridade]
	var item := {"id": contador_ids, "tipo": tipo, "raridade": raridade, "nivel_up": 0, "qtd": 1}
	match tipo:
		"arma":
			item["dano_pct"] = int(round(20.0 * m))
		"torso":
			item["hp"] = int(round(30.0 * m))
		"elmo":
			item["hp"] = int(round(15.0 * m))
			item["reducao_pct"] = int(round(5.0 * m))
		"escudo":
			item["reducao_pct"] = int(round(6.0 * m))
			item["ouro_extra"] = int(round(2.0 * m))
	item["nome"] = nome_completo(tipo, raridade)
	return item

## Nome do item com o adjetivo depois do substantivo e no gênero certo.
func nome_completo(tipo: String, raridade: int) -> String:
	var r := clampi(raridade, 0, RARIDADES.size() - 1)
	var adjetivo: String = RARIDADES_F[r] if TIPOS_FEMININOS.has(tipo) else RARIDADES[r]
	return "%s %s" % [nome_tipo(tipo), adjetivo]

func nome_tipo(t: String) -> String:
	match t:
		"arma": return "Espada"
		"torso": return "Armadura"
		"elmo": return "Elmo"
		"escudo": return "Escudo"
		"pocao": return "Poção de Vida"
		"material": return "Material de Forja"
	return t

func aplicar_upgrade(item: Dictionary) -> void:
	item["nivel_up"] = mini(int(item.get("nivel_up", 0)) + 1, 5)

func stat(item: Dictionary, chave: String) -> float:
	var base := float(item.get(chave, 0))
	var mult := 1.0 + 0.08 * float(item.get("nivel_up", 0))
	return base * mult

func valor_venda(item: Dictionary) -> int:
	var base: int = [10, 25, 60, 150][int(item.get("raridade", 0))]
	return int(float(base) * (1.0 + 0.3 * float(item.get("nivel_up", 0))))

func desc(item: Dictionary) -> String:
	var partes: Array[String] = []
	match item.get("tipo", ""):
		"arma":
			partes.append("+%d%% dano" % int(stat(item, "dano_pct")))
		"torso":
			partes.append("+%d HP" % int(stat(item, "hp")))
		"elmo":
			partes.append("+%d HP" % int(stat(item, "hp")))
			partes.append("-%d%% dano recebido" % int(stat(item, "reducao_pct")))
		"escudo":
			partes.append("-%d%% dano recebido" % int(stat(item, "reducao_pct")))
			partes.append("+%d ouro/kill" % int(stat(item, "ouro_extra")))
		"pocao":
			partes.append("Cura 50% do HP máx")
		"material":
			partes.append("%s · usado no Ferreiro"
				% ReceitaDB.CATEGORIAS.get(item.get("categoria", "sucata"), "Sucata"))
	if int(item.get("nivel_up", 0)) > 0:
		partes.append("upgrade +%d" % int(item["nivel_up"]))
	return " · ".join(partes)
