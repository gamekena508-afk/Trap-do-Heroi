# 📖 GUIA — Hero Hero (GDD)

> Game Design Document do RPG de ação 3D. Complementa o `PLANO_MESTRE.md`.
> Fonte de tom visual: anúncio analisado em `../copia/v1/analise_bzhhy441NOk.md`.

---

## 1. LORE — O Mundo de Eldur

Eldur era um reino próspero guardado pelos **Cavaleiros do Amanhecer**. Quando a
ordem caiu em tentação, nasceram os **Cavaleiros das Trevas** — armaduras negras
com capas vermelhas que agora servem ao **Dragão Ancião Vharkul**. Sob as ordens
de Vharkul, hordas de **homens-rato** saqueiam as vilas do reino levando gado e
capturando elfas, enquanto **goblins e orcs** ocupam as florestas.

A **Vila Carvalho** foi a última a resistir. Numa noite de ataque, um jovem
aldeão de **cabelo vermelho** — que só tinha uma tanga e um porrete de lenha —
enfrentou os ratos para salvar a vaca da vila. Os anciãos viram nele a reencarnação
do primeiro Guardião de Eldur. Cabe ao jogador provar a lenda: sair da vila fraco
e voltar forte o bastante para derrotar Vharkul.

- **Tom:** leve e cartunesco (igual ao anúncio), derrota é comédia ("TRY AGAIN?"),
  nunca punitiva.
- **Facções:** Vila Carvalho (aliados) · Horda Rato · Clã Goblin/Orc ·
  Cavaleiros das Trevas · Corte de Vharkul (dragões).
- **Expansão futura (lore já prevê):** terras além da floresta — desertos de
  demi-humanos, minas anãs tomadas, ilhas das elfas.

---

## 2. PROTAGONISTA

| Atributo | Valor |
|---|---|
| Nome | O Rubro (o jogador é a lenda) |
| Visual | Pele morena clara, cabelo vermelho espetado, olhos castanhos |
| Início | Tanga + porrete (igual ao anúncio) |
| Slots de equipamento | Arma · Torso · Elmo · Escudo (peças GLB anexadas ao bone) |

**Stats base:** HP 100 (+20/nível) · Dano corpo a corpo 10 (+4/nível) ×
multiplicador da arma · Velocidade 5 m/s · Roll com 0,4s de invulnerabilidade
(custo: stamina invisível, cooldown 1s).

**Combo de 3 golpes:** golpe 1 (1,0×), golpe 2 (1,1×), golpe 3 (1,5× + empurrão).
Janela de encadeamento: 0,6s.

---

## 3. RAÇAS E INIMIGOS (fichas)

Recolor em runtime: 1 GLB + `EnemyConfig` (Resource) com cor de material,
escala, stats e ouro/XP.

| Base | Variante | Cor (hex) | Escala | HP | Dano | XP | Ouro |
|---|---|---|---|---|---|---|---|
| Homem-rato | Rato-guerreiro | `#b8b0a6` | 1.0 | 30 | 6 | 12 | 5 |
| Homem-rato | Rato-arqueiro | `#8f867c` | 1.0 | 20 | 8 | 14 | 7 |
| Homem-rato | Rato-chefe (camp) | `#c9463d` | 1.4 | 120 | 14 | 60 | 40 |
| Goblin | Goblin verde | `#5f9e3e` | 0.9 | 40 | 8 | 18 | 10 |
| Goblin | Orc | `#7a4f2d` | 1.5 | 90 | 16 | 45 | 30 |
| Goblin | Demi-humano | `#c98d5a` | 1.1 | 60 | 12 | 30 | 20 |
| Cavaleiro | Cavaleiro das trevas | `#2b2b33` capa `#b01818` | 1.2 | 200 | 22 | 90 | 60 |
| Cavaleiro | Cavaleiro vermelho | `#6e1414` capa `#e0c060` | 1.3 | 300 | 30 | 140 | 90 |
| Cavaleiro | Cavaleiro caos (MINI-BOSS) | `#4a2a6e` capa `#20e0c0` | 1.6 | 600 | 45 | 350 | 250 |
| Dragão jovem | — | `#3e7a5e` | 2.0 | 500 | 35 | 300 | 200 |
| Dragão ancião (BOSS) | Vharkul | `#1e1e28` barriga `#b01818` | 3.5 | 3000 | 60 | 1500 | 1000 |
| Aldeão | Mercador | túnica `#3e6ea8` | 1.0 | — | — | — | — |
| Aldeão | Guarda | armadura `#8a8f98` | 1.05 | — | — | — | — |
| Aldeão | Ferreiro | avental `#6e3a1e` | 1.05 | — | — | — | — |
| Vaca | Malhada | `#f0ede6` manchas `#2e2a26` | 1.0 | — | — | — | — |

**Escala por distância:** inimigos a mais de X metros da vila ganham
`+5% HP e dano a cada 50m` (cap +100%).

---

## 4. FÓRMULAS DE PROGRESSÃO

- **XP pra próximo nível:** `xp_necessario = round(50 * nivel^1.5)`
- **Level up:** +20 HP máx (cura total), +4 dano base, flash "LEVEL UP!"
- **Drop de equipamento:** 12% por inimigo comum; chefe de acampamento 100%.
- **Raridade:** Comum 60% · Raro 25% · Épico 12% · Lendário 3%
  (baús: 25/40/25/10)
- **Multiplicador de stats por raridade:** Comum 1,0× · Raro 1,25× · Épico 1,6× ·
  Lendário 2,1×
- **Peças:** Arma = +dano% · Torso = +HP máx · Elmo = +HP e -dano recebido% ·
  Escudo = -dano recebido% e +ouro por kill
- **Ferreiro:** upgrade por material (drop de inimigo) + ouro;
  cada nível de peça = +8% nos stats da peça (máx +5)
- **Morte:** perde 10% do ouro, mantém tudo o resto, respawn na vila

---

## 5. MUNDO PROCEDURAL

- **Seed** salva no save; mesma seed = mesma floresta.
- Geração por chunks de 40×40m ao redor do jogador (raio de 3 chunks):
  - Árvores: 12–20/chunk (PolyHaven/primitivos, colisão cilíndrica)
  - Pedras: 2–5/chunk
  - Inimigos: 3–6/chunk, tipo escolhido por faixa de distância da vila
  - Baús: 8% por chunk
  - Acampamento (mini-boss + 3 lacaios): 1 a cada 3 chunks na faixa distante
- **Clareira da vila:** raio de 60m sem inimigos nem geração (zona segura).
- Limpeza de chunks distantes (> 5 chunks) pra segurar memória.

---

## 6. QUESTS (v1, simples e expansíveis)

Guarda entrega em lista fixa v1:
1. "Praga de Ratos" — mate 8 Ratos-guerreiros → 100 ouro
2. "Dentes pra Ferreiro" — colete 5 presas (drop de rato) → material x3
3. "O Acampamento" — derrote 1 Rato-chefe → peça Épica garantida
4. "Sombra na Clareira" — derrote o Cavaleiro caos → 500 ouro
5. "Vharkul" — derrote o Dragão Ancião → fim da v1 (créditos + "EXPANSÃO EM BREVE")

---

## 7. UI (estilo do anúncio)

- Paleta: verde botão `#7ab648`, vermelho perigo `#c9463d`, madeira `#6e4a2a`,
  pergaminho `#f0e6c8`, dourado raridade `#e8b23a`
- Fonte gorda arredondada (padrão hyper-casual)
- HUD: canto sup. esq. HP + XP; sup. dir. ouro + minimapa; inf. hotbar poção;
  botão mochila
- Telas empilhadas via UIManager (voltar sempre fecha a de cima)
- **TRY AGAIN:** fundo escurecido, herói "apanhado" (pose de dano), botões
  YES (verde) / NO (vermelho que foge pro menu)

---

## 8. ÁUDIO

- Menu: tema calmo de flauta/laute (loop)
- Floresta: percussão leve (loop)
- Boss: trilha tensa
- SFX: swing (3 variações), hit, moeda, baú, level up fanfare, morte, UI click
- Fontes v1: geradas proceduralmente no Godot (AudioStreamGenerator) ou CC0

---

## 9. CONTROLES

| Ação | PC | Mobile |
|---|---|---|
| Mover | WASD | joystick esquerdo |
| Câmera | mouse (capturado) | arrastar lado direito |
| Atacar | clique esq. / J | botão A |
| Esquivar | espaço / K | botão B |
| Interação (NPC/baú) | E | botão contextual |
| Inventário | TAB / I | botão mochila |
| Pausa | ESC | botão pause |

---

## 10. SAVE (JSON em user://save.json)

```json
{
  "seed": 123456,
  "nivel": 7, "xp": 830, "ouro": 1240,
  "hp_max": 240, "posicao": [12.5, 0, -8.0],
  "inventario": [{"id":"espada_rara","raridade":1,"nivel_up":2}],
  "equipado": {"arma":"espada_rara","torso":null,"elmo":null,"escudo":null},
  "materiais": 14, "quests": {"1":"done","2":"active"}
}
```
