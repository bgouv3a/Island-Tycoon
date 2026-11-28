# Blender para Roblox

Adaptado de SyphoDev Roblox Skills (https://github.com/SyphoDev-yt/roblox-ai-skills), canal SyphoDev no YouTube. Números marcados "aproximado" devem ser confirmados em create.roblox.com/docs antes de depender deles.

## Preparação no Blender
- Escala: 1 unidade Blender = 1 stud na prática; defina a altura-alvo em studs (humanoide ~5) e escale ANTES de duplicar objetos. Nada na cadeia sabe o que é um stud; confira a escala no primeiro asset e anote aqui.
- Eixos: Blender é Z-up, Roblox é Y-up; o importador converte. Confira para onde a frente aponta no primeiro asset (convenção do projeto: frente = -Z).
- Origem/pivô consistente (canto inferior frontal ou base central); mova uma malha por vez.
- Aplique escala/rotação (Ctrl+A), normais para fora, remova vértices duplicados (Merge by Distance).
- Formato: FBX ou glTF/GLB. glTF importa "triangle soup" (vértices divididos por canto): solde antes de decimar ou desembrulhar UV.

## Limites
- Triângulos por MeshPart: limite de upload 20.000 (aproximado; confirmar). Orçamento real para celular: abaixo de 10.000, e para props repetidos bem menos (centenas a poucos milhares). Low-poly estilizado do projeto: props 100-1.500 tris.
- Orçamento por cena: some tris visíveis ao mesmo tempo; mantenha a ilha em centenas de milhares no máximo e prefira Parts simples (12 tris cada) quando a forma permitir.
- Texturas: SurfaceAppearance até 1024x1024; arte maior é reduzida no upload. O projeto prefere cor sólida (sem textura): use materiais por cor ou vertex color.
- Cor por código: nome do material com hex (ex.: `telhado_C85A3E`) permite ao script de Studio ler a cor pretendida.

## Colisão
`CollisionFidelity` padrão é Precise e pesa em malhas grandes. Use `Box` ou `Hull`, ou `CanCollide=false` em decoração. Defina ao inserir.

## Upload e uso
- Rápido: Importador 3D do Studio (Asset Manager > Import 3D), um asset por vez.
- Automatizado: Open Cloud Assets API com `assetType: Model` (não `Mesh`; errado aparece como erro de permissão).
- O Rojo não sincroniza .fbx/.glb: o asset vira um `MeshId` (rbxassetid) citado em código ou Config. Guarde o .blend/.fbx fonte em repositório separado ou pasta `art/` fora de `src/`.
- Cada MeshPart que entra no jogo: dono do upload, ID e licença registrados em CREDITS/docs.
- Não use assets de terceiros sem origem e licença informadas.

## Armadilhas
- Vinte instâncias de malha Precise e o jogo engasga; Box/Hull resolve.
- Mover várias malhas juntas distorce pivôs.
- Decimar 600k para 10k destrói detalhe: modele já em low-poly, é o nosso estilo.
