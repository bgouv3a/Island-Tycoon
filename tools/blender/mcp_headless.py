"""Host "headless" do add-on MCP for Blender (Island Tycoon).

Por que existe: a placa de vídeo desta máquina não suporta a interface do Blender 5.x
(OpenGL/Vulkan ausentes), então o add-on não consegue iniciar o servidor pela janela.
Este script roda o Blender em segundo plano, inicia o servidor do add-on em localhost:9876
e faz o papel do timer da interface: esvazia a fila de comandos no thread principal.

Uso (PowerShell):
  & "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python tools\\blender\\mcp_headless.py

Encerrar: feche o processo do Blender (Ctrl+C no terminal ou Stop-Process).
Telemetria: o servidor MCP (lado Claude) roda com DISABLE_TELEMETRY=true (.mcp.json);
o add-on só envia dados com consentimento explícito, que fica desligado.
"""

import socket
import threading
import time

import addon_utils
import bpy

PORT = 9876
TICK_SECONDS = 0.05

addon_utils.enable("blender_mcp", default_set=False, persistent=False)
import blender_mcp  # noqa: E402  (módulo do add-on, disponível após o enable)

# Integrações externas desligadas (serviços de terceiros / pagos).
scene = bpy.context.scene
for flag in ("blendermcp_use_polyhaven", "blendermcp_use_hyper3d", "blendermcp_use_sketchfab", "blendermcp_use_hunyuan3d"):
    if hasattr(scene, flag):
        setattr(scene, flag, False)

server = blender_mcp.BlenderMCPServer(host="localhost", port=PORT)
# Igual a BlenderMCPServer.start() do add-on 2.3.4, sem a recusa ao modo --background e sem
# bpy.app.timers (que não rodam sem interface): o laço abaixo esvazia a fila no thread principal.
server.running = True
server.socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
server.socket.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.socket.bind(("localhost", PORT))  # só local: nada exposto na rede
server.socket.listen(5)
server.server_thread = threading.Thread(target=server._server_loop, args=(server.socket,), daemon=True)
server.server_thread.start()
print(f"[mcp_headless] servidor do add-on em localhost:{PORT}", flush=True)

try:
    while True:
        server._drain_command_queue()
        time.sleep(TICK_SECONDS)
except KeyboardInterrupt:
    pass
finally:
    server.stop()
    print("[mcp_headless] servidor encerrado", flush=True)
