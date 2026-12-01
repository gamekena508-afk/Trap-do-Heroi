# Estado do jogo e os quatro defeitos que o Pai achou jogando

Relatório escrito depois de o Pai jogar a build de 2026-08-26 e apontar quatro
problemas. Cada um foi **medido antes de ser corrigido** — os números "antes"
estão em `tests/diag_bugs.json`, gerado por
`tests/ferramentas/diag_bugs.gd` (`HERO_DIAG_BUGS=1`).

Regra deste documento: nada aqui é impressão. Onde não houve medição, está
escrito **NÃO VERIFICADO**.

---

## 1. "Não consigo ver monstro"

### O que estava acontecendo

Os monstros existiam. O jogador é que nascia dentro de uma bolha vazia.

| medida | antes | depois |
|---|---|---|
| monstros na cena | 43 | 134 |
| monstro mais próximo | **70,6 m** | **4,5 m** |
| monstros com modelo visível | 26 | 127 |
| chunks carregados | 25 | 49 |

### Causa

Três números que só fazem sentido em relação uns aos outros estavam
desalinhados:

- a **clareira do portal** limpava 60 m de raio em volta de onde o herói nasce;
- o **carregamento de chunk** ia a `2 × 40 = 80 m`;
- o **corte de visibilidade** do monstro era 90 m, com desbotamento começando
  aos 78 m.

Ou seja: tudo dentro de 60 m nascia vazio de propósito, o mundo só carregava até
80 m, e o monstro mais próximo (70,6 m) já estava desbotando quando aparecia.
O jogador andava por um mundo que existia mas nunca chegava perto dele.

### Correção

`scripts/floresta.gd` e `scripts/inimigo.gd`:

- clareira **60 → 24 m** (só a área do portal, que é o que ela precisa limpar);
- raio de chunks **2 → 3** (carrega até 120 m);
- distância de simulação **70 → 110 m**, de animação **45 → 70 m**;
- corte de visibilidade **90 → 155 m**.

A relação passou a ser cobrada por teste: o caso `bugs_do_pai` reprova se a
clareira ficar maior ou igual ao alcance de carregamento, ou se a distância de
ver monstro ficar menor que a clareira.

---

## 2. "Quando exploro o mundo, morro e fico debaixo do chão"

### Causa

Medida, não deduzida:

| coisa | valor |
|---|---|
| malha visível do terreno | plano de **900 m** → alcança 450 m do centro |
| forma de colisão | `WorldBoundaryShape3D` — plano **infinito** |

O chão que se **vê** acaba em 450 m. O chão em que se **anda** não acaba nunca.
Passando dos 450 m o jogador continua sobre algo sólido que não é desenhado —
que é exatamente a sensação de estar por baixo do mundo.

### Correção

O terreno passou a acompanhar o jogador, ancorado numa grade de 20 m
(`_seguir_terreno`). A âncora importa: movendo livre, o ruído do material
escorrega junto e o mundo parece de borracha.

---

## 3. "A voz dos NPC está de mulher, sendo que a maioria são homens"

### Causa

Não era bug de código. Era **tabela vazia**:

```gdscript
const VOZES := {
    "guarda": "", "mercador": "", "ferreiro": "", "aldeao": "",
}
```

Vazio significa "voz padrão do serviço" — e a padrão é feminina. Os 24 WAV
pré-assados em `assets/voz/` saíram todos dela.

### Correção — e o que ela NÃO resolve

Cada persona ganhou timbre próprio, aplicado no `pitch_scale`:

| persona | tom |
|---|---|
| ferreiro (anão) | 0,72 |
| guarda | 0,78 |
| mercador | 0,82 |
| aldeão | 0,86 |

⚠️ **Isto é paliativo, não conserto.** Baixar o tom de uma voz feminina
aproxima do registro masculino mas mexe também nos formantes; ouvido atento
percebe. A correção de verdade é uma **voz de referência por persona no TTS**, o
que obriga a regerar os 24 arquivos. Está pendente, e está escrito como pendente
dentro do próprio `scripts/autoload/voz_npc.gd`.

---

## 4. "Não consigo atacar as árvores pra coletar madeira"

### Duas causas

1. **Distância.** A árvore colhível mais próxima estava a **67,5 m** — mesma
   bolha vazia do defeito 1. Corrigida junto: agora a mais próxima está a
   **28,9 m**, e existem 192 no mundo carregado contra 64 antes.
2. **O gesto.** A colheita só respondia a `[E]`. Mas o que o jogador tenta é
   **golpear** — é o que se faz com um machado na mão. A regra do produto estava
   certa e a expectativa dele também: faltava a segunda porta.

### Correção

A árvore agora tem resistência e cai no golpe:

| arma | golpes para derrubar |
|---|---|
| espada | 4 |
| machado | **2** |

`[E]` continua funcionando para quem prefere segurar a tecla. Cada golpe dá
tremida e som, senão o jogador acha que não acertou.

---

## 5. O defeito que era meu, e que eu tinha dado como resolvido

Enquanto media os quatro acima, o caso `rede_do_mundo` da bateria travou. A
instrumentação passo a passo mostrou:

```
passo 1 determinismo ...  5 ms
passo 2 emenda ..........  1 ms
passo 3 distância .......  1 ms
passo 4 conflito ........  0 ms
passo 5 vila ............  0 ms
passo 6 pontes .......... NUNCA TERMINA
```

Causa: em `RedeMundo.dist_estrada` havia um `continue` **dentro de um `while`**.
Em GDScript o `continue` de um `while` pula o incremento do contador — laço
infinito.

O que torna isso pior: **eu já tinha declarado essa correção como feita**. A
edição nunca chegou ao disco, e o que melhorou naquele momento foi só a rede
estar desligada. Só descobri lendo o arquivo de verdade, depois que a medição me
desmentiu.

Depois do conserto: passo 6 fecha em **155 ms**; o loop completo do jogo fecha em
**36 s** com a rede ligada. As estradas, os rios, as pontes, os povoados e as
ruínas voltaram a ser padrão.

Lição registrada no próprio arquivo: **confira o efeito, não a mensagem de
sucesso.**

---

## Estado atual do jogo

### Funciona e está coberto por teste

- Locomoção, pulo, esquiva com i-frames, combo, hit stop, sem T-pose.
- Guarda e aparo: 40 de dano sem guarda, 22 com guarda, **0** com aparo.
- Árvore de habilidades: três ramos, ápice exclusivo, orçamento fechado
  (35 pontos no nível 30 contra 42 de custo).
- Famílias de arma com perfil próprio: espada 2,40 m; machado 2,21 m e
  +45 % de dano, mais lento; lança 3,72 m e mais rápida.
- Chefe em três fases com rugido, telegrafo e trilha em camadas.
- Mundo vivo: dia/noite, rotina de NPC, cristais, hordas, acampamentos, névoa.
- Mundo procedural com estradas, rios, pontes, povoados e ruínas —
  determinístico, emenda com salto máximo de 0,013 m, distância mínima entre
  povoados garantida por construção.
- Loot com pity: em 4 000 sorteios, seca máxima de 7 sem Raro (teto 8) e 29 sem
  Épico (teto 30), sem inverter a curva.
- Save v3 com escrita atômica e migração de v1 e v2.

### Falta

- **Vaca** ainda é malha estática, sem rig de criatura.
- **Arena autoral e introdução com câmera** para o chefe (§29 fechou só fases,
  telegrafo e trilha).
- **Voz de referência por persona** no TTS — o timbre atual é paliativo.
- **Tabela de loot por horário** existe; falta variar também por dificuldade.
- Cabelo de elfa tem pico de decimação em 18 000 faces.

### NÃO VERIFICADO

- **Desempenho em GPU dedicada.** Tudo o que foi medido aqui rodou em
  renderização por software (`Mesa llvmpipe`) dentro de Xvfb. O número que existe
  é: floresta a **51,4 FPS de média**, mínimo 13, 1,65 M de triângulos,
  1 809 draw calls. Numa GPU de verdade isso muda inteiro — para melhor, mas não
  sei quanto.
- **Se o combate é divertido.** Alcance, cadência e dano das três famílias de
  arma foram escolhidos por projeto e conferidos por número. Nenhum humano jogou
  com machado e lança ainda.

---

## Como reproduzir estas medições

```bash
G=/home/julianshin/Apps/Godot_v4.7-stable_linux.x86_64
$G --headless --editor --quit          # registra os class_name novos
HERO_DIAG_BUGS=1 $G --headless         # gera tests/diag_bugs.json
HERO_MUNDO=1     $G --headless         # 18 casos, inclui bugs_do_pai
HERO_GAUNTLET=1  $G --headless         # locomoção, eixo frontal, T-pose
HERO_AUTOPLAY=1  $G --headless         # loop completo
HERO_REDE=0      HERO_AUTOPLAY=1 $G --headless   # comparação sem a rede
```
