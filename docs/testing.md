# GM WAF Testing & Verification Guide / 测试验证手册

> Back to [README (English)](../README.md) · [README (简体中文)](../README_ZH.md) · [Docs Index](./README.md)  
> Run all probes strictly against your own local test site (`http://127.0.0.1`).

---

## Step 1 — Bridge Health, Audit Chain & Benign Baseline / 桥接、审计链与正常放行

```bash
# 1. Check Nginx Lua module, conflict scan, and bridge status
gmwaf waf-nginx-status

# 2. Verify tamper-evident HMAC-SHA256 audit chain
gmwaf waf-audit-verify

# 3. Verify normal traffic returns HTTP 200
curl -s -o /dev/null -w "Normal GET -> HTTP %{http_code}\n" \
  -H "Host: demo.gmwaf.test" \
  "http://127.0.0.1/api/products?page=1&sort=price"
```

---

## Step 2 — Sample Interception Smoke Script (1 Benign + 10 Attack Categories) / 10 类攻击样本一键验证

Expected: benign control returns **`200`**; all 10 attack probes return **`403`** (default block code).

```bash
#!/usr/bin/env bash
set -euo pipefail

TARGET="${TARGET:-http://127.0.0.1}"
HOST="${HOST:-demo.gmwaf.test}"

check() {
  local name="$1" expected="$2"; shift 2
  local code
  code="$(curl -s -o /dev/null -w "%{http_code}" -H "Host: ${HOST}" "$@")"
  if [ "$code" = "$expected" ]; then
    printf "  [PASS] %-28s expected=%s got=%s\n" "$name" "$expected" "$code"
  else
    printf "  [FAIL] %-28s expected=%s got=%s\n" "$name" "$expected" "$code"
  fi
}

echo "=== GM WAF Sample Verification (${TARGET}, Host: ${HOST}) ==="

# 0. Benign control (must ALLOW)
check "Normal API Request"          200 "${TARGET}/api/products?page=1&sort=price"

# 1. SQL Injection
check "SQLi (UNION / OR)"           403 -G --data-urlencode "id=1' UNION SELECT username,password FROM users--" "${TARGET}/api/item"

# 2. Cross-Site Scripting (XSS)
check "XSS (Script Tag)"            403 -G --data-urlencode "q=<script>alert(1)</script>" "${TARGET}/search"

# 3. Path Traversal / LFI
check "LFI (Path Traversal)"        403 --path-as-is "${TARGET}/files/../../../../etc/passwd"

# 4. OS Command Injection (RCE)
check "RCE (Shell Injection)"       403 -G --data-urlencode "host=127.0.0.1; cat /etc/passwd" "${TARGET}/api/ping"

# 5. SSRF (Cloud Metadata IMDS)
check "SSRF (AWS IMDS)"             403 -G --data-urlencode "url=http://169.254.169.254/latest/meta-data/" "${TARGET}/api/fetch"

# 6. Server-Side Template Injection (SSTI)
check "SSTI (Jinja2/Twig)"          403 -G --data-urlencode "tpl={{7*7}}{{config.items()}}" "${TARGET}/render"

# 7. XML External Entity (XXE)
check "XXE (DOCTYPE Entity)"        403 -X POST -H "Content-Type: application/xml" \
  -d '<?xml version="1.0"?><!DOCTYPE foo [<!ENTITY xxe SYSTEM "file:///etc/passwd">]><r>&xxe;</r>' \
  "${TARGET}/api/xml"

# 8. CVE-2021-44228 (Log4Shell Virtual Patch)
check "CVE-2021-44228 (Log4Shell)"  403 -H 'User-Agent: ${jndi:ldap://example.com/probe}' "${TARGET}/"

# 9. Dangerous File Upload (.php WebShell)
check "File Upload (.php)"          403 -X POST -F "file=@-;filename=shell.php" "${TARGET}/upload" <<< '<?php echo 1; ?>'

# 10. Scanner User-Agent
check "Scanner UA (sqlmap)"         403 -A "sqlmap/1.8" "${TARGET}/"
```

---

## Step 3 — Built-in Dry-Run & Attack Log Replay / 内置模拟自检与重放

```bash
# Dry-run built-in probes (SQLi, XSS, LFI, RCE, Log4Shell) without touching upstreams
gmwaf waf-simulate-attack --json '{"host":"demo.gmwaf.test"}'

# List latest intercepted attack logs
gmwaf waf-attack-log-list --json '{"page":1,"page_size":10}'
```

---

## Step 4 — CC Rate Limiting & 5-Second JS Challenge / CC 限流与 5 秒盾验证

```bash
for i in $(seq 1 40); do
  curl -s -o /dev/null -w "%{http_code} " -H "Host: demo.gmwaf.test" "http://127.0.0.1/api/health"
done; echo
```

---

## Step 5 — Binary Integrity & BlazeHTTP Full Benchmark / 二进制校验与全样本复现

```bash
# 1. Verify installed gmwaf binary version & SHA-256
gmwaf version
sha256sum "$(command -v gmwaf)"

# 2. Reproduce the 33,877-sample chaitin/blazehttp v0.3.0 benchmark
#    (Automatically backs up and restores your live WAF policy on exit)
TARGET=http://127.0.0.1 HOST_HEADER=demo.gmwaf.test bash benchmarks/run_blazehttp.sh
```
