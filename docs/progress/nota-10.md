## Critérios nota-10 por ponto

Régua da Operação Nota 10 registrada para não depender de memória de auditoria. "10/10" aqui é limiar verificável, não elogio: cada ponto só fecha com a evidência da coluna 3 registrada no PR/gate correspondente.

| Ponto | 10/10 significa | Evidência exigida |
| --- | --- | --- |
| Divertido em 60s sem tutorial | Dupla nova entende e ri sem explicação longa | Gate M0 nos limiares acima (≤60s, 1ª risada ≤3 min) |
| Juice | Tombo, pouso, turbo, transcrição e quebra têm feedback visual+sonoro legível em clipe mudo | M2.7c/d + M2.8 no ar antes do gate de diversão; clipe de 15–30s revisado no PR do M4.6 |
| Leitura visual | Silhuetas e ameaças reconhecíveis a 25 m; 3 moods da `ART_DIRECTION.md` distinguíveis em screenshot | Teste de silhueta preta (M4.3) + 3 screenshots Golden Corner (M2.7e) aprovados |
| Controles somem | Nenhum input vaza entre estados; divisão por assento aprendida em 1 sessão | Tabela de estados `CONTRACTS.md` §2.3 com teste por transição; gate M1 sem relato de "conjurei sentado" |
| Performance/orçamentos | Orçamentos de `CONTRACTS.md` §10–§11 medidos, não presumidos, já no M1 (4 magos + vassoura em rede) | Relatório de frame/CPU no gate M1 e no M4.8; p95 ≤16,6 ms 1080p preset médio |
| Arquitetura sem reescrita | Rede/VoIP/Steam validados em spike antes de conteúdo depender deles | Spike M1.0 registrado em `DEPENDENCIES.md`; M2 não começa com decisão de transporte/VoIP aberta |
| Arte coesa | Assets de IA de sessões diferentes conferem contra palette atlas + Golden Corner a cada lote, não só no M4.6 | Checklist visual no PR de cada lote de arte (M4.1–M4.5) |
| Escopo termina | Todo sistema do GDD tem item dono (mapa abaixo); item = 1 PR; lista de corte conhecida | Mapa GDD→item sem linha "sem dono"; itens grandes fatiados antes de implementar |
| Zero dívida bloqueante | Main = verdade: merges feitos, LFS no remoto, docs sem contradição conhecida | Receita `CONTRACTS.md` §13 cumprida; grep de contradições (Discord/M4/estimativas) limpo nos docs operacionais |

