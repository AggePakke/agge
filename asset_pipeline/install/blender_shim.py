#!/opt/assetpipe/venv/bin/python
"""`blender` command-line shim around the official bpy wheel (Blender as a Python module).
Used where the Blender app download is blocked but PyPI is reachable. Supports the headless subset
agent tools use:  --version | -b/--background | --factory-startup | --disable-autoexec | <file.blend>
                  --python <script> | --python-expr <code> | --python-exit-code N | --threads N | -- <script args>
Not supported (needs the real app): GUI, -a playback, --render-anim CLI flags (do it from Python instead)."""
import sys, os, runpy, traceback

args = sys.argv[1:]
script_args = []
if "--" in args:
    i = args.index("--"); script_args = args[i + 1:]; args = args[:i]
if "--version" in args or "-v" in args:
    import bpy
    print("Blender %s (bpy module)" % bpy.app.version_string); print("\tbuild date: %s" % bpy.app.build_date.decode()); sys.exit(0)
import bpy
blend, actions, exit_code = None, [], 0
it = iter(args)
for a in it:
    if a in ("-b", "--background", "--factory-startup", "--disable-autoexec", "-noaudio", "--enable-autoexec"):
        if a == "--factory-startup":
            bpy.ops.wm.read_factory_settings(use_empty=False)
        continue
    if a in ("--python", "-P"):
        actions.append(("file", next(it)))
    elif a == "--python-expr":
        actions.append(("expr", next(it)))
    elif a == "--python-exit-code":
        exit_code = int(next(it))
    elif a in ("--threads", "-t"):
        n = int(next(it)); bpy.context.scene.render.threads_mode = "FIXED" if n else "AUTO"; bpy.context.scene.render.threads = max(n, 1)
    elif a.endswith(".blend"):
        bpy.ops.wm.open_mainfile(filepath=os.path.abspath(a))
    else:
        print("blender-shim: ignoring unsupported argument", a, file=sys.stderr)
sys.argv = ["blender"] + args + (["--"] + script_args if script_args else [])
try:
    for kind, val in actions:
        if kind == "file":
            runpy.run_path(val, run_name="__main__")
        else:
            exec(compile(val, "<python-expr>", "exec"), {"__name__": "__main__", "bpy": bpy})
except SystemExit as e:
    sys.exit(e.code)
except Exception:
    traceback.print_exc()
    sys.exit(exit_code or 1)
sys.exit(0)
