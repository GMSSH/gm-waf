# GM WAF Technical Architecture / 系统技术架构说明（v0.3.0）

> Back to [README (English)](../README.md) · [README (简体中文)](../README_ZH.md) · [Docs Index](./README.md) · [CLI & Automation API](./CLI_API.md)

---

## 1. Design Principles / 架构设计原则

GM WAF attaches directly to host Nginx on Linux and supports both **standalone `systemd` operation** and the zero-login visual console in **[GMSSH](https://gmssh.com)** / **[极目Linux桌面(GMSSH)](https://gm.cn)**:

1. **Zero Extra Public Attack Surface / 零额外公网暴露面**  
   No separate web admin port and no extra login screen. The control plane listens strictly on local `0600` Unix Domain Socket (`run/control.sock`), exposing **50+ JSON-RPC CLI actions** for shell/Python automation and SSH-tunneled management via GMSSH.
2. **Static Fast Path + Thin Lua UDS Bridge / 静态零拷贝直出 + 50 行 Lua 薄桥**  
   - Static files (`.css`, `.js`, `.png`, `.svg`, `.woff2`, `.mp4`, etc., plus safe WordPress `?ver=` version queries) bypass WAF completely and stay on native Nginx kernel `sendfile()`.
   - Dynamic requests (HTML, API, PHP, POST JSON/XML/form, including bounded `gzip`/`deflate` decompression) are sent over a non-blocking cosocket pool via 50-line zero-dependency `bridge.lua` to local `run/inspect.sock` (`0660` permissions + constant-time token auth, `~0.2 ms` RTT) with **`50 ms` automatic Fail-Open**, `try_files`/SPA internal-redirect deduplication, and true zero-byte HTTP `444` silent TCP drop.
3. **Production Safety & Chaos Self-Healing / 生产防误伤与混沌自愈**  
   - Pre-flight check verifies `ngx_http_lua_module`, scans for third-party WAF conflicts, and detects bridge config/token drift (`ApplyExpectedDrift`) with 1-click self-healing recovery.
   - Every Nginx config write creates a backup and runs `nginx -t` first—rolling back automatically on validation failure without triggering `reload`; in-place binary upgrades auto-restart seamlessly (`flock` + 30s cooldown).
   - L3/L4 host firewall sync (GM Host Firewall / `iptables` / `ip6tables`) is strictly scoped to Web TCP ports (`80,443`), and dual-stack loopback (`127.0.0.1` & `::1`) is permanently exempt so SSH (port 22) can never be locked out.

---

## 2. Layered System Architecture / 系统分层架构

![GM WAF System Architecture (EN)](./images/architecture-en.svg)

| Component / 组件 | Responsibility / 职责 |
| :--- | :--- |
| **Host Nginx + `bridge.lua`** | Native `sendfile()` static bypass + 50-line zero-dependency Lua UDS bridge (`50 ms` automatic Fail-Open) |
| **`gmwaf` Daemon (`systemd`)** | Single statically compiled Go binary tuned with `CPUWeight=80`, `GOMEMLIMIT=512MiB`, `MemoryHigh=896M`, and cgroup v2 `GOMAXPROCS` auto-scaling |
| **5-Stage Hot-Reload Pipeline (`<1 ms`)** | Configurable order: `Whitelist → IP & Geo Block (ip.dat) → CC / 5s JS Challenge / Waiting Room → Custom Rules (OR-of-ANDs + Site Password Gate) → Deep Engine (OWASP CRS v4 compatible + Go Semantic + 13 CVE Patches + Zero-Bypass Large JSON Pruning)` |
| **Dual SQLite WAL Storage** | `config.db` (AES-GCM encrypted secrets + 50 atomic snapshots + tamper-evident HMAC-SHA256 audit chain) and `logs.db` (coalesced async attack-log writer) |
| **Linkage & Observability** | TCP `80,443`-scoped host firewall linkage, priority-queued alert webhooks (DingTalk / WeCom / Feishu / Generic HMAC), and SSRF-hardened external rule feeds |

---

## 3. Core CLI Command Groups / 核心 CLI 命令分组

All 50+ JSON-RPC CLI commands share a single JSON envelope (`--json`, `--json-b64`, `--json-stdin`, `--json-b64-stdin`, `--actor`). Full request/response reference and Python automation examples are in **[docs/CLI_API.md](./CLI_API.md)**.

- **Runtime & Nginx Bridge / 运行与桥接体检**：`gmwaf daemon`, `gmwaf systemd-unit`, `gmwaf version`, `waf-engine-control`, `waf-health-check`, `waf-nginx-status`, `waf-nginx-enable`, `waf-nginx-disable`, `waf-nginx-scan-sites`, `waf-sites-sync`
- **Sites, Policies & Rules / 站点、策略与规则**：`waf-overview`, `waf-site-{list,save,delete,reset}`, `waf-policy-{get,save}`, `waf-rule-{list,save,delete}`, `waf-vpatch-{list,save,delete}`, `waf-rules-{export,import}`
- **IP, Auto-Ban & Host Firewall / IP、封禁与宿主机联动**：`waf-ipgroup-{list,save,delete}`, `waf-autoban-{list,unban}`, `waf-host-ban-ip`, `waf-host-unban-ip`, `waf-ip-unban`, `waf-under-attack-toggle`, `waf-waiting-room-{status,clear}`
- **Logs, Replay & Audit / 日志、重放与防篡改审计**：`waf-attack-log-{list,detail,whitelist,replay}`, `waf-simulate-attack`, `waf-snapshot-{list,rollback}`, `waf-audit-log-list`, `waf-audit-verify`
