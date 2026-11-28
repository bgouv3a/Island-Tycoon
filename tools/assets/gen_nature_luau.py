"""Gera src/shared/Art/NatureAssets.luau a partir do manifesto e do registro de assets.

Uso (na raiz do projeto):  python tools/assets/gen_nature_luau.py

Fontes:
- assets/exports/natureza_manifesto.json: peças de cada asset, papel de cor (hex), grupos base/topo.
- assets/asset_registry.json: assetId de cada asset enviado ao Roblox (Open Cloud).
Assets sem assetId ou marcados com "skip" ficam de fora (o jogo usa o modelo antigo como reserva).
"""

import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
MANIFEST = ROOT / "assets/exports/natureza_manifesto.json"
REGISTRY = ROOT / "assets/asset_registry.json"
OUTPUT = ROOT / "src/shared/Art/NatureAssets.luau"


def luau_string(value: str) -> str:
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main() -> None:
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))["assets"]
    registry = json.loads(REGISTRY.read_text(encoding="utf-8"))["assets"]
    lines = [
        "--!strict",
        "--[[",
        "\tBiblioteca de natureza (modelos feitos no Blender e enviados ao Roblox por Open Cloud).",
        "\tARQUIVO GERADO por tools/assets/gen_nature_luau.py — não edite à mão.",
        "",
        "\tCada asset: AssetId (modelo no Roblox), Height (altura em studs), Parts (nome da peça →",
        "\tcor hex e grupo), Base (grupos que ficam sempre) e Top (grupos que somem na recuperação",
        "\tdos nós de coleta). Peças do importador chegam cinza: a cor vem daqui.",
        "]]",
        "",
        "export type Part = { Color: string, Group: string }",
        "export type Asset = {",
        "\tAssetId: number,",
        "\tHeight: number,",
        "\tParts: { [string]: Part },",
        "\tBase: { string }?,",
        "\tTop: { string }?,",
        "}",
        "",
        "local NatureAssets: { [string]: Asset } = {",
    ]
    for name in sorted(manifest):
        entry = registry.get(name, {})
        asset_id = entry.get("assetId")
        if not asset_id or entry.get("skip"):
            continue
        data = manifest[name]
        lines.append(f"\t{name} = {{")
        lines.append(f"\t\tAssetId = {int(asset_id)},")
        lines.append(f"\t\tHeight = {data['sizeStuds']['y_altura']},")
        lines.append("\t\tParts = {")
        for part in data["parts"]:
            lines.append(
                f"\t\t\t{part['object']} = {{ Color = {luau_string(part['hex'].lstrip('#'))}, Group = {luau_string(part['group'])} }},"
            )
        lines.append("\t\t},")
        for key, field in (("baseGroups", "Base"), ("topGroups", "Top")):
            groups = data.get(key)
            if groups:
                lines.append(f"\t\t{field} = {{ " + ", ".join(luau_string(g) for g in groups) + " },")
        lines.append("\t},")
    lines += ["}", "", "return NatureAssets", ""]
    OUTPUT.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    print(f"gerado {OUTPUT.relative_to(ROOT)}")


main()
