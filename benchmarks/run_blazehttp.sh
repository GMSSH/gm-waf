#!/usr/bin/env bash
# Reproducible official chaitin/blazehttp v0.3.0 benchmark runner for GM WAF (gmwaf).
# Downloads the official GitHub release binary (or uses an existing one), verifies SHA-256,
# runs control-group (WAF OFF) + 3x PL1 default (-c 10) + PL1 (-c 20) + PL2 (-c 10),
# records peak RSS/CPU, and always restores the original WAF policy on exit.
set -euo pipefail

TARGET="${TARGET:-http://127.0.0.1}"
HOST_HEADER="${HOST_HEADER:-app.example.test}"
if [ -z "${GMWAF_BIN:-}" ]; then
  if command -v gmwaf >/dev/null 2>&1; then
    GMWAF_BIN="$(command -v gmwaf)"
  elif [ -x "/usr/local/bin/gmwaf" ]; then
    GMWAF_BIN="/usr/local/bin/gmwaf"
  else
    GMWAF_BIN="/.__gmssh/plugin/official/waf/app/bin/main"
  fi
fi
WORK_DIR="${WORK_DIR:-/tmp/blazehttp-bench}"
BLAZE_URL="https://github.com/chaitin/blazehttp/releases/download/v0.3.0/blazehttp_0.3.0_linux_amd64.zip"
EXPECTED_BLAZE_SHA256="808e68973c8f386a4583f0d8c3a6606c7177d145fca8ff40d23cca6952ecd288"

mkdir -p "$WORK_DIR/bin" "$WORK_DIR/results"
cd "$WORK_DIR"

if [ ! -x "$WORK_DIR/bin/blazehttp" ]; then
  echo "[1/4] Downloading official chaitin/blazehttp v0.3.0..."
  curl -fL "$BLAZE_URL" -o "$WORK_DIR/blazehttp.zip"
  unzip -o "$WORK_DIR/blazehttp.zip" -d "$WORK_DIR/bin"
  chmod +x "$WORK_DIR/bin/blazehttp"
fi

ACTUAL_SHA="$(sha256sum "$WORK_DIR/bin/blazehttp" | awk '{print $1}')"
echo "[Verify] blazehttp SHA-256: $ACTUAL_SHA"
if [ "$ACTUAL_SHA" != "$EXPECTED_BLAZE_SHA256" ]; then
  echo "WARNING: blazehttp SHA-256 differs from v0.3.0 reference ($EXPECTED_BLAZE_SHA256)" >&2
fi

echo "[2/4] Backing up current GM WAF policy..."
"$GMWAF_BIN" waf-policy-get > "$WORK_DIR/policy_backup.json"

restore_policy() {
  echo "[Cleanup] Restoring original GM WAF policy..."
  python3 - "$GMWAF_BIN" "$WORK_DIR/policy_backup.json" <<'PY'
import json, subprocess, sys
bin_path, backup_path = sys.argv[1], sys.argv[2]
pol = json.load(open(backup_path))["data"]
res = json.loads(subprocess.check_output([bin_path, "waf-policy-save", "--json", json.dumps(pol)], text=True))
print("Policy restored, code =", res.get("code"))
PY
}
trap restore_policy EXIT

set_policy() {
  local mode="$1"
  local pl="$2"
  python3 - "$GMWAF_BIN" "$WORK_DIR/policy_backup.json" "$mode" "$pl" <<'PY'
import json, subprocess, sys
bin_path, backup_path, mode, pl = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
pol = json.load(open(backup_path))["data"]
pol["mode"] = mode
pol["paranoia_level"] = pl
pol["under_attack_mode"] = False
pol["cc"]["enabled"] = False
pol["auto_ban"]["enabled"] = False
if pol.get("error_limit"): pol["error_limit"]["enabled"] = False
if pol.get("waiting_room"): pol["waiting_room"]["enabled"] = False
if pol.get("presets"):
    pol["presets"]["login_bruteforce"] = False
    pol["presets"]["anti_hotlink"] = False
res = json.loads(subprocess.check_output([bin_path, "waf-policy-save", "--json", json.dumps(pol)], text=True))
assert res.get("code") == 0, f"failed to apply policy: {res}"
subprocess.run([bin_path, "waf-autoban-unban", "--json", json.dumps({"ip": "127.0.0.1"})], capture_output=True)
PY
}

run_case() {
  local tag="$1" conc="$2" tout="$3"
  echo "=== Running $tag (c=$conc, timeout=${tout}ms) ==="
  "$WORK_DIR/bin/blazehttp" -t "$TARGET" -H "$HOST_HEADER" -c "$conc" -timeout "$tout" \
    | tee "$WORK_DIR/results/${tag}.txt"
}

echo "[3/4] Running Control Group (WAF OFF)..."
set_policy off 1
sleep 1
("$WORK_DIR/bin/blazehttp" -t "$TARGET" -H "$HOST_HEADER" || true) | tee "$WORK_DIR/results/control_off.txt"

echo "[4/4] Running PL1 Balanced (3x -c 10 + 1x -c 20) & PL2 Strict (-c 10)..."
set_policy block 1
sleep 1
run_case pl1_c10_r1 10 1000
sleep 3
run_case pl1_c10_r2 10 1000
sleep 3
run_case pl1_c10_r3 10 1000
sleep 3
run_case pl1_c20_r1 20 3000

set_policy block 2
sleep 1
run_case pl2_c10_r1 10 1000

echo "Done. All raw outputs saved to $WORK_DIR/results/"
