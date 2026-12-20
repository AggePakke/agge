"""Run the claude-blender-integration addon's socket bridge inside a headless bpy process.
The addon normally needs Blender's GUI timer loop; here the main thread pumps the job queue itself.
  /opt/assetpipe/venv/bin/python cbi_headless_host.py [--port 9876] [--blend scene.blend]
Then start the MCP server (claude-blender-mcp) which connects to 127.0.0.1:<port>."""
import sys, os, time, argparse
ap = argparse.ArgumentParser(); ap.add_argument("--port", type=int, default=0); ap.add_argument("--blend", default="")
ap.add_argument("--addon-dir", default="/opt/assetpipe/src/claude-blender-integration/addon")
a = ap.parse_args()
sys.path.insert(0, a.addon_dir)
import bpy
if a.blend:
    bpy.ops.wm.open_mainfile(filepath=os.path.abspath(a.blend))
from claude_blender import server as srv, protocol
port = a.port or protocol.DEFAULT_PORT
bridge = srv.BridgeServer(port=port)
bridge.start(use_timer=False)
print(f"[cbi-host] bridge listening on 127.0.0.1:{bridge.port}", flush=True)
try:
    while True:
        if not bridge.process_pending():
            time.sleep(0.01)
except KeyboardInterrupt:
    bridge.stop()
