"""Cliente minimo do add-on Blender MCP (host headless em 127.0.0.1:9876).

Uso:
    python -I tools/blender/mcp_client.py info
    python -I tools/blender/mcp_client.py exec caminho/script.py   # roda o arquivo via execute_code
    python -I tools/blender/mcp_client.py raw '{"type":"get_scene_info","params":{}}'

Protocolo: uma conexao TCP, envia um JSON {"type", "params"}, le bytes ate formar um JSON completo.
"""

import json
import socket
import sys

HOST = "127.0.0.1"
PORT = 9876


def send(command: dict, timeout: float = 300.0) -> dict:
    with socket.create_connection((HOST, PORT), timeout=timeout) as sock:
        sock.settimeout(timeout)
        sock.sendall(json.dumps(command).encode("utf-8"))
        buffer = b""
        while True:
            chunk = sock.recv(65536)
            if not chunk:
                raise ConnectionError("conexao fechada antes do JSON completo")
            buffer += chunk
            try:
                return json.loads(buffer.decode("utf-8"))
            except ValueError:
                continue  # ainda incompleto


def main(argv: list) -> int:
    if len(argv) < 2:
        print(__doc__)
        return 1
    mode = argv[1]
    if mode == "info":
        command = {"type": "get_scene_info", "params": {}}
    elif mode == "exec" and len(argv) >= 3:
        with open(argv[2], "r", encoding="utf-8") as handle:
            command = {"type": "execute_code", "params": {"code": handle.read()}}
    elif mode == "raw" and len(argv) >= 3:
        command = json.loads(argv[2])
    else:
        print(__doc__)
        return 1
    reply = send(command)
    print(json.dumps(reply, indent=2, ensure_ascii=False))
    return 0 if reply.get("status") != "error" else 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
