# Pontos de atenção em tycoons

Texto original. Cada item: risco -> como o projeto evita.

- **Inflação de moedas** (tudo fica barato): custos crescem por nível/estágio e há limites por ilha (D-034, D-042, D-044).
- **Gargalo escondido** (a cadeia trava sem o jogador entender por quê): a máquina para sem matéria-prima ou sem espaço (D-041) e o painel mostra o motivo; manter essa clareza em qualquer nova etapa.
- **Sistema redundante** (dois jeitos de fazer a mesma coisa): reutilize `Logic/Production`, `Logic/Market`, `Logic/Orders`, `Logic/Upgrade`, `Logic/Expansion`; generalize em vez de duplicar (D-041).
- **Recompensa duplicável:** conclusão e recompensa na mesma mutação (D-037, D-044); entrega de pedido com número de pedido contra repetição (D-043).
- **Progressão por espera/compulsão:** sem prazo diário, sem sorteio, sem produção offline (decisão do dono).
- **Exploração sem propósito:** regiões compartilhadas trazem algo novo (cobre, pedidos comerciais, D-050) e marcos medidos por relógio único.
- **Conteúdo sem uso** (recurso preparado): permitido só se declarado e aprovado (D-051).
- **Perfis antigos:** qualquer campo novo tem migração que não reinicia nem dá recompensa em cascata (D-036, D-045).
- **Cliente decide:** nunca. O cliente envia a intenção (vaga, ponto, quantidade); o servidor valida alcance, recursos e estado.
- **Muitos sistemas ao mesmo tempo:** introduza um elo novo por estágio e dê objetivo claro para ele.
