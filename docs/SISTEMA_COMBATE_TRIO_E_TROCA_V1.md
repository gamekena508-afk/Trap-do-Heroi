# TRAP DO HERÓI — SISTEMA DE COMBATE EM TRIO E TROCA DE CONTROLE V1
**Estado: especificação de design; não implementado nem validado.**
**Visão:** action RPG 3D de estética anime; referências estruturais de jogos de ação com trocas rápidas e golpes combinados, sem copiar personagens, animações ou interfaces de outra franquia.

## 1. Regra irrevogável do núcleo
- Exatamente até **três personagens em batalha ao mesmo tempo**: o Rubro + dois aliados, escolhidos entre um elenco desbloqueado que pode crescer após a primeira leva de nove.
- **Qualquer um dos três pode ser controlado diretamente** pelo jogador, sem ficar obrigado a controlar Rubro.
- Ao alternar, o personagem anterior passa imediatamente a IA de companheiro e conserva vida, cooldown, efeitos de estado e posição. O novo personagem torna-se líder controlado com sua própria câmera.
- A troca não invoca quarto personagem nem cria clone. Personagem temporário ocupa um dos dois slots de aliados e também é controlável se a missão permitir, exceto quando a narrativa exigir comando exclusivo em uma cena especial.
- O Rubro continua presente e relevante na história mesmo quando quem está sob controle é Gorô, Faelynn, Braska ou outro membro da party.

## 2. Comandos propostos para teclado e controle
**Não reatribuir controles existentes sem verificar project.godot.** Padrão inicial proposto:
- Mouse/teclado: tecla de alternar aliado anterior, tecla de alternar aliado seguinte (sugestão: Z e X), ação de auxílio de aliado (sugestão: C), especial combinado por comando com modificador (sugestão: R com medidor).
- Controle: ombro esquerdo/direito alterna; gatilho + face chama assistência; especial combinado exige medidor e animação.
- HUD permanente mostra retratos, ícones, barras de HP/energia, efeitos e habilidade característica dos 3. Troca imediata visualmente, com transição curta e legível.
- O jogador não deve perder lock-on nem câmera durante uma troca próxima ao boss; teste específico de troca no meio de esquiva/aparo e durante hitstun.
- Quando a troca é proibida por narrativa (cutscene, personagem caído, tutorial específico), mostrar feedback claro; nunca ignorar entrada silenciosamente.

## 3. Arquitetura proposta no Godot
**Estado persistente — autoload Equipe / PartyState:**
- catalogo_dinamico: todos os possíveis personagens; inicialmente nove definidos no volume um, sem limite numérico fixo de nove.
- recrutados: IDs realmente liberados após cada saga.
- convidados: IDs temporários e período/quest da missão, sem serem automaticamente recrutados.
- party: Rubro + até 2 companheiros; não duplicar convidado e recrutado.
- active_control_id: entre os três presentes; alternar controle não altera roster permanente.
- vínculo, nível, habilidades, cooldowns, equipamento, árvore e recursos individuais por ID.
- personagem_incapacitado: estado não remove narrativa; possui recuperação/revive conforme regra de combate.
- progresso_saga: encontrado, rival, apresentação, clímax, liberado, permanente (saga não concluída => não recrutado).

**Runtime proposto — PartyController:**
- Recebe um único fluxo de Input/câmera para personagem controlado; outros dois executam PartyAI.
- Um controlador local por avatar implementa mesmas interfaces de locomoção e combate, com caminhos de IA ou Input, não duplicações de herói em scripts.
- Transição atômica troca posse de input e câmera e atualiza foco/HUD; preserva animação válida; não troca num ataque que teleporte a arma sem interpolação.
- Aliados seguem formações com navegação, avoidance, slots de posição e teleporte apenas em casos excepcionais fora da visão do jogador.
- Combate com alvo, linha de visão, alcance, resistência, lock-on, dano de área e friendly fire configurável.
- Salvar após trocas e transições; ao carregar, se o personagem controlado não estiver disponível, voltar a Rubro sem sobrescrever sua party ou save antigo.

## 4. Troca contextual: jogar como o aliado
- **Rubro**: combate adaptável de espada, esquiva, guarda, aparo e equipamentos.
- **Kael**: escudo e defesa com contra-ataque. Tutorial de ajuda de aliado na primeira missão.
- **Gorô**: contra-ataques precisos e esgrima rápida; silêncio é comunicação, não debuff.
- **Faelynn**: martelo, postura de forja, ataque que quebra armadura e conserto de mecanismo.
- **Rokk**: socos de curta distância, agarrão, quebra de postura.
- **Mira (em revisão)**: selos de tinta, ilusão, clones temporários de feitiço (não clones persistentes).
- **Rûm**: golpe de impacto, absorção, abrir caminho.
- **Braska**: magia arcana avançada, mobilidade por asas brancas e limites de recurso/selos de história.
- **Banru**: nunchaku, combos móveis, flanco.
- **Flora**: controle de raízes, cura e debuffs; jogável como suporte, não somente seguidora IA.

## 5. Três níveis de sinergia
1. **Assistência imediata:** comando chama aliado próximo para interromper, bloquear, puxar agro ou iniciar sequência. Exige faixa de alcance e cooldown. IA não teleporta pela parede.
2. **Troca com continuidade:** Rubro lança inimigo; alterna para Rokk que intercepta com soco; alterna para Faelynn para quebrar armadura. Momento breve de 'janela de combo' sem invulnerabilidade infinita.
3. **Técnica de dupla/trio:** habilidade desbloqueada por vínculo e saga; um ou dois parceiros participam, mantendo o limite de três. Exemplos: 'Forja do Punho' (Faelynn + Rokk), 'Ritmo de Três Golpes' (Rubro + Gorô + Kael quando disponível), 'Tempestade Rúnica' (Faelynn + Rûm + Braska, se todos ativos em formação).

**Exemplo de boss Varnek na Arena:**
- Jogador controla Rubro, Faelynn é IA. Lutam não letal contra Gorô, que será recruta futuro.
- Ao surgir prova da manipulação, o jogo muda a missão para interromper Varnek; Gorô pode tornar-se **aliado de cena**, mas isso não deve criar quarto avatar na party. Se houver Rubro + Faelynn + Gorô, a formação possui 3; Rokk participa do ambiente/cutscene enquanto não substitui um aliado em slot.
- O jogador alterna para Faelynn e quebra mecanismo de correntes da arena; volta a Rubro para aparar golpes; caso Gorô ocupe terceiro slot temporário autorizado, pode controlá-lo para duelar com Varnek após o resgate.
- Rokk pode atuar como NPC protegido ou chefe de duelo separado; após sua saga encerrada entra no catálogo e pode substituir um dos dois aliados, sem ultrapassar 3.

## 6. Construção de bosses para o combate em trio
- **Papéis diferentes:** absorção, interrupção, dano sustentado, cura/controle, perseguição/posicionamento. Uma luta não pode ser trivializada pelo trio ignorando padrões.
- **Telegraphs legíveis:** ataques fortes indicados por postura, áudio, iluminação e sombra, não texto intrusivo.
- **Janelas de troca:** após quebra de postura, antecipação de ataque ou interrupção do inimigo; evitar gatilhos que sempre zeram combos.
- **Sinergia dos rivais:** Varnek tenta separar membros por correntes; Grimal prende asas, Kazan desarma nunchaku; boss da forja cria poças de metal onde a habilidade da Faelynn é útil.
- **Capacidades de cada jogador:** boss deve poder ser concluído com diferentes composições, sem travar a campanha porque um personagem não foi recrutado. Se exigir habilidade especial, fornecer objeto ambiental/solução alternativa.
- **Dificuldade:** HP e padrões variam por versão de encontro, não multiplicar HP cegamente por 3. Foco na IA dos inimigos que reage a trocas.
- **Boss cinematográfico não substitui jogabilidade.** Primeiro enquadrar a ameaça e dar controle; cutscenes breves, opção de pular após primeira vez.

## 7. Testes de aceite
- 1, 2 e 3 personagens no campo, **nunca 4**, contando convidados.
- Possível alternar para qualquer aliado habilitado; volta de controle para Rubro.
- Troca funciona durante movimento, combo, aparo, lock-on, câmera e navegação; condições inválidas recebem feedback.
- Vida, stamina, mana, efeitos e equipamento individuais persistem na troca, no save e no carregamento.
- IA assume corpo do personagem anterior e segue o jogador sem duplicação nem perda de orientação.
- Não há ataques através de paredes, teleporte visível gratuito, combate congelado ou inércia ao assumir líder.
- Em batalha de arena Rubro + Faelynn vs Gorô, o sapo NÃO morre nem é recrutado antes da resolução.
- O amigo Kael sai após missão temporária, mas seu save preserva a relação; entra permanentemente apenas após saga.
- Com os nove iniciais, seleção de membros funciona; ao adicionar décimo ou décimo primeiro personagem de expansão, save e UI continuam funcionando (roster não fixo em 9).
- Inclusão de nova classe é orientada por configuração, não por uma cópia inteira dos scripts antigos.

## 8. Sequência real de implementação
1. **Prova técnica mínima:** dois personagens com mesmo controlador, troca de input/câmera no mapa atual, testes de perda de estado.
2. **Trio funcional:** Rubro + 2 aliados de protótipo (modelos temporários), IA combatente competente, mira/lock-on, troca sem teleporte e HUD próprio.
3. **Identidades e classes:** gerar/importar modelos corretos, rig/AnimationTree, golpes únicos por papel; começar Kael, Faelynn, Gorô e Rokk.
4. **Combos e assistência:** pelo menos 1 técnica de dupla, 1 de trio e combate com janela de troca; depois expandir.
5. **Integração de narrativa:** Kael convidado e arena Rubro+Faelynn contra Gorô; recruta após saga.
6. **Balanceamento:** controles PC e gamepad, desempenho com 3 avatars e múltiplos inimigos, regressões, save e UX de reatribuição.
Não declarar esse plano implementado até cada linha passar por testes e partida humana.
