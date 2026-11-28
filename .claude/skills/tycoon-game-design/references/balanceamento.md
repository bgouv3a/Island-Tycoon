# Balanceamento: como propor números

Texto original, baseado em `Config/Economy` e nas decisões D-034 a D-051. Nenhuma fonte externa.

## Fórmulas de partida
- Taxa de produção: `quantidade / intervalo` (nv1 Serraria: 1 / 5 s = 0,2/s).
- Tempo para pagar: `custo / taxa efetiva`. Meta de ritmo (a validar com dono): primeiro objeto em 1 a 2 min, cada marco seguinte 2 a 5 min.
- Retorno da melhoria: `(taxa_nova - taxa_antiga)` contra o custo; o tempo de retorno deve crescer com o nível (cada nível demora mais para se pagar, mas ainda compensa).
- Teto de armazenamento (capacidade) limita a ausência: ao encher, para. Capacidade menor no início incentiva voltar sem punir.
- Venda: preço por unidade; lote máximo em `Config`. Processamento: razão entrada/saída com valor de saída acima do valor de entrada.
- Pedidos: pagam ~1,4 a 1,6x a venda direta, nunca mais, para não anular a venda.

## Folha mínima (preencher antes de propor)
| Item | Custo | Taxa | Tempo p/ pagar | Libera |
|---|---|---|---|---|
Preencha para a curva inteira do estágio. Procure: degraus de tempo muito diferentes entre marcos, item que nunca compensa, item que compensa demais, recurso sem uso.

## Checklist
- [ ] Manual relevante no início; automação ultrapassa só depois.
- [ ] Cada recurso tem origem, uso e destino (vender, gastar ou processar). Recurso sem uso fica explícito (ex.: Cobre, D-051).
- [ ] Nenhum ciclo converte recurso em mais recurso sem custo externo.
- [ ] Custos e recompensas atômicos num único `Mutate`.
- [ ] Limites por ilha/estágio impedem exploração de atalhos.
- [ ] Texto ao jogador mostra custo, ganho e o que falta.
- [ ] Valores marcados "provisório" no comentário e na decisão.

## Modelo de linha para docs/decisoes.md
`| D-0xx | AAAA-MM-DD | <o que muda, com os números> (**provisório**) | Aceita (provisória) | <por que, o que medir e quando revisar> |`
Depois, `docs/CHANGELOG.md` e, se mudar o ciclo, `docs/GDD.md` e `docs/ROADMAP.md`.
