# Roadmap e status — direção V4

**Estados:** implementado e testado / parcial / planejado / não verificado.
**Fonte narrativa principal:** [LORE_COMPLETA_V4.md](LORE_COMPLETA_V4.md).
**Fonte de bosses:** [MATRIZ_SAGAS_INIMIGOS_V1.md](MATRIZ_SAGAS_INIMIGOS_V1.md).
**Combate:** [SISTEMA_COMBATE_TRIO_E_TROCA_V1.md](SISTEMA_COMBATE_TRIO_E_TROCA_V1.md).

| Entrega | Estado | Verificação necessária |
|---|---|---|
| Novo nome e repositório privado | implementado e testado | repo e push já verificados |
| Lore V4 com nove primeiros, expansão e rede de inimigos | planejado | documentado, ainda requer aprovação narrativa |
| Modelos herdados e jogo base | não verificado | import, cenas e testes Godot |
| Equipe genérica + save v4 | parcial | rodar, validar save e regressões |
| Rubro + dois aliados com controle alternável | planejado | protótipo de input, câmera, IA e HUD |
| Recrutamento por saga / convidado temporário | planejado | distinguir cadastro, save, missões e cenas |
| Acolhimento, boss de Carvalho, Kael, capital e rapto | planejado | primeira demo jogável |
| Faelynn parda cabelo branco: modelo e saga da forja | planejado | rig, cenas de ferraduras, boss e save |
| Gorô, arena forjada e Rokk contra infiltrado demoníaco | planejado | duelo não letal, Varnek, repercussões |
| Mira reescrita / Confessor de Tinta | planejado | aprovação criativa e implementação |
| Braska demônia de asas brancas + Grimal | planejado | modelo, voo, magia, boss e diálogos |
| Banru vs Kazan, Rûm e Flora com bosses próprios | planejado | cenas e mecânicas regionais |
| Marechal, Vharkul, Rei Demônio e final | planejado | campanha e estados de mundo |
| Elenco posterior aos nove e regiões de expansão | planejado | catálogo dinâmico, saves e integração |
| Teste humano de ritmo anime / ação em trio | planejado | jogo real, logs, capturas e aprovação |

## Ordem de produção
P0 — Revalidar importação Godot, saves e base; inventariar modelos existentes e ausentes.

P1 — Prova do jogo de ação em trio: swap de líder, IA, câmera, vida/energia, troca em combo e save.

P2 — Prólogo completo: acolhimento em Carvalho -> batalhas -> chefe -> fama -> Kael -> primeira viagem -> capital -> rapto da princesa.

P3 — Núcleo da Arena: modelo e saga de Faelynn -> presença e duelo com Gorô -> Rokk -> Varnek demônio infiltrado -> consequências regionais.

P4 — Rede dos infiltrados; sagas de Mira em revisão, Rûm, Braska, Banru, Flora e Kael definitivo.

P5 — Guerra dos selos, Marechal, Vharkul, Rei Demônio, final e epílogos; preparar novos territórios e companheiros sem teto de 9.

P6 — Polimento, animações, áudio, rig, efeitos, balanço, NPCs vivos, validação PC/gamepad e testes humanos.

**Critérios de regressão:** máximo 3 combatentes; nunca quarto personagem; NPCs únicos; sem recrutamento antes do fim da saga; convidado temporário não equivale a recrutado; derrotas não letais; save antigo preservado; trocas de controle sem perda de câmera; nova expansão pode adicionar 10º companheiro sem migração destrutiva.
