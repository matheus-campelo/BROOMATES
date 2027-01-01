## 3. Node Groups

| Grupo | Quem entra | Quem consulta |
| --- | --- | --- |
| `players` | `wizard_player.tscn`, `remote_wizard.tscn` (mago de outro computador, §7.2) | Inimigos, armadilhas, câmara fria, âncora |
| `asleep` | `remote_wizard.tscn` a bordo cujo jogador caiu (§7.2) | Tripulação da vassoura |
| `broom` | `broom.tscn` | Magos, guincho, extração |
| `grimoire` | `grimoire.tscn` | `GreyboxArena` (a queda, §7.7), `CrewPrompts`, Fiscal da Guilda, balança arcana |
| `grabbable` | `loot_item.tscn`, `grimoire.tscn` (§7.7), `shared_crate.tscn` e `shopping_cart.tscn` (§7.5) | Mãos físicas do mago, faíscas da batida (`VfxDirector`, §7.5) |
| `detached_cosmetic` | `detached_prop.tscn` (chapéu/barba soltos) | Pombo Mutante, recolha pelo mago |
| `enemies` | `base_enemy.tscn` e as cenas derivadas dela, menos a Sombra de Fenda (§7.15) | Magias |
| `mannequins` | `mannequin.tscn` | O mago, que anda sem tirar os olhos dele (§7.15) |
| `warding_lights` | O `OmniLight3D` de `lantern.tscn` e o do `cursed_toaster.tscn` | A Sombra de Fenda, que eles atrasam até onde iluminam (§7.15), e o `Blackout`, que apaga as outras luzes da ilha (§7.11) |
| `lent_lanterns` | `lent_lantern.tscn` | `Blackout` (§7.11), que as recolhe no fim da noite |
| `noise_listeners` | `base_enemy.tscn` e as cenas derivadas dela, menos a Sombra de Fenda, ou qualquer `Node3D` com `hear_noise` (§5.5) | `NoiseSystem` |
| `enemy_ground` | `Route` (a ilha com os módulos da noite), `TrapSync`, `PuzzleSync` e o `NoWayForEnemies` de cada mina | Por onde os inimigos andam e voam (`EnemySync/Ground` e `EnemySync/Air`, §7.15) |
| `pigeon_claws` | As garras de cada `pigeon.tscn` (`PigeonClaws`) | O pombo, para não roubar o que outro já levou |
| `spell_altars` | `spell_altar.tscn` | `GrimoireSync` (§7.7), `CrewPrompts`, `NightEnemies` (§7.15) |
| `module_connectors` | `Marker3D` de encaixe nos módulos de ilha | `IslandLayout` (§7.12) |
| `interactable` | `Interactable` (§12.1), na layer 8: o que um mago a pé usa com E ou X | `InteractDecision` |
| `loot_spots` | `Marker3D` na ilha, cada um o lugar de uma peça; há mais lugares do que peças | `LootSync` (§7.10) |
| `trap_spots` | `Marker3D` no chão dos módulos, com 1,7 × 4 m livres ao longo do `-Z` dele, 2,4 m de altura no meio e nenhum `loot_spots` ou `cart_spots` até 6,5 m à frente. A armadilha não toca nem sopra as placas e a gangorra (§7.14) | `TrapSync` (§7.13) |
| `mines` | `spring_mine.tscn` | `TrapSync` (§7.13) |
| `sky_chests` | Os `LootItem` da arena que penduram de balões na travessia, depois de todos os outros | `SkyChests` (§4.5) |
| `fans` e `conveyors` | `industrial_fan.tscn` e `conveyor.tscn` | Os testes |
| `nest_spots` | `Marker3D` nos módulos, a pelo menos 2 m do chão, com algo sólido embaixo e espaço para um pombo sentado (1,7 × 1,7 × 1,6 m) | `NightEnemies` (§7.15), só os que ficam a até 3 m do chão |
| `gust_spots` | `Marker3D` na borda do estacionamento, a 3 m do chão, com o `-Z` para dentro da ilha. À frente, chão em toda a largura e em todo o alcance da rajada; `gust_aside_m` atrás, só o abismo | `EdgeGusts` (§7.11), que põe as nuvens da Ventania em três deles |
| `mannequin_spots` | `Marker3D` no chão da câmara fria, com o `-Z` virado para uma porta e 1,2 × 1,2 × 2 m livres, onde nenhuma armadilha alcança | `NightEnemies`, que põe o Manequim de Vitrine em um deles (§7.15) |
| `seesaw_spots` | `Marker3D` no chão das caixas, embaixo do teto rasgado, com 1,44 × 3,8 m livres ao longo do `-Z` dele e o céu aberto em cima | `PuzzleSync` (§7.14) |
| `high_altar_spots` | `Marker3D` no teto das caixas, a 4,86 m do chão, com lugar para um altar. Da gangorra até ele, por cima, não há nada sólido | `PuzzleSync` (§7.14) |
| `plate_door_spots` | `Marker3D` na única porta do escritório do cofre, com o `-Z` para fora e 3,56 × 3,28 × 0,7 m livres | `PuzzleSync` (§7.14). As duas placas de fora ficam no módulo vizinho, e todo módulo com porta norte tem lugar para elas |
| `cold_rooms` | A raiz do módulo da câmara fria | `MarketLight` (§10) |
| `locked_spots` | `Marker3D` atrás de cada `power_door.tscn` | `LootSync` (§7.10) |
| `carts` | `shopping_cart.tscn` | `LootSync` (§7.10) |
| `cart_spots` | `Marker3D` na ilha, um para cada carrinho, já virado para onde ele fica | `LootSync` (§7.10) |
| `running_generators` | `GeneratorMotor`, só enquanto está ligado | `PowerDoor` (§12.1) |
| `broom_stands` | `broom_stand.tscn` | `BroomShop` (§7.10) |
| `cosmetic_stands` | `cosmetic_stand.tscn` | `Wardrobe` (§7.11) |
| `radios` | O `Radio` da Ilha-Base e o do estacionamento, cada um com um `Visual` (`Node3D`) e um `News` (`SignBoard`, §10) | `RadioFenda` (§7.16) |
| `acoustic_zones` | Cada `AcousticZone` (`acoustic_zone.tscn`) dos módulos cobertos | `AcousticZone.at`, para o eco da voz (§5.2) e a porta fechada (§7.4) |
| `still` | `sign_board.tscn` e as cenas que herdam dela: o script só escolhe a aparência, e nada ali se move | `MeshMerge` (§10), que junta as peças delas com as do lugar |

**Metas de item agarrável (contrato):** no `RigidBody3D` do grupo `grabbable`, `heavy: bool` (default `false`; na cena, `metadata/heavy = true`) decide peso nas mãos/animação (`PlayerHands`) e valor base no cesto; `score_value: int` opcional vence o base (pesada 150 / leve 50); `integrity: float`, de 0 a 1 (default 1), multiplica o valor; `tool: bool` (default `false`) diz que `throw_use` usa o item em vez de arremessar, e quem a escreve é o `LootItem`; `title: String` (default "caixa") é o nome no aviso de pegar do que não é loot. Quem lê e escreve valor e integridade é o `ItemWorth` (`scenes/objects/item_worth.gd`): `points_of`, `integrity_of`, `set_integrity`. O `LootItem` (§7.10) escreve todas a partir do `ItemData`; ausência = leve, 50 e inteiro, nunca erro.

---

