## 1. Collision Layers 3D (Layers 1–16)

| Layer | Nome | Descrição |
| :---: | --- | --- |
| 1 | `world_static` | Piso, paredes, prateleiras, doca, Ilha-Base, módulos estáticos |
| 2 | `player` | Corpos dos magos (`CharacterBody3D`) |
| 3 | `broom` | Vassoura compartilhada (`RigidBody3D`) |
| 4 | `grabbable_loot` | Itens físicos coletáveis e o Grimório (`RigidBody3D`) |
| 5 | `detached_props` | Chapéu e barba soltos no tombo (`RigidBody3D`, `detached_prop.tscn`) |
| 6 | `enemy` | Pombo Mutante, Fiscal da Guilda, Manequim |
| 7 | `trap_hazard` | Áreas/corpos de armadilhas (Ventilador, Mina de Mola, Esteira, §7.13), a tábua da gangorra (§7.14) e os destroços da travessia (§4.5) |
| 8 | `interactable` | Altares de transcrição, terminais diegéticos, portas, placas de peso |
| 9 | `winch_target` | Alvos válidos de engate do guincho (baús de balão, âncoras, loot pesado, mago de paraquedas aberto, §7.6). Quem pega um alvo na mão ou guarda no cesto o tira desta layer; o `Marker3D` `HookPoint` do alvo, se houver, é onde o gancho prende |
| 10 | `vision_occluder` | Geometria opaca usada no raycast de LOS da cabeça do mago (Manequim) |
| 11 | `metal_magnetic` | Objetos metálicos soltos que o **Ímã Caótico** puxa (§7.9): loot com `is_metal`, carrinhos e minas. Quem pega um deles na mão ou guarda no cesto o tira desta layer, como na 9 |
| 12 | `acoustic_zone` | Zonas de eco dos módulos (`AcousticZone`, §5.2). Só os sons do mundo a olham, pela `area_mask` |
| 13 | `carry_block` | O que o item nas mãos passa por cima: assentos e placas de assento da vassoura (`CarryBlock` em `broom_seat.tscn`) e guincho, buzina e escudo erguido (`NoseCarryBlock` em `broom.tscn`). Só o item nas mãos olha essa layer. Assento escondido sai dela, e a vassoura em voo também |
| 14 | `carry_under` | Tábuas das placas da arena (`keeps_carried_items` do `SignBoard`), altas demais para passar por cima: o item passa por baixo. Só o item nas mãos olha essa layer |
| 15–16 | *(reservado)* | Não utilizar sem atualizar este documento |

### Matriz de Colisão Recomendada (Collision Mask)

| Entidade | Layer(s) | Mask (colide/detecta) | Observações |
| --- | --- | --- | --- |
| Mundo estático | `1` *(+ `10` se opaco)* | — | Paredes e prateleiras bloqueiam LOS do Manequim. Vidro ou gelo sólido fica num corpo só dele, sem a `10`, como o `Ice` da câmara fria. Disciplina cobrável: módulo de ilha (M3.2/M3.3) só está pronto com geometria opaca também na layer `10` e teste de LOS do M3.8 passando — contrato sem teste vira decoração |
| Mago (`wizard_player`) | `2` *(+ `9` com o paraquedas aberto)* | `1, 2, 3, 4, 6, 7, 8` | Empurra/sofre impacto de outros magos e inimigos. Em cima de um deles o mago não é levado junto: `platform_floor_layers` deixa de fora as layers 2 e 6 |
| Vassoura (`broom`) | `3` | `1, 2, 3, 4, 6, 7` *(sem a `2` nos 0,9 s da decolagem)* | Passageiros travados no assento ignoram colisão com o próprio casco. Não sente o item nas mãos de um mago. Os dois são corpos que a física não move, e prenderiam a vassoura no chão |
| Loot físico (`loot_item`) | `4` *(+ `11` se metálico, `9` se rebocável)* | `1, 2, 3, 4, 6, 7` | Dano por impacto acima de 4 m/s |
| Caixa compartilhada (`shared_crate`) | `4, 9` | `1, 2, 3, 4, 6, 7` | Loot rebocável do M1.4 (§7.5), ainda sem dano |
| Carrinho de mercado (`shopping_cart`) | `4, 9, 11` | `1, 2, 3, 4, 6, 7` | Uma caixa pesada de metal, que não é loot (§7.5) |
| Grimório (`grimoire`) | `4, 9` | `1, 2, 3, 4, 6, 7` | Uma caixa como as outras (§7.7). Perdido, fica sem layer nenhuma até a próxima noite |
| Poste de amarração (`mooring_post`) | `1, 9` | nenhuma | Alvo fixo: o guincho puxa a vassoura até ele |
| Altar de transcrição (`spell_altar`) | `1, 8, 10` | nenhuma | Sólido e opaco. Quem procura o altar usa o grupo `spell_altars`, não a física |
| Chapéu/Barba soltos | `5` | `1` | Quicam apenas no cenário (evita travar mago/vassoura); Pombo e armadilhas detectam via `Area3D`. Os dos outros magos também ficam na `5`, mas só o dono os pega |
| Inimigos (`BaseEnemy`) | `6` | `1, 2, 3, 4, 7` | Tira do caminho o loot e as caixas, sem quebrar nada (§7.15). A Sombra de Fenda não fica em layer nenhuma e não colide com nada |
| Pombo Mutante (`pigeon`) | `6` | `1, 3, 7` | Voa por cima de magos e loot sem tocar neles. O `Area3D` `Hurt` dele, sem layer e com mask `4`, sente o que é arremessado nele. O que ele rouba acha pelos grupos `detached_cosmetic` e `grabbable`, não pela física |
| Ventilador (`industrial_fan`) e Esteira (`conveyor`) | `1, 7, 10` | nenhuma | Sólidos e opacos. A esteira leva o que toca nela |
| Mina de mola (`spring_mine`) | `7, 11` | `1, 3, 4, 6, 7` | Corpo solto de metal, que só o Ímã Caótico move (§7.13): sem a `2`, nenhum mago a empurra. Sai da `7` enquanto dispara |
| Vento do ventilador e gatilho da mina | `7` | `2, 3, 4, 5, 6` | Afetam magos, inimigos, chapéus e loot |
| Placas de peso (`WeightPad`) | `8` | `2, 4, 6` | O que pesa: magos, inimigos e caixas soltas (§7.14) |
| Pontas da gangorra (`WeightPad`) | `7` | `2, 4, 6` | A baixa vê também a `5`, porque arremessa os chapéus |
| Porta das placas (`weight_plate_door`) e porta sem energia (`power_door`) | `1, 10` | nenhuma | As duas folhas são o mesmo `Shutter`. A das placas procura quem está embaixo dela nas layers `2, 3, 4, 6` |
| Tábua da gangorra (`launch_seesaw`) | `7` | nenhuma | Sai da `7` por 0,1 s quando vira, para não prender quem ela arremessa. O pé dela fica nas layers `1` e `10` |
| Destroços da travessia (`DebrisField`) | `7` | nenhuma | `AnimatableBody3D` que giram devagar. A vassoura bate neles como em qualquer parede (§4.1) |
| Raycast LOS Manequim (`HeadSight`) | *(consulta)* | `1, 6, 10` | Origem na **cabeça do mago** — nunca no frustum da câmera. Param o olhar a `10` e outro inimigo; o que só tem a `1`, como vidro e gelo, ele atravessa (§7.15) |
| Raio do Ímã Caótico | *(consulta)* | `11`, e `1` para a parede | Raio de 10 m em volta de quem lança; parede no meio impede |
| Item nas mãos (`CarryCollision`) | *(consulta)* | `1, 8, 13, 14` | Recua até o corpo do mago para não entrar em parede (raio só com `1, 8`). Passa por cima do que é mais baixo que o peito dele (1 m) e dos assentos, placas, guincho, buzina e escudo da vassoura (até 2,25 m), e por baixo das tábuas das placas da arena. Quina que o giro enfia em algo baixo sobe na hora. Sem a `3`: o item passa pelo casco da vassoura |
| Mira e gancho do guincho | *(consulta)* | `1, 9` | Alcance de 14 m a partir do nariz da vassoura; parede ou outra carga no meio impede |

---

