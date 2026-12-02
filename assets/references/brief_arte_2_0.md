# Evolução Artística 2.0 — briefing

Direção (complementa a skill `island-art-direction`): **vila tropical artesanal**. Madeira clara e
escura com amarrações de corda, telhados de palha ou telha terracota com beiral generoso, pedra
arredondada nas bases, toques de turquesa e creme. Formas levemente tortas e assimétricas (nada
de caixa perfeita). Cada edifício tem uma silhueta própria legível a 60 studs. Detalhe vem da
forma (beirais, pilares, vigas aparentes), não de peças miúdas.

Papéis de cor:
- Residencial: creme + terracota + flores.
- Comercial: turquesa/creme listrado + dourado.
- Produtivo: madeira + laranja industrial + metal escuro; pátio de terra batida.

## Lote A — construções e máquinas (substituem os modelos por código, com reserva)
| Asset | Função no jogo | Contrato obrigatório (nomes de peça) |
|---|---|---|
| cabana | residencial (B*) | `Base` (chão), uma cor por peça |
| serraria_n1..n5 ou serraria + `Tier2_*`..`Tier5_*` | produtiva, 5 níveis | `Base`, `Output` (caixote de saída, frente-direita), animadas: `Blade` (gira no X local), `Wheel`, `Log`; peças de nível `TierN_*` |
| pedreira (+ `Tier2_*`..`Tier4_*`) | produtiva, 4 níveis | `Base`, `Output`; animadas: `Drill` (sobe/desce), `Pulley` (gira) |
| carpintaria (+ `Tier2_*`, `Tier3_*`) | produtiva, 3 níveis | `Base`, `Input` (funil, frente-esquerda, ≥4 studs do Output), `Output`; animada: `Saw` |
| mercado | barraca do píer | `Counter` (balcão, recebe o prompt) |
| armazem, farol, loja, capitania | Ilha comercial | sem contrato (decoração), `Base` |
| pier_modulo | píer (módulo repetível ~4×6) | `Base` |
| placa_expansao | placa de compra | `Board` |

Regras: frente = -Z, pivô no chão (base), 1 unidade = 1 stud, uma peça por cor (`Parte_Papel`),
animadas e de nível como peças separadas. Footprint das máquinas ≤ 9×8 studs; altura até ~10.
Orçamento: máquinas ≤ 4.000 triângulos no nível máximo; prédios comerciais ≤ 3.000; cabana ≤ 2.000.

## Lote B — decorações reutilizáveis (≤ 300 triângulos cada)
barril, caixote, caixote_aberto (com frutas), lanterna_poste, lanterna_mesa, rolo_corda,
banco, placa_madeira, ferramentas (machado e pá apoiados), pilha_tabuas, saco, rede_pesca.

## Entrega para aprovação
Uma imagem de apresentação única com os dois lotes (máquinas mostrando nível 1 e nível máximo
lado a lado), mesma luz da biblioteca de natureza.
