# CONTRATOS TÉCNICOS — BROOMMATES

Este documento trava os contratos de baixo nível do Godot 4.3+ entre sessões de IA e módulos independentes.  
Fonte superior de design: [`docs/GDD.md`](GDD.md) (**v3.1 FINAL TRAVADA**).

> **Regra de manutenção:** Qualquer PR que adicione ou altere **Collision Layers**, **Input Actions**, **Node Groups**, schemas de **Resource** ou sinais de **Autoload** **DEVE atualizar este arquivo no mesmo PR**.

---

## 1. Collision Layers 3D (Layers 1–16)

| Layer | Nome | Descrição |
| :---: | --- | --- |
| 1 | `world_static` | Piso, paredes, prateleiras, doca, Ilha-Base, módulos estáticos |
| 2 | `player` | Corpos dos magos (`CharacterBody3D`) |
| 3 | `broom` | Vassoura compartilhada (`RigidBody3D`) |
| 4 | `grabbable_loot` | Itens físicos coletáveis, Grimório, Contrato (`RigidBody3D`) |
| 5 | `detached_props` | Chapéu e barba soltos no tombo (`RigidBody3D`, `detached_prop.tscn`) |
| 6 | `enemy` | Pombo Mutante, Fiscal da Guilda, Manequim, Sombra de Fenda |
| 7 | `trap_hazard` | Áreas/corpos de armadilhas (Ventilador, Mina de Mola, Esteira) |
| 8 | `interactable` | Altares de transcrição, terminais diegéticos, portas, placas de peso |
| 9 | `winch_target` | Alvos válidos de engate do guincho (baús de balão, âncoras, loot pesado) |
| 10 | `vision_occluder` | Geometria opaca usada no raycast de LOS da cabeça do mago (Manequim) |
| 11 | `metal_magnetic` | Objetos metálicos afetados pelo **Ímã Caótico** (carrinhos, minas, latas) |
| 12–16 | *(reservado)* | Não utilizar sem atualizar este documento |

### Matriz de Colisão Recomendada (Collision Mask)

| Entidade | Layer(s) | Mask (colide/detecta) | Observações |
| --- | --- | --- | --- |
| Mundo estático | `1` *(+ `10` se opaco)* | — | Paredes e prateleiras bloqueiam LOS do Manequim |
| Mago (`wizard_player`) | `2` | `1, 2, 3, 4, 6, 7, 8` | Empurra/sofre impacto de outros magos e inimigos |
| Vassoura (`broom`) | `3` | `1, 2, 3, 4, 6, 7` | Passageiros travados no assento ignoram colisão com o próprio casco |
| Loot físico (`loot_item`) | `4` *(+ `11` se metálico, `9` se rebocável)* | `1, 2, 3, 4, 6, 7` | Dano por impacto acima de 4 m/s |
| Chapéu/Barba soltos | `5` | `1` | Quicam apenas no cenário (evita travar mago/vassoura); Pombo detecta via `Area3D` |
| Inimigos (`BaseEnemy`) | `6` | `1, 2, 3, 4, 6, 7` | Pombo também consulta grupo `detached_cosmetic` |
| Armadilhas | `7` | `2, 3, 4, 5, 6` | Ventilador afeta magos, chapéus e loot |
| Raycast LOS Manequim | *(consulta)* | `1, 6, 10` | Origem na **cabeça do mago** — nunca no frustum da câmera |
| Raio do Ímã Caótico | *(consulta)* | `11` | Raio de 10m; puxa também minas/carrinhos |

---

## 2. Input Map (`project.godot` `[input]`)

Nenhuma ação deve ser lida por tecla hardcoded em scripts de gameplay; use sempre os nomes canônicos abaixo.

### 2.1 Ações padrão (M1+ online / jogador local)

| Ação | Uso |
| --- | --- |
| `move_forward`, `move_back`, `move_left`, `move_right` | Locomoção a pé (`CharacterBody3D`) |
| `jump` | Salto / escalar borda baixa |
| `sprint` | Corrida (consome estamina e emite ruído de 6m) |
| `crouch` | Agachar |
| `grab_interact` | Agarrar item, soltar, interagir com altar/terminal, embarcar na vassoura |
| `throw_use` | Carregar arremesso ou usar item ativo (segurar para força) |
| `inspect_grimoire` | Erguer Grimório e aproximar câmera sobre o ombro |
| `inspect_contract` | Erguer Contrato da Guilda (cota/noite) sem pausar |
| `cast_spell` | Disparar magia selecionada do Grimório |
| `spell_cycle_next`, `spell_cycle_prev` | Alternar magia equipada no Grimório |
| `broom_yaw_left`, `broom_yaw_right` | Direção lateral da vassoura (Assento 1) |
| `broom_pitch_up`, `broom_pitch_down` | Altitude da vassoura (conforme tabela de assentos) |
| `broom_thrust`, `broom_brake` | Propulsão/turbo ou freio (conforme tabela de assentos) |
| `broom_action_primary` | Verbo ativo do assento (Turbo, Guincho, Escudo ou Isca) |
| `broom_horn` | Buzina Arcana (Assento 1 em grupo de 4; espanta pombos, atrai Fiscal 25m) |
| `broom_seat_swap` | Trocar de assento na vassoura em voo |
| `voice_ptt` | Push-to-talk do VoIP por proximidade (M1) |
| `voice_mute_toggle` | Mutar/desmutar microfone local (M1) |
| `ping_wheel` | Roda de pings/emotes (acessibilidade sem microfone) |

### 2.2 Split local exclusivo do M0 (2 jogadores no mesmo PC)

Prefixar ações locais do greybox M0 com `p1_` e `p2_` (ex.: `p1_yaw_left`, `p1_yaw_right`, `p1_turbo`, `p2_alt_up`, `p2_alt_down`, `p2_winch`), mantendo as ações canônicas prontas para o `PlayerInput` em rede no M1.

---

## 3. Node Groups

| Grupo | Quem entra | Quem consulta |
| --- | --- | --- |
| `players` | `wizard_player.tscn` | Inimigos, armadilhas, câmara fria, âncora |
| `broom` | `broom.tscn` | Magos, guincho, extração, Sombra de Fenda |
| `grimoire` | `grimoire.tscn` | Fiscal da Guilda, altares, balança arcana |
| `grabbable` | `loot_item.tscn`, `grimoire.tscn`, `guild_contract.tscn` | Mãos físicas do mago |
| `metal` | Itens/props metálicos (carrinhos, minas, latas) | Ímã Caótico |
| `detached_cosmetic` | `detached_prop.tscn` (chapéu/barba soltos) | Pombo Mutante, recolha pelo mago |
| `enemies` | Cenas derivadas de `base_enemy.tscn` | Magias, itens atordoadores, Sombra de Fenda |
| `noise_listeners` | Fiscal da Guilda *(e futuros ouvintes)* | `NoiseSystem` |
| `spell_altars` | `spell_altar.tscn` | Gerador de ilha, Grimório |
| `module_connectors` | `Marker3D` de encaixe nos módulos de ilha | `island_generator.gd` (BFS e snap) |

---

## 4. Schemas de `Resource` (`data/`)

Todos os arquivos de configuração são scripts `class_name` que estendem `Resource`, salvos como `.tres` em `data/`.

| Classe | Pasta | Campos principais (tipagem estrita) |
| --- | --- | --- |
| `SpellData` | `data/spells/` | `id: StringName`, `display_name: String`, `theme: StringName` (`&"everyday"` \| `&"post_apoc"`), `base_value: int`, `cooldown: float`, `max_charges: int`, `noise_radius: float`, `scene_effect: PackedScene` |
| `ItemData` | `data/items/` | `id: StringName`, `display_name: String`, `base_value: int`, `weight_kg: float`, `requires_two_hands: bool`, `is_metal: bool`, `is_scrap: bool`, `impact_damage_speed: float`, `noise_on_carry: float`, `noise_on_break: float`, `mesh_scene: PackedScene` |
| `BroomData` | `data/brooms/` | `id: StringName`, `display_name: String`, `cost: int`, `cargo_slots: int`, `max_speed: float`, `stability: float`, `wind_resistance: float`, `winch_strength: float` |
| `CosmeticData` | `data/cosmetics/` | `id: StringName`, `display_name: String`, `slot: StringName` (`&"hat"` \| `&"beard"`), `cost: int`, `unlock_hint: String`, `mesh_scene: PackedScene` |
| `RouteModifierData` | `data/modifiers/` | `id: StringName`, `display_name: String`, `description: String`, `tier_min: int`, `loot_value_mult: float`, `loot_integrity_mult: float`, `gust_strength_mult: float`, `blackout_enabled: bool`, `pigeon_flock_bonus: int`, `extra_inspectors: int` |

---

## 5. Autoloads e Sinais Canônicos

> **Atenção:** Nenhum autoload deve ser registrado em `project.godot` (`[autoload]`) antes que o respectivo script exista e esteja validado no CI.

| Singleton | Caminho | Responsabilidade | Sinais canônicos previstos |
| --- | --- | --- | --- |
| `GameManager` | `res://autoload/game_manager.gd` | Estado da partida, ciclo de 3 noites, cota e timer da Tempestade Arcana | `phase_changed(new_phase: StringName)`, `night_started(cycle: int, night: int)`, `storm_timer_updated(seconds_left: float)`, `storm_expired()` |
| `NetworkManager` | `res://autoload/network_manager.gd` | ENet (LAN dev) / Steam P2P (externo), lobby host/join, RPCs e seed | `peer_connected_game(peer_id: int)`, `peer_disconnected_game(peer_id: int)`, `seed_synced(world_seed: int)`, `connection_state_changed(state: StringName)` |
| `EconomyManager` | `res://autoload/economy_manager.gd` | Sinergias do Grimório, página arrancada (teto 2 equipadas), saldo e upgrades | `balance_changed(new_balance: int)`, `quota_updated(paid: int, target: int)`, `torn_page_saved(spell_id: StringName)`, `cycle_quota_result(success: bool)` |
| `NoiseSystem` | `res://autoload/noise_system.gd` | Pulsos de ruído com raio por fonte (buzina 25m, quebra 15m, registradora 12m, torradeira/transcrição 10m, corrida 6m) | `noise_emitted(origin: Vector3, radius: float, source_tag: StringName)` |
| `AudioManager` | `res://autoload/audio_manager.gd` | Pool de SFX 3D espaciais e troca de ambiência por módulo | `ambience_changed(zone_id: StringName)` |

---

## 6. Protocolo de Testes Automatizados (CI)

Quando a primeira suíte de lógica pura for criada (ex.: BFS do gerador, economia/sinergia, ruído), adicione o runner em `res://tests/run_tests.gd` estendendo `SceneTree`. O workflow `.github/workflows/ci.yml` executará automaticamente:

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

O script deve encerrar com `quit(0)` em sucesso ou `quit(1)` em qualquer falha de asserção.
