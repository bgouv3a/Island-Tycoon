"""Gera os módulos de dados dos assets 3D a partir dos manifestos e do registro.

Uso (na raiz do projeto):  python tools/assets/gen_nature_luau.py

Gera:
- src/shared/Art/NatureAssets.luau   (assets/exports/natureza_manifesto.json)
- src/shared/Art/BuildingAssets.luau (assets/exports/arte2_manifesto.json)
Assets sem assetId no registro, marcados com "skip" ou "adiado" ficam de fora (o jogo usa o modelo
antigo gerado por código como reserva).
"""

import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
REGISTRY = ROOT / "assets/asset_registry.json"
TARGETS = [
    (ROOT / "assets/exports/natureza_manifesto.json", ROOT / "src/shared/Art/NatureAssets.luau", "Biblioteca de natureza"),
    (
        ROOT / "assets/exports/arte2_manifesto.json",
        ROOT / "src/shared/Art/BuildingAssets.luau",
        "Biblioteca de construções, máquinas e objetos (Arte 2.0)",
    ),
]

HEADER = """--!strict
--[[
\t{title} (modelos feitos no Blender e enviados ao Roblox por Open Cloud).
\tARQUIVO GERADO por tools/assets/gen_nature_luau.py — não edite à mão.

\tCada asset: AssetId (modelo no Roblox), Height (altura em studs), Parts (nome da peça →
\tcor hex e grupo), Base (grupos que ficam sempre) e Top (grupos que somem na recuperação
\tdos nós de coleta). Peças do importador chegam cinza: a cor vem daqui.
\tMáquinas: Functional lista as peças com papel no jogo (Base, Output, Input, Blade...) e
\tTiers dá o nível mínimo de cada peça de evolução (atributo MinLevel).
]]

export type Part = {{ Color: string, Group: string }}
export type Asset = {{
\tAssetId: number,
\tHeight: number,
\tParts: {{ [string]: Part }},
\tBase: {{ string }}?,
\tTop: {{ string }}?,
\tFunctional: {{ string }}?,
\tTiers: {{ [string]: number }}?,
}}

local Assets: {{ [string]: Asset }} = {{
"""


def luau_string(value: str) -> str:
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def generate(manifest_path: pathlib.Path, output: pathlib.Path, title: str, registry: dict) -> None:
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))["assets"]
    lines = [HEADER.format(title=title).rstrip("\n")]
    for name in sorted(manifest):
        entry = registry.get(name, {})
        data = manifest[name]
        if not entry.get("assetId") or entry.get("skip") or data.get("adiado"):
            continue
        lines.append(f"\t{name} = {{")
        lines.append(f"\t\tAssetId = {int(entry['assetId'])},")
        lines.append(f"\t\tHeight = {data['sizeStuds']['y_altura']},")
        lines.append("\t\tParts = {")
        for part in data["parts"]:
            color = luau_string(part["hex"].lstrip("#"))
            lines.append(f"\t\t\t{part['object']} = {{ Color = {color}, Group = {luau_string(part['group'])} }},")
        lines.append("\t\t},")
        for key, field in (("baseGroups", "Base"), ("topGroups", "Top")):
            groups = data.get(key)
            if groups:
                lines.append(f"\t\t{field} = {{ " + ", ".join(luau_string(g) for g in groups) + " },")
        functional = data.get("functional")
        if functional:
            lines.append("\t\tFunctional = { " + ", ".join(luau_string(f) for f in sorted(functional)) + " },")
        tiers = data.get("tiers")
        if tiers:
            lines.append("\t\tTiers = {")
            for level, parts in sorted(tiers.items(), key=lambda kv: int(kv[0])):
                for part in parts:
                    lines.append(f"\t\t\t{part} = {int(level)},")
            lines.append("\t\t},")
        lines.append("\t},")
    lines += ["}", "", "return Assets", ""]
    output.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    print(f"gerado {output.relative_to(ROOT)}")


def main() -> None:
    registry = json.loads(REGISTRY.read_text(encoding="utf-8"))["assets"]
    for manifest_path, output, title in TARGETS:
        generate(manifest_path, output, title, registry)


main()
