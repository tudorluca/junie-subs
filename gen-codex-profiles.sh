#!/usr/bin/env bash
#
# gen-codex-profiles.sh
# Regenerate Junie custom-model profiles for every model CLIProxyAPI currently
# exposes on /v1/models. Run this AFTER `CLIProxyAPI -codex-login` and after the
# server is up, so the Codex model ids are exactly what the backend offers.
#
# Writes one ~/.junie/models/<id>.json per model (apiType OpenAICompletion) and
# prunes stale profiles that point at this proxy but list a model id it no
# longer serves. Profiles pointing elsewhere (e.g. claude-* -> the active
# meridian/dario backend on :3456) are never touched.
set -euo pipefail

CONF="${CLIPROXY_CONF:-/usr/local/etc/cliproxyapi.conf}"
BASE="${CLIPROXY_BASE:-http://127.0.0.1:8317}"
MODELS_DIR="$HOME/.junie/models"

# First client api-key from the CLIProxyAPI config.
KEY=$(python3 -c "import re;m=re.search(r'api-keys:\s*\n\s*-\s*\"([^\"]+)\"',open('$CONF').read());print(m.group(1) if m else '')")
if [ -z "$KEY" ]; then echo "No api-key found in $CONF"; exit 1; fi

mkdir -p "$MODELS_DIR"

# The heredoc feeds python its PROGRAM via stdin, so the model list must be
# fetched inside python — piping curl into the same stdin gets clobbered by
# the heredoc.
MODELS_DIR="$MODELS_DIR" BASE="$BASE" KEY="$KEY" python3 <<'PY'
import glob, json, os, sys, urllib.error, urllib.request

models_dir = os.environ["MODELS_DIR"]
base = os.environ["BASE"].rstrip("/")
key = os.environ["KEY"]

# ProxyHandler({}) ignores any http_proxy/https_proxy env vars for this
# localhost call.
opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
req = urllib.request.Request(base + "/v1/models",
                             headers={"Authorization": "Bearer " + key})
try:
    with opener.open(req, timeout=15) as r:
        models = json.load(r).get("data", [])
except urllib.error.HTTPError as e:
    sys.exit(f"HTTP {e.code} from {base}/v1/models -- api-key mismatch? Check server logs.")
except urllib.error.URLError as e:
    sys.exit(f"Cannot reach {base} -- is CLIProxyAPI running? ({e.reason})")

if not models:
    sys.exit("No models returned. Did you run `CLIProxyAPI -codex-login` and start the server?")

live = set()
for m in models:
    mid = m["id"]
    # Image-generation models are useless in Junie's picker; skipping them here
    # also lets the prune pass below remove any previously written profiles.
    if "image" in mid.lower():
        continue
    live.add(mid)
    prof = {"id": mid, "baseUrl": base + "/v1/chat/completions",
            "apiType": "OpenAICompletion", "apiKey": key}
    # If Codex reasoning models misbehave via chat/completions, switch apiType to
    # "OpenAIResponses" and baseUrl to base + "/v1/responses".
    path = os.path.join(models_dir, mid.replace("/", "_") + ".json")
    with open(path, "w") as f:
        f.write(json.dumps(prof, indent=2) + "\n")
    print("wrote ", path)

for path in glob.glob(os.path.join(models_dir, "*.json")):
    try:
        with open(path) as f:
            prof = json.load(f)
    except Exception:
        continue
    if prof.get("baseUrl", "").startswith(base + "/") and prof.get("id") not in live:
        os.remove(path)
        print("pruned", path, f"(model {prof.get('id')!r} no longer served)")
PY
echo "Done. Restart Junie (or reopen the model picker) to see the new models."
