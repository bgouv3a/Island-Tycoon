# Pipeline 3D — Island Rebuild

Como modelar, exportar e importar props 3D. Ferramentas instaladas em 2026-11-28 com autorização do dono (ver `skills-e-ferramentas.md`). Estado: pipeline testado com a palmeira de teste. Importação no Studio **não feita**.

## Ferramentas instaladas

| Ferramenta | Versão | Licença | Origem |
|---|---|---|---|
| Blender | 5.3.0 | GPL | winget `BlenderFoundation.Blender` (download.blender.org) |
| uv / uvx | 0.13.10 | MIT / Apache-2.0 | winget `astral-sh.uv` |
| MCP for Blender | 2.3.4 | MIT | PyPI `mcp-for-blender` (repositório `ahujasid/blender-mcp`) |

- Add-on: `%APPDATA%\Blender Foundation\Blender\5.3\scripts\addons\blender_mcp.py`, habilitado nas preferências do Blender.
- Servidor MCP: `.mcp.json` na raiz (`uvx mcp-for-blender==2.3.4`).

## Privacidade e custos
- `DISABLE_TELEMETRY=true` no servidor MCP (`.mcp.json`). Consentimento de telemetria do add-on desligado.
- Integrações Poly Haven, Sketchfab, Hyper3D e Hunyuan desligadas (`tools/blender/mcp_headless.py`).
- Nenhum serviço pago.

## Limitação da máquina
- A placa Intel HD (driver de 2011–2012) não suporta a interface do Blender 5.x (sem OpenGL 4.3 e Vulkan). Ver P-025.
- Por isso, o host headless `tools/blender/mcp_headless.py` roda o Blender em segundo plano e faz o papel da interface, em `127.0.0.1:9876`.
- RAM de 7,7 GB: **nunca Blender e Roblox Studio abertos ao mesmo tempo**.

## Como iniciar
1. Host headless (PowerShell, na raiz do projeto):
   ```
   Start-Process "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" -ArgumentList "--background","--python","tools\blender\mcp_headless.py"
   ```
   Encerrar ao final: `Get-Process blender | Stop-Process`.
2. Ferramentas `blender` do MCP: aparecem em **nova** sessão do Claude Code, depois de aprovar o servidor do `.mcp.json`.
3. Alternativa sem MCP: `python -I tools/blender/mcp_client.py info` (cena), `exec <arquivo.py>` (roda script) ou `raw '<json>'`.

## Fluxo
1. Referência em `assets/references/`.
2. Script bpy reprodutível em `assets/source/*.py`.
3. Arquivo `.blend` em `assets/source/`.
4. Export FBX e glb em `assets/exports/`.
5. Render de avaliação (Cycles CPU, 1024×1024) em `assets/references/`.
6. Revisão visual pelo dono.
7. Importação no Studio.

## Convenções
- 1 unidade Blender = 1 stud. Base em Z = 0. Escala e rotação aplicadas antes do export.
- Até ~1.500 triângulos por prop.
- 1 material por cor da `Palette`, com o hex no nome (ex.: `Trunk_A87648`). Sem textura.
- Folhas finas: duplicar as faces com normais invertidas (vértices separados), para não sumirem pelo backface culling.
- Export FBX: `use_selection=True`, `axis_forward="-Z"`, `axis_up="Y"`, `apply_scale_options="FBX_SCALE_NONE"`, `bake_space_transform=True`.
- Export glTF: `export_format="GLB"`, `use_selection=True`, `export_yup=True`.
- Cena vazia: `bpy.ops.wm.read_homefile(use_empty=True)`. `read_factory_settings` é recusado pelo add-on.
- Um script grande por chamada (timeout do cliente: 300 s). Preferir `bmesh` e `bpy.data` (sem interface, sem contexto de tela).

## Importação no Studio (futura, não feita)
- Importador 3D do Studio (Avatar/Arquivo > Importar 3D) com FBX ou glb.
- Escala: o FBX sai com escala 0,01 e rotação 90° em X pela unidade cm. Ajustar no importador ou no export, e conferir o tamanho em studs.
- Cor: os valores estão em linear e podem aparecer mais escuros. Se acontecer, gravar o sRGB cru no material do FBX.
- Definir `CollisionFidelity` (Box ou Hull para decoração) e `RenderFidelity`.
- O asset vira um `MeshId`. O Rojo não sincroniza `.fbx`: referenciar o `MeshId` no código (pasta prevista `src/shared/Art/Models`) ou em `.rbxm`.
- Upload por Open Cloud exige chave de API: nunca no repositório.

## Modelo de teste: palmeira_teste
- 1.100 triângulos: tronco 584, folhas 436, cocos 80. 6 materiais.
- 13,4 × 12,2 × 16,0 studs.
- Arquivos: `assets/source/palmeira_teste.py` e `.blend`; `assets/exports/palmeira_teste.fbx` e `.glb`; `assets/references/palmeira_teste_render.png`.
- Avaliação do Opus pelo render: silhueta reconhecível; copa rala; uma folha central vertical destoa (a corrigir).
- **Não aprovado pelo dono.**

## Referências
- `.claude/skills/roblox-modeling/references/blender-mcp.md`: protocolo e armadilhas do add-on.
- `problemas-e-aprendizados.md`: P-025.

## Verificação dos instaladores (winget, 2026-11-28)
- Blender 5.3.0 MSI — SHA-256 `3ff4ec8a488be1148aa2bdb2cb229be21b8050e75931da617934cac254dd726c` (verificado pelo winget).
- uv 0.13.10 ZIP — SHA-256 `297b3881fe1adfb922becc2c1613202abb41dc83ea5ff43d472aa087ca1f8683` (verificado pelo winget).
- mcp-for-blender 2.3.4 — versão fixada no `.mcp.json` (`mcp-for-blender==2.3.4`); código do pacote revisado antes da execução.
