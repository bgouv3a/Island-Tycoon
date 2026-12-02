# Gameplay 2.0 — Island Rebuild (fonte única de números desta reformulação)

Promessa: **"Comece com uma ilha abandonada e transforme-a em um paraíso tropical."**
Loop: coletar → reconstruir → produzir → melhorar → expandir → personalizar. A recompensa principal
é a transformação visual da ilha. Tudo provisório e ajustável em `Config/Economy` e `Config/Gameplay`.

## Mundo (Fase A)
- Grade: 4 × 2 ilhas, **espaçamento 320** (antes 160). Ilha inicial: gramado raio ~46, praia até ~56
  (≈ 112 studs). Extensão máxima reservada por ilha: x ±125 (E1 leste, E2 oeste futuras), z −125…+70
  (E3 fundo futura, píer à frente). Gaps ≥ 70 studs entre ilhas para os barcos.
- Zonas (relativas ao centro, frente = +Z): centro = praça e construções; bordas = coleta;
  frente = píer/comércio; laterais = expansões; fundo = relevo e especiais futuros.
- Chegada: (0, 4, 34), olhando para o centro.
- Pontos de construção (IDs persistidos; só as posições mudam):

  | Ponto | Posição | Estágio |
  |---|---|---|
  | B1 | (0, −6) — lote da primeira cabana | 1 |
  | B2 | (−20, 6) | 2 |
  | B3 | (20, 6) | 2 |
  | B4 | (−20, −20) | 2 |
  | B5 | (20, −20) | 2 |
  | B6 | (−34, −6) | 3 |
  | B7 | (34, −6) | 3 |
  | B8 | (0, −30) | 3 |
  | X1–X3 | Enseada Leste (E1) | 3 (com a expansão) |

  Distância mínima entre pontos ≥ 16 (máquinas ~10 studs + corredor).
- Coleta na ilha inicial: **3 palmeiras** nas bordas. Pedra só na Enseada Leste (3 rochas) — a pedra
  aparece junto com a primeira expansão. A Enseada também tem 2 palmeiras.
- Píer à frente (início z ≈ 48). Mercado improvisado ao lado do píer (−12, 44).
- Expansão E1 (Enseada Leste): gramado raio 24 centrado em (88, −4), faixa de areia desde x 54.
  Pontos X1 (80, −16), X2 (96, −16), X3 (88, 10). Placa de compra em (52, −14).
- Regiões compartilhadas reposicionadas para a nova grade: Ilha comercial (480, 0, 560),
  Ilha selvagem (480, 0, −270).

## Reconstruções (projetos únicos, persistidos em `Projects`)
| Projeto | Estágio | Custo | Efeito visual |
|---|---|---|---|
| `pier` — Reconstruir o píer | 1 | 5 madeira | píer quebrado → píer novo; mercado improvisado aparece (venda) |
| `trail` — Abrir caminhos | 2 | 10 madeira + 10 moedas | trilhas de pedra ligando chegada, praça e lotes |
| `garden` — Jardim da praça | 2 | 15 moedas | flores e arbustos na praça |
| `market` — Mercado do porto | 3 | 40 moedas + 20 madeira | mercado desenvolvido + pedidos comerciais |
Um único prompt "Reconstruir" por projeto, visível só quando o estágio permite.

## Estágios
| Estágio | Nome | Como chega | Libera | Recompensa |
|---|---|---|---|---|
| 1 | Ilha abandonada | início | coleta, píer, cabana (B1) | — |
| 2 | Acampamento | píer reconstruído + 1 Cabana | Serraria, Cerca, caminhos, jardim, B2–B5, expansão E1 | 15 moedas |
| 3 | Vila tropical | Enseada Leste + 1 Serraria | pedra, Pedreira, Carpintaria, B6–B8 e X1–X3, mercado do porto/pedidos, barco, regiões | 25 moedas |
| 4 | Ilha desenvolvida | planejado ("em breve") | — | — |
| 5 | Paraíso tropical | planejado | — | — |
O avanço é automático (servidor), com comemoração. Perfis antigos avançam em silêncio, sem recompensa.

## Economia inicial (pontos de partida)
- Palmeira: 2 madeira, 6 s. Venda: madeira 1 moeda, pedra 3, tábua 5.
- Cabana 8 madeira (est. 1). Serraria 15 madeira (est. 2). Cerca 2 madeira (est. 2).
- Expansão E1: **40 moedas + 20 madeira** (sem pedra).
- Pedreira e Carpintaria como antes (est. 3). Barco: est. 3, preço como antes.
- Limites por estágio (1..5): Cabana 1,2,3,4,5 · Serraria 0,1,2,2,3 · Cerca 0,2,4,6,8 ·
  Pedreira 0,0,1,2,2 · Carpintaria 0,0,1,2,2.
- Pedidos: só com o mercado do porto (est. 3). Bônus de pedidos +25% a partir do est. 4 (planejado).

## Objetivos (curtos, recompensas pequenas)
1 Colete 4 madeira · 2 Reconstrua o píer · 3 Venda madeira (ganhe 5 moedas) · 4 Construa a cabana ·
5 Construa a Serraria · 6 Recolha a Serraria · 7 Expanda para a Enseada Leste · 8 Colete 4 pedra ·
9 Abra os caminhos · 10 Construa a Pedreira · 11 Construa a Carpintaria · 12 Produza 5 tábuas ·
13 Reconstrua o mercado do porto · 14 Construa seu barco. Depois: "Em breve: Ilha desenvolvida".

## Visitas
Lista de jogadores no servidor; "Visitar" leva à chegada da ilha escolhida; "Voltar para casa".
Servidor valida destino (jogador presente, com ilha) e intervalo de 3 s. Visitantes não veem prompts de
ilhas alheias e o servidor já recusa coleta/construção/produção fora da própria ilha.

## Migração (schema 8)
`Projects = {}`. Perfis que já construíram algo recebem `pier`; perfis com Enseada ou estágio antigo 2
recebem também `trail`, `garden` e `market` (já tinham tudo isso). Estágio antigo 2 → 3. Objetivo
volta a 0 e é recalculado em silêncio (sem recompensas). Nada é removido.
