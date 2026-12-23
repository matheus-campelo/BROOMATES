# Paleta toy da arena — sistema `arena_*` (Nota 10, Onda 2)

Coesão com o mago/vassoura (Stylized Toy PBR fosco, ART_DIRECTION §2:
família **Supermercado Pós-Apoc** + acentos Ilha-Base/Arcano).
Tudo procedural em shader ou cor sólida: **zero textura, zero geometria
nova, zero draw call novo** — identidade sem sair do greybox M0.
Regras: `roughness` 0,78–0,92, `metallic` 0, sem outline preto.
Nota de cor: `shader_parameter` de cor **não** passa pela conversão
sRGB→linear do `StandardMaterial3D`; os valores gravados nos
`arena_*.tres` de shader já estão em **linear** (paleta sRGB da tabela
elevada a 2,2) — sem isso tudo lava para pastel sob AgX + sol quente.

## Cores travadas (sRGB aprox.)

| Cor | Valor | Uso |
| --- | --- | --- |
| Menta retrô | `(0.36, 0.62, 0.52)` | gôndolas, azulejo de parede |
| Menta profundo | `(0.18, 0.42, 0.37)` | arremates, nervuras, rodapé |
| Azulejo frio | `(0.54, 0.64, 0.60)` / `(0.44, 0.56, 0.54)` | xadrez do chão (2 m) |
| Creme quente | `(0.93, 0.86, 0.72)` | parede alta, rótulos, faixa do arco |
| Vermelho promocional desbotado | `(0.76, 0.30, 0.24)` | faixa promo, arco de caixa, fronteira do voo |
| Amarelo mercadinho | `(0.94, 0.71, 0.16)` | régua de preço, guias de corredor, etiqueta |
| Papelão / madeira mel | `(0.72, 0.50, 0.29)` / `(0.62, 0.44, 0.26)` | caixas de estoque, paletes |
| Terracota | `(0.74, 0.40, 0.24)` | caixa pesada |
| Teal do pad / âmbar | `(0.10, 0.42, 0.46)` / `(0.96, 0.62, 0.16)` | decolagem/pouso |
| Coral perigo / índigo | `(0.86, 0.33, 0.22)` / `(0.23, 0.25, 0.42)` | borda do abismo / interior arcano |

Sólidos reutilizáveis: `arena_mint.tres`, `arena_mint_deep.tres`,
`arena_cream.tres`, `arena_promo_red.tres`, `arena_market_yellow.tres`,
`arena_indigo.tres`, `arena_terracotta.tres`, `arena_pad_teal.tres`,
`arena_pad_amber.tres`, `arena_pit_indigo.tres`.

## Leitura de zonas (chão, `arena_floor.gdshader`)

O chão é o mapa: xadrez de azulejo de 2 m com rejunte (escala/distância
legíveis a pé e em voo) + lavagem de cor por zona + linhas de fronteira.

| Zona | Onde | Leitura |
| --- | --- | --- |
| **Cais / decolagem** | sul, `z > 10` | lavagem quente creme-mel, linha teal em `z=10`, pad teal/âmbar |
| **Mercado** | centro, `-5 < z < 10` | azulejo frio neutro, guias amarelas tracejadas de corredor em `x=±3,2` rumo ao arco |
| **Voo / slalom** | norte, `z < -5` | lavagem fria azulada, linha vermelha promocional em `z=-5` |
| **Estoque** | oeste, `x < -9` | lavagem terracota, fronteira amarela tracejada em `x=-9` |
| **Abismo / perigo** | sudeste | lavagem coral, borda zebrada coral/creme, interior índigo |

## Identidade dos obstáculos (sem geometria nova)

- **Caixas** (`arena_crate.gdshader`): papelão com moldura, fita em cruz,
  faixa impressa e etiqueta de preço amarela. Variantes: papelão
  (estoque), terracota com faixa índigo (pesada), amarela (leve),
  madeira mel (paletes/degraus do mirante).
- **Bombonas** (`arena_barrel.gdshader`): menta com nervuras, rótulo
  creme com faixa promocional, ferrugem leve no pé.
- **Pilares de slalom** (`arena_gondola_pillar.tres`): ponta de gôndola
  em oferta — furos de encaixe, prateleiras com régua de preço amarela,
  topo vermelho promocional.
- **Prateleira baixa / plataforma** (`arena_gondola_shelf.tres`): gôndola
  menta; **rampa** (`arena_conveyor.tres`): esteira de caixa teal com
  taliscas e trilhos amarelos.
- **Portão** (`arena_promo_gate.tres`): arco de caixa vermelho
  promocional com faixa creme e filete amarelo.
- **Bola** (`arena_promo_ball.tres`): bola promocional amarela com faixa
  vermelha e selo.
- **Muros** (`arena_wall.tres`): parede de mercadinho — azulejo menta,
  creme, faixa promocional, arremate menta escuro, sujeira leve no pé.

Fora do escopo desta frente (não tocado): spawn, placas, anéis (lógica,
posição e material), HUD.
