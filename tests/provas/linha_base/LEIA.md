# Linha de base de comparação visual

Estas capturas são o ponto de partida **reprodutível**. Antes delas, a
comparação visual da floresta não valia nada.

## Por que existe

Medido em 2026-08-28: três corridas da MESMA build davam brilho médio
74,1 / 40,6 / 93,0 no `floresta_chao` — amplitude de **52,4**. O ruído do
instrumento era maior que a diferença que eu vinha atribuindo a defeito do jogo
(29). Toda conclusão tirada dali era invenção.

## As duas causas, em ordem

1. **A câmera se ancorava no herói.** Ele caminhava em passos fixos, mas quem
   decide onde ele PARA é a física — árvore no caminho, declive,
   `move_and_slide`. Ancorar em `ANCORA`, uma constante do mundo, derrubou a
   amplitude para 19,9.
2. **A semente do mundo era sorteada a cada corrida.** `GameState.nova_partida()`
   chama `randi()`, então cada execução gerava um mundo diferente nas mesmas
   coordenadas. Ancorar a câmera num mundo que muda não compara nada. Com
   `seed_mundo = 424242` fixa na ferramenta:

| vista | corrida 1 | 2 | 3 | amplitude |
|---|---|---|---|---|
| `floresta_chao` | 74,9 | 75,1 | 74,8 | **0,3** |
| `floresta_alto` | 86,8 | 86,8 | 86,8 | **0,0** |

A primeira correção sozinha **não bastou**, e o `floresta_alto` até piorou
(0,6 → 6,2) antes de a segunda entrar. Vale registrar: parar na primeira causa
plausível teria deixado o instrumento pior do que estava.

## O que isso significa para a comparação com builds antigas

As capturas do commit `179ac9c` foram tiradas com o instrumento quebrado —
câmera no herói e semente sorteada. **Elas não servem de base para a floresta.**
Comparar contra elas produz números que não distinguem mudança do jogo de
mudança de mundo.

Da vila e do HUD a comparação continua válida: são pontos fixos, sem geração
procedural no enquadramento.

## Nota honesta

Os PNG **não são byte a byte idênticos** entre corridas (três hashes distintos),
apenas estáveis na medida. O que se compara aqui é brilho, saturação e fração de
pixels diferentes — não o hash.
