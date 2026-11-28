# Blender via MCP nesta máquina (fluxo real, testado com a palmeira de teste)

## Regra de memória
**Blender e Roblox Studio nunca ficam abertos ao mesmo tempo** (RAM total 7,7 GB). Abra o Blender, gere/exporte, ENCERRE (`Stop-Process`), só então abra o Studio.

## Ambiente
- Blender 5.3: `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`. A GPU NÃO suporta a interface: só funciona em segundo plano (`--background`).
- Host headless do add-on MCP for Blender (v2.3.4): `tools/blender/mcp_headless.py`, escuta em 127.0.0.1:9876.
  Iniciar: `Start-Process "<blender.exe>" -ArgumentList "--background","--python","tools\blender\mcp_headless.py"` (a partir da raiz do projeto).
  Encerrar ao final: `Get-Process blender | Stop-Process`.
- Sem GPU: render em Cycles CPU (32 amostras + denoise, 1024x1024 levou menos de 1 min).

## Protocolo e cliente
TCP, um JSON `{"type": "<comando>", "params": {...}}` e uma resposta JSON `{"status": "success"|"error", "result"|"message": ...}`.
Cliente: `tools/blender/mcp_client.py` (rodar com `python -I`):
```
python -I tools/blender/mcp_client.py info                       # get_scene_info
python -I tools/blender/mcp_client.py exec assets/source/X.py    # execute_code com o conteúdo do arquivo
python -I tools/blender/mcp_client.py raw '{"type":"get_scene_info","params":{}}'
```
O texto impresso (`print`) no script volta em `result.result`: use para contagem de triângulos e dimensões.

## Limites e armadilhas do add-on
- `bpy.ops.wm.read_factory_settings` é RECUSADO (derruba o add-on e a conexão). Para cena vazia: `bpy.ops.wm.read_homefile(use_empty=True)`. O filtro barra até o nome citado em comentário.
- Sem interface: nada de operadores que dependem de viewport/contexto de tela; prefira `bmesh` e `bpy.data`.
- Um script grande por chamada (timeout do cliente 300 s); divida se o render for pesado.

## Pastas
- `assets/source/`: `.blend` e o script bpy reprodutível (`palmeira_teste.py` é o modelo de referência: materiais por cor, bmesh, export, render).
- `assets/exports/`: `.fbx` e `.glb`.
- `assets/references/`: renders de avaliação (PNG). Nada disso entra em `src/`.

## Export
- FBX: `use_selection=True`, `axis_forward="-Z"`, `axis_up="Y"`, `apply_scale_options="FBX_SCALE_NONE"`, `bake_space_transform=True`, `mesh_smooth_type="FACE"`, `add_leaf_bones=False`, `object_types={"MESH"}`.
- glTF: `export_format="GLB"`, `use_selection=True`, `export_yup=True`.
- Modele em studs (1 unidade = 1 stud), base em Z=0, aplicando transformações. Reimportando o FBX no Blender os objetos voltam com escala 0,01 e rotação 90° X (efeito da unidade cm do FBX); o tamanho mundial permanece o modelado (palmeira: 15,98).
- Cor: um material por cor de `Palette`, nome com hex (`Trunk_A87648`). Sem textura (coerente com a direção de arte). Atenção: os valores de cor do material são gravados em linear (convertidos de sRGB); no FBX isso pode aparecer mais escuro no Roblox. **Pendente de conferir no importador do Studio** (tamanho em studs e cor); se escuro, gravar o RGB sRGB cru no material do FBX.
- Folhas finas: duplicar faces com normais invertidas (vértices separados) para não sumirem pelo backface culling.

## Orçamento (palmeira de teste)
1.100 triângulos em 3 malhas (Tronco 584, Folhas 436, Cocos 80), 6 materiais. Alvo do projeto: props 100-1.500 tris.
