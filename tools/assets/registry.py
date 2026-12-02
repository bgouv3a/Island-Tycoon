"""Registro de assets enviados ao Roblox (assets/asset_registry.json).

Uso (na raiz do projeto):
  python tools/assets/registry.py status            # lista o que precisa ser enviado
  python tools/assets/registry.py record NOME ID    # registra um envio aprovado (assetId)

Por que hash de conteúdo: o exportador FBX do Blender grava data/hora e identificadores
internos aleatórios, então o mesmo modelo gera bytes diferentes a cada exportação. O hash de
conteúdo (contentHash) vem do manifesto — peças, papéis de cor, hex, triângulos por peça e
dimensões — e só muda quando o modelo muda. Um asset é enviado de novo apenas quando o
contentHash difere do uploadedContentHash. O sha256 do arquivo fica só para rastreio.
Entradas com "skip" ou marcadas como "adiado" no manifesto nunca são enviadas.
"""

import datetime
import hashlib
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
REGISTRY = ROOT / "assets/asset_registry.json"
MANIFESTS = [ROOT / "assets/exports/natureza_manifesto.json", ROOT / "assets/exports/arte2_manifesto.json"]


def content_hash(entry: dict) -> str:
    parts = sorted(
        (p["object"], p.get("group"), p.get("colorRole"), p.get("hex"), p.get("triangles")) for p in entry["parts"]
    )
    size = {k: round(float(v), 2) for k, v in sorted(entry.get("sizeStuds", {}).items())}
    canonical = json.dumps({"parts": parts, "size": size, "triangles": entry.get("triangles")}, sort_keys=True)
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()


def load():
    registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
    manifests = {}
    for path in MANIFESTS:
        if path.exists():
            for name, entry in json.loads(path.read_text(encoding="utf-8"))["assets"].items():
                manifests[name] = entry
    return registry, manifests


def refresh(registry, manifests):
    for name, entry in manifests.items():
        rec = registry["assets"].setdefault(name, {})
        fbx = ROOT / entry["fbx"]
        rec["file"] = entry["fbx"]
        rec["sha256"] = hashlib.sha256(fbx.read_bytes()).hexdigest() if fbx.exists() else None
        rec["contentHash"] = content_hash(entry)
        if entry.get("adiado"):
            rec["skip"] = "adiado no manifesto"


def pending(registry):
    out = []
    for name, rec in sorted(registry["assets"].items()):
        if rec.get("skip"):
            continue
        if not rec.get("assetId") or rec.get("uploadedContentHash") != rec.get("contentHash"):
            out.append(name)
    return out


def save(registry):
    REGISTRY.write_text(json.dumps(registry, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def main():
    registry, manifests = load()
    refresh(registry, manifests)
    command = sys.argv[1] if len(sys.argv) > 1 else "status"
    if command == "record":
        name, asset_id = sys.argv[2], sys.argv[3]
        rec = registry["assets"][name]
        rec["revision"] = rec.get("revision", 0) + 1 if rec.get("assetId") == asset_id else 1
        rec.update(
            {
                "assetId": asset_id,
                "uploadedContentHash": rec["contentHash"],
                "uploadedSha256": rec["sha256"],
                "moderation": "Approved",
                "uploadedAt": datetime.date.today().isoformat(),
            }
        )
    save(registry)
    todo = pending(registry)
    print(f"{len(todo)} pendente(s): {', '.join(todo) if todo else '-'}")


if __name__ == "__main__":
    main()
