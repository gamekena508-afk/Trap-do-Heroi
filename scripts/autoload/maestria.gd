extends Node
## Progressão por arma (§13).
##
## O documento cobra "progressão por arma/classe". A versão preguiçosa disso é
## dar +x % de dano por uso — número subindo de novo. Aqui cada família tem
## **perfil de combate próprio** (alcance, cadência, arco, dano) e o uso destrava
## um passivo que só faz sentido para aquela família.
##
## Consequência de projeto: trocar de arma muda como o combate É JOGADO, e a
## maestria pune trocar por capricho — mas nunca zera, para o jogador poder
## voltar.
##
## ⚠️ Estado da arte em 2026-08-26: os GLB de machado e lança estão em geração
## (`tools/neural_pipeline/lote_armas.sh`). Enquanto não chegam, as três famílias
## usam a espada como malha e **só o comportamento difere** — isso está
## NÃO VERIFICADO no visual e registrado de propósito, não escondido.

signal maestria_subiu(familia: String, faixa: int)

## família -> perfil de combate.
##   alcance_mult : multiplica `ALCANCE_GOLPE`
##   cadencia_mult: multiplica a duração do golpe (menor = mais rápido)
##   dano_mult    : multiplica o dano do golpe
##   arco_cos     : cosseno do meio-arco (menor = arco mais largo)
const FAMILIAS := {
	"espada": {
		"nome": "Espada", "glb": "res://assets/modelos/arma/arma.glb",
		"alcance_mult": 1.00, "cadencia_mult": 1.00, "dano_mult": 1.00,
		"arco_cos": 0.35,
		"passivo": ["combo_extra", 1.0],
		"passivo_texto": "Um golpe a mais no combo.",
	},
	"machado": {
		"nome": "Machado", "glb": "res://assets/modelos/cenario/arma_machado.glb",
		"alcance_mult": 0.92, "cadencia_mult": 1.28, "dano_mult": 1.45,
		"arco_cos": 0.10,
		"passivo": ["poise_dano_pct", 0.50],
		"passivo_texto": "Cada golpe atordoa 50 % mais.",
	},
	"lanca": {
		"nome": "Lança", "glb": "res://assets/modelos/cenario/arma_lanca.glb",
		"alcance_mult": 1.55, "cadencia_mult": 0.88, "dano_mult": 0.78,
		"arco_cos": 0.72,
		"passivo": ["alcance_bonus_m", 0.6],
		"passivo_texto": "Mais meio metro de alcance.",
	},
}

## Golpes acertados para cada faixa. A última é longa de propósito: maestria
## plena tem de ser escolha de campanha, não de tarde.
const FAIXAS := [0, 60, 200, 500]
const NOMES_FAIXA := ["Aprendiz", "Praticante", "Veterano", "Mestre"]

var uso: Dictionary = {}          ## família -> golpes acertados
var familia_atual: String = "espada"

func _ready() -> void:
	for f in FAMILIAS:
		uso[f] = 0

# ------------------------------------------------------------------ perfil

func perfil(familia: String = "") -> Dictionary:
	var f := familia if familia != "" else familia_atual
	return FAMILIAS.get(f, FAMILIAS["espada"])

func faixa(familia: String = "") -> int:
	var f := familia if familia != "" else familia_atual
	var n := int(uso.get(f, 0))
	var nivel := 0
	for i in range(FAIXAS.size()):
		if n >= FAIXAS[i]:
			nivel = i
	return nivel

func nome_faixa(familia: String = "") -> String:
	return NOMES_FAIXA[faixa(familia)]

## Falta quanto para a próxima faixa. -1 quando já é Mestre.
func falta_para_proxima(familia: String = "") -> int:
	var f := familia if familia != "" else familia_atual
	var n := faixa(f)
	if n + 1 >= FAIXAS.size():
		return -1
	return FAIXAS[n + 1] - int(uso.get(f, 0))

## O passivo só vale a partir de **Veterano**. Antes disso a família é só o
## perfil de combate — senão o passivo viraria bônus de boas-vindas.
func passivo_ativo(familia: String = "") -> bool:
	return faixa(familia) >= 2

func bonus(chave: String) -> float:
	if not passivo_ativo():
		return 0.0
	var p: Array = perfil()["passivo"]
	return float(p[1]) if str(p[0]) == chave else 0.0

# ------------------------------------------------------------------- uso

## Chamado quando um golpe ACERTA. Golpe no ar não treina ninguém.
func registrar_acerto() -> void:
	var antes := faixa()
	uso[familia_atual] = int(uso.get(familia_atual, 0)) + 1
	var agora := faixa()
	if agora > antes:
		maestria_subiu.emit(familia_atual, agora)
		EventBus.toast.emit("%s: %s" % [str(perfil()["nome"]), NOMES_FAIXA[agora]],
			Color("e8c66a"))

func equipar(familia: String) -> bool:
	if not FAMILIAS.has(familia) or familia == familia_atual:
		return false
	familia_atual = familia
	EventBus.toast.emit("%s empunhada (%s)" % [str(perfil()["nome"]), nome_faixa()],
		Color("9fd6e8"))
	return true

## Qual família este item de loot representa. Determinístico pelo id: o mesmo
## item não pode virar machado numa tela e espada na outra.
static func familia_do_item(item: Dictionary) -> String:
	if str(item.get("tipo", "")) != "arma":
		return ""
	var ordem := ["espada", "machado", "lanca"]
	return ordem[int(item.get("id", 0)) % ordem.size()]

# ------------------------------------------------------------------ save

func resetar() -> void:
	for f in FAMILIAS:
		uso[f] = 0
	familia_atual = "espada"

func para_dicionario() -> Dictionary:
	return {"uso": uso, "atual": familia_atual}

func de_dicionario(d: Dictionary) -> void:
	resetar()
	if typeof(d) != TYPE_DICTIONARY:
		return
	var u = d.get("uso", {})
	if typeof(u) == TYPE_DICTIONARY:
		for f in u:
			if FAMILIAS.has(str(f)):
				uso[str(f)] = maxi(int(u[f]), 0)
	var a := str(d.get("atual", "espada"))
	familia_atual = a if FAMILIAS.has(a) else "espada"
