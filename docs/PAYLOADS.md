# GM WAF Detection Verification & Sample Matrix / 防护拦截验证样本参考

> Back to [README (English)](../README.md) · [README (简体中文)](../README_ZH.md) · [Docs Index](./README.md) · [Testing Guide](./testing.md)  
> **Scope Notice / 使用声明**：Run all verification checks strictly against your own local test server (`http://127.0.0.1`) or an authorized staging environment.

This reference lists benign baseline controls and harmless canonical WAF test patterns used to verify that GM WAF's **Nginx Lua bridge**, **OWASP CRS v4 compatible rules**, **Go semantic engine**, and **built-in virtual patches** are active after installation or policy updates.

本文档整理了用于验证 GM WAF 安装与策略生效的**正常基线样本**与**无害标准检测用例**，帮助运维人员在本地或授权测试环境中快速确认各防护分类工作正常。

---

## 1. Zero-Touch Built-in Dry-Run Self-Check / 零影响内置模拟自检（推荐）

Before sending any live HTTP traffic, run GM WAF's built-in `waf-simulate-attack` action. It evaluates canonical test cases directly inside the WAF engine without forwarding requests to your upstream application:

```bash
gmwaf waf-simulate-attack --json '{"host":"demo.gmwaf.test"}'
```

Expected output: JSON report showing each built-in probe (`sqli`, `xss`, `lfi`, `rce`, `cve`) matched with `"action": "block"`.

---

## 2. Benign Control Requests (Must Return `HTTP 200`) / 正常业务放行基线

Always verify normal traffic stays unaffected after enabling WAF:

| Case / 验证项 | Example Local Request / 本地测试请求 | Expected / 期望 |
| :--- | :--- | :---: |
| **Normal API GET** | `curl -s -o /dev/null -w "%{http_code}\n" -H "Host: demo.gmwaf.test" "http://127.0.0.1/api/products?page=1&sort=price"` | `200` |
| **Static Fast Path** | `curl -s -o /dev/null -w "%{http_code}\n" -H "Host: demo.gmwaf.test" "http://127.0.0.1/static/app.js"` | `200` |
| **WordPress `?ver=` Static Bypass** | `curl -s -o /dev/null -w "%{http_code}\n" -H "Host: wp.gmwaf.test" "http://127.0.0.1/wp-includes/js/jquery/jquery.min.js?ver=3.7.1"` | `200` |
| **Normal JSON POST** | `curl -s -o /dev/null -w "%{http_code}\n" -H "Host: demo.gmwaf.test" -H "Content-Type: application/json" -d '{"name":"alice","qty":2}' "http://127.0.0.1/api/orders"` | `200` |

---

## 3. Canonical Category Verification Matrix (Must Return `HTTP 403` in Block Mode) / 分类拦截验证矩阵

Every category below corresponds to a switchable module in **[docs/protection-matrix.md](./protection-matrix.md)** and **[docs/cve-patches.md](./cve-patches.md)**. Run the automated smoke script in **[docs/testing.md](./testing.md)** to execute these checks in one command.

| Category / 防护分类 | Verification Pattern / 标准验证特征 | Engine Layer / 命中检测层 | Default Mode / 默认动作 |
| :--- | :--- | :--- | :---: |
| `sqli` (SQL Injection) | Query string containing canonical `UNION SELECT` syntax (e.g. `?id=1' UNION SELECT 1,2--`) | OWASP CRS `942xxx` + Go Semantic | `403 Block` |
| `xss` (Cross-Site Scripting) | Query string containing `<script>` tag (e.g. `?q=<script>alert(1)</script>`) | OWASP CRS `941xxx` + Go Semantic | `403 Block` |
| `lfi` (Path Traversal) | Multi-segment `../` traversal URI (tested with `curl --path-as-is`) | OWASP CRS `930–931xxx` + Go Semantic | `403 Block` |
| `rce` (Command Injection) | Shell metacharacter chaining in query parameter (e.g. `; id`) | OWASP CRS `932xxx` + Go Semantic | `403 Block` |
| `ssrf` (Cloud IMDS / Internal URL) | URL parameter pointing to standard cloud metadata test IP (`169.254.169.254`) | Go Semantic | `403 Block` |
| `ssti` (Template Injection) | Canonical arithmetic template marker (`{{7*7}}`) in query parameter | Go Semantic | `403 Block` |
| `xxe` (XML External Entity) | XML body declaring external `<!DOCTYPE` / `<!ENTITY` reference | Go Semantic | `403 Block` |
| `file_upload` (Dangerous Suffix) | Multipart upload with executable filename extension (e.g. `filename=probe.php`) | Go Semantic | `403 Block` |
| `scanner` (Scanner User-Agent) | Known scanner UA signature (e.g. `-A "sqlmap/1.8"`) | OWASP CRS `913xxx` | `403 Block` |
| `cve` (Virtual Patches) | Harmless canary header/path matching enabled rules in [docs/cve-patches.md](./cve-patches.md) | Hot-Reload Patch Engine | `403 Block` |
| `cc` (Rate Limiting / 5s Shield) | Burst loop exceeding per-site `cc_max_requests` window (see Step 4 of [docs/testing.md](./testing.md)) | Stage 3 CC Engine | `429 / 403 / 5s JS` |
| `session` / `protocol` | Anomalous cookies or malformed HTTP headers | OWASP CRS `943xxx` / `920–921xxx` | `Observe` (logged) |

---

## 4. Verifying Logs, False-Positive Whitelisting & Replay / 验证日志、加白与重放闭环

After running the verification checks above:

```bash
# 1. Confirm blocked probes appear in Attack Logs
gmwaf waf-attack-log-list --json '{"page":1,"page_size":5}'

# 2. Inspect full matched rule metadata for a specific log ID
gmwaf waf-attack-log-detail --json '{"id":"<log-id>"}'

# 3. Replay a logged request against updated rules (dry-run, zero upstream impact)
gmwaf waf-attack-log-replay --json '{"id":"<log-id>"}'

# 4. Run full 33,877-sample BlazeHTTP benchmark (auto-restores policy on exit)
TARGET=http://127.0.0.1 HOST_HEADER=demo.gmwaf.test bash benchmarks/run_blazehttp.sh
```
