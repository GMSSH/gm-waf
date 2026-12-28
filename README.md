<div align="center">

# GM WAF — Free Web Application Firewall for Host Nginx

<p align="center"><a href="#9-license--security"><img src="https://img.shields.io/badge/Edition-Free%20Community-10b981.svg" alt="Free Community Edition" height="20" align="absmiddle"></a> <a href="#3-benchmarks-33877-sample-blazehttp-results"><img src="https://img.shields.io/badge/Detection-86.93%25-6366f1.svg" alt="BlazeHTTP Detection 86.93%" height="20" align="absmiddle"></a> <a href="#3-benchmarks-33877-sample-blazehttp-results"><img src="https://img.shields.io/badge/Avg%20Latency-9.37%20ms-0ea5e9.svg" alt="Avg Latency 9.37 ms" height="20" align="absmiddle"></a> <a href="#3-benchmarks-33877-sample-blazehttp-results"><img src="https://img.shields.io/badge/Peak%20RSS-160%20MB-14b8a6.svg" alt="BlazeHTTP Peak RSS 160 MB" height="20" align="absmiddle"></a> <a href="#5-installation--deployment"><img src="https://img.shields.io/badge/Docker-Zero%20Required-3b82f6.svg" alt="Zero Docker Required" height="20" align="absmiddle"></a> <a href="https://discord.gg/ZwjKdRG8en"><img src="https://img.shields.io/badge/Discord-Join%20Community-5865F2.svg?logo=discord&logoColor=white" alt="Join GMSSH Discord" height="20" align="absmiddle"></a> <a href="./CHANGELOG.md"><img src="https://img.shields.io/badge/Version-v0.4.0%20(2026--12--28)-334155.svg" alt="Version v0.4.0" height="20" align="absmiddle"></a></p>

<p align="center"><strong>English</strong> · <a href="./README_ZH.md">简体中文</a></p>

</div>

**GM WAF** (CLI `gmwaf`) is a free Web Application Firewall (WAF) for Linux servers running host Nginx. Combining an **OWASP CRS v4 compatible rule engine** with a pure Go semantic analysis engine, it blocks SQL injection, XSS, malicious file uploads, SSRF, path traversal, OS command injection, deserialization, SSTI, and XXE. It requires no Docker and opens no public admin ports: static files stay on native Nginx `sendfile()`, and dynamic requests fail open automatically after `50 ms`.

> **Distribution**: **Free Community Edition** — all core protection features in this release are free to use for personal and commercial sites (pre-built binary distribution). This repository hosts official documentation, architecture diagrams, reproducible BlazeHTTP benchmarks, pre-built Releases, and community issue tracking.
>
> **Official Links**: [GMSSH Website](https://gmssh.com) · [GMSSH Main Repo](https://github.com/GMSSH/GMSSH) · [Discord](https://discord.gg/ZwjKdRG8en) · [Telegram](https://t.me/gmssh_official) · [X](https://x.com/GMSSH_OpsTool) · [Docs Index](./docs/README.md) · [CLI API](./docs/CLI_API.md) · [Migration Guide](./docs/MIGRATION.md) · [Changelog](./CHANGELOG.md) · [Releases](https://github.com/GMSSH/gm-waf/releases) · [Security](./SECURITY.md) · *Last updated: 2026-12-28*

| Key Facts | Details |
| :--- | :--- |
| **Edition & Pricing** | **Free Community Edition** (all current core features free for personal & commercial use) |
| **Deployment** | Pre-built single Go binary (`systemd`), hooks into host Nginx, **zero Docker** |
| **BlazeHTTP v0.3.0 (33,877 samples)** | **86.93%** detection (`572/658`) · **0.69%** FP (`229/33,219`) · **99.07%** accuracy · **9.37–9.38 ms** avg (`PL1`, `-c 10`, 2 runs) |
| **Memory Footprint** | **~71 MB** idle RSS (**159.5–164.4 MB** peak under full 33,877-sample PL1 load, **-54–57%** vs `v0.3.0`) |
| **Benchmark Provenance** | `2026-12-28` · 8 vCPU / 7.8 GiB · Ubuntu 6.8 · `gmwaf v0.4.0` · [Full Report](./docs/benchmark.md) |

---

## 1. What is GM WAF?

**GM WAF** is a self-hosted Web Application Firewall built for Linux developers, sysadmins, and teams running websites on host Nginx, and ships as a native zero-login app (**Web Firewall (WAF)**) inside **[GMSSH](https://gmssh.com)** (*visual Linux server management over SSH*, [github.com/GMSSH/GMSSH](https://github.com/GMSSH/GMSSH)).

Instead of forcing you to choose between **ModSecurity** (high false positives at 17.58% on CRS PL1, manual config tuning) and **Docker-based WAF stacks** (2–4 GB RAM overhead, mandatory Docker), GM WAF attaches directly to your existing host Nginx via a 50-line Lua cosocket bridge—keeping static traffic at kernel `sendfile()` speed while inspecting dynamic traffic in a single lightweight Go daemon.

### How It Works

![How GM WAF Works](./docs/images/how-it-works-en.svg)

---

## 2. Core Capabilities

| Area | Implementation |
| :--- | :--- |
| **Static Fast Path + Lua UDS Bridge** | Static files bypass WAF via native Nginx `sendfile()` (`66,551 QPS` on 4 KB JS; WordPress `?ver=` bypass `65,210 QPS`); internal redirect deduplication (`try_files` / SPA) prevents double CC/QPS counting; dynamic requests run over local `run/inspect.sock` (`~0.2 ms` RTT) with `50 ms` automatic Fail-Open and true zero-byte HTTP `444` silent drop support. |
| **5-Stage Hot-Reloadable Pipeline (`<1 ms`)** | Configurable order: `Whitelist → IP & Geo Block (Hybrid IPinfo Lite + ip2region) → CC / 5s JS Challenge / Waiting Room → Custom Rules (OR-of-ANDs + Site Password Gate) → Deep Engine (OWASP CRS v4 + Go Semantic + 13 CVEs)`. Includes **LLM inference gateway smart advisory & 1-click anti-FP**, zero-bypass large-JSON (`>1 KB`) pruning, native GraphQL compatibility, and CJK UTF-8 / Markdown / CMS rich-text FP optimization. |
| **Production Safety & Chaos Self-Healing** | Pre-reload `nginx -t` with automatic rollback, Nginx bridge drift detection & 1-click self-healing (verified across 7 chaos scenarios), zero-downtime binary upgrade auto-restart, dual-stack loopback & OfficeGuard NAT anti-lockout, Under-Attack control-plane exemption, high-load auto-degrade, and **TCP `80,443`-scoped L3/L4 host firewall sync** (`GM-WAF` comment) that never locks out SSH (port 22). |
| **Zero Extra Attack Surface** | No exposed admin web port and no separate WAF login; control plane runs locally over `0600` `run/control.sock` via `gmwaf` CLI or [GMSSH](https://github.com/GMSSH/GMSSH) over SSH. |
| **Observability, Feeds & Compliance** | AES-GCM encrypted secrets, tamper-evident **HMAC-SHA256 audit chain**, 50 atomic config snapshots with 1-click rollback, 1M-row SQLite log optimization, priority-queued alert webhooks (DingTalk, WeCom, Feishu, Generic HMAC), and SSRF-hardened external **blocklist & allowlist IP/rule feeds** (Bearer token + ETag `304`). |

### Protection Coverage: 17 Categories + 13 CVE Virtual Patches

GM WAF ships with **17 independently switchable detection categories** (`Block` / `Observe` / `Off`, globally or per site)—covering SQLi, XSS, File Upload, SSRF, LFI/Path Traversal, RCE, PHP, Java, Java Deserialization, SSTI, XXE, ASP/.NET, Node.js, CVE Virtual Patches, Scanners, Session/Cookie, and HTTP Protocol—plus **13 built-in hot-reloadable CVE virtual patches** (Next.js `CVE-2025-29927`, PHP-CGI `CVE-2024-4577`, Log4Shell, Spring4Shell, Confluence, WebLogic, ThinkPHP, Jenkins CLI, etc.).

→ Full reference tables: **[17-Category Protection Matrix](./docs/protection-matrix.md)** · **[13 Built-in CVE Virtual Patches](./docs/cve-patches.md)**

### System Architecture

![GM WAF System Architecture](./docs/images/architecture-en.svg)

---

## 3. Benchmarks: 33,877-Sample BlazeHTTP Results

**Summary**: Across two consecutive runs of the official unmodified **33,877-sample `chaitin/blazehttp v0.3.0`** corpus (`2026-12-28`, `gmwaf v0.4.0`), GM WAF PL1 Balanced locks in **86.93% detection** (`572/658`, `+2.43%` vs `v0.3.0`), **0.69% false positives** (`229/33,219`), **99.07% overall accuracy**, and **9.37–9.38 ms average latency** (`-27%` faster, `1,037 req/s`) with **159.5–164.4 MB peak RSS** (`-54–57%` memory vs `v0.3.0`) and `0` errors. Under `httpbench` (`c=50`, 1.34M total requests, `0` errors), static fast-path serves **66,551 QPS** (WordPress `?ver=` static bypass **65,210 QPS**), dynamic full CRS+semantic serves **4,703 QPS**, 2 KB JSON POST serves **3,956 QPS**, and 90% normal + 10% SQLi mixed traffic serves **4,596 QPS** with **2,765/2,765 (100%)** SQLi blocked (`nr_throttled = 0`, `memory.events high = 0`).

| Test Profile / Workload | Concurrency | Key Result | Avg Latency | Peak / Idle RSS |
| :--- | :---: | :--- | :---: | :---: |
| **BlazeHTTP v0.3.0 — PL1 Balanced** (2 runs) | 10 | **86.93%** detection (`572/658`) · **0.69%** FP (`229`) · **99.07%** accuracy | **9.37–9.38 ms** | **159.5–164.4** / ~71 MB |
| **BlazeHTTP v0.3.0 — PL2 Strict** | 10 | **94.68%** detection (`623/658`) · 32.73% FP | **16.40 ms** | **240.5** / ~71 MB |
| **BlazeHTTP v0.3.0 — PL3 Paranoid** | 10 | **95.29%** detection (`627/658`) · 33.50% FP | **18.72 ms** | **303.1** / ~71 MB |
| **httpbench — Static Fast Path** (`/static/app.js`, 4 KB) | 50 | **66,551 QPS** (WordPress `?ver=` bypass **65,210 QPS**, 0 errors) | **0.70 ms** | 231.6 MB *(flat)* |
| **httpbench — Dynamic API** (Full CRS + Semantic) | 50 | **4,703 QPS** (0 errors; `+1.71 ms` at `c=10` vs WAF OFF) | **10.60 ms** | 292.5 MB |
| **httpbench — Mixed 90% Normal + 10% SQLi** | 50 | **4,596 QPS** · **100% SQLi blocked** (`2,765/2,765`, 0 errors) | **10.83 ms** | 290.4 MB |
| **httpbench — Large JSON POST (2 KB)** | 50 | **3,956 QPS** (zero-bypass `>1 KB` inert-leaf pruning, 0 errors) | **12.60 ms** | 343.7 MB |

> **Test Environment**: `2026-12-28`, 8 vCPU Intel Xeon Gold 6148 / 7.8 GiB RAM / Ubuntu 6.8, live `Nginx 1.24.0 → bridge.lua → inspect.sock → gmwaf v0.4.0` (`SHA-256: 8dc6f42f...564902f9`), `chaitin/blazehttp v0.3.0` (`SHA-256: 808e6897...2ecd288`), `nr_throttled = 0`, `memory.events high = 0`.  
> → Complete matrices, P50/P95/P99 latency & reproduction script: **[docs/benchmark.md](./docs/benchmark.md)** · **[Raw Report](./docs/BLAZEHTTP_BENCHMARK_REPORT.md)**

---

## 4. Comparison: Architecture & Benchmark Reference

**Summary**: Compared with traditional Nginx WAF modules (such as ModSecurity CRS PL1) and typical Docker-based reverse-proxy WAF stacks, GM WAF attaches directly to host Nginx as a single `systemd` binary (**~71 MB idle RSS**, **160 MB peak under full BlazeHTTP PL1**, **zero Docker**, **zero exposed admin port**) and records **86.93% detection**, **0.69% false positives**, and **9.37–9.38 ms average latency** on the 33,877-sample BlazeHTTP v0.3.0 corpus. Use [`benchmarks/run_blazehttp.sh`](./benchmarks/run_blazehttp.sh) to benchmark side-by-side on your own hardware.

| Dimension | ModSecurity (CRS PL1)\* | Typical Docker Reverse-Proxy WAFs | **GM WAF v0.4.0 (PL1, `-c 10`)** |
| :--- | :---: | :---: | :---: |
| **Deployment Model** | Nginx C module (`nginx.conf`) | Multi-container Docker proxy stack | **Single Go `systemd` binary + 50-line Lua bridge** |
| **Docker Required** | No | Yes | **No** |
| **Memory Footprint (RSS)** | ~300–500 MB | 2–4 GB | **~71 MB idle** *(160–164 MB full PL1 peak)* |
| **Static Assets Path** | Passes through module hooks | Extra container proxy hop | **Bypasses WAF via native `sendfile()`** (`66,551 QPS`) |
| **Public Admin Port** | None (CLI config) | Separate web admin port | **None** (local `0600` UDS / GMSSH over SSH) |
| **BlazeHTTP Detection Rate** | 69.74%\* | Varies by engine/tier | **86.93%** *(572 / 658)* |
| **BlazeHTTP False Positives** | 17.58%\* | Varies by engine/tier | **0.69%** *(229 / 33,219)* |
| **BlazeHTTP Avg Latency** | 31.15 ms\* | Varies by hardware | **9.37–9.38 ms** |
| **Pricing (Current Edition)** | Free (Open Source) | Often Community / Paid Pro split | **Free Community Edition (All Core Features)** |

> **Methodology Disclaimer**: \*ModSecurity (CRS PL1) baseline figures are cited from published BlazeHTTP benchmark reports on different hardware and corpus counts (`33,669` vs. `33,877`), provided strictly for order-of-magnitude reference rather than a direct apples-to-apples ranking. GM WAF runs disabled CC/auto-ban so single-source traffic would not skew rule accuracy.

---

## 5. Installation & Deployment

### Prerequisites & Fit
- **Supported**: Linux (`amd64` / `arm64`) with `systemd` and host Nginx compiled with `ngx_http_lua_module` (if missing, GM WAF detects it and guides Lua-enabled Nginx installation).
- **Not a fit for**: Windows servers, or environments where you specifically want a cloud-hosted SaaS CDN WAF rather than self-hosted Nginx protection.

### Option A — 1-Click Install via GMSSH App Center (Recommended)

1. Connect to your Linux server in **[GMSSH](https://gmssh.com)** ([github.com/GMSSH/GMSSH](https://github.com/GMSSH/GMSSH)) over SSH—no web panel installation needed.
2. Open **App Center** → search **Web Firewall (WAF)** → click **Install**.
3. Open **Web Firewall (WAF)** → run **Nginx Bridge Health Check** → click **Enable Protection**.

### Option B — Standalone Linux Binary (`systemd`)

Download the pre-built static binary (`linux-amd64` or `linux-arm64`) from [GitHub Releases](https://github.com/GMSSH/gm-waf/releases):

```bash
# 1. Download latest release binary & verify SHA-256 (replace arch with arm64 on ARM servers)
curl -fL "https://github.com/GMSSH/gm-waf/releases/latest/download/gmwaf-linux-amd64" -o /usr/local/bin/gmwaf
curl -fL "https://github.com/GMSSH/gm-waf/releases/latest/download/SHA256SUMS.txt" | grep gmwaf-linux-amd64
chmod +x /usr/local/bin/gmwaf

# 2. Register and start the systemd service
gmwaf systemd-unit > /etc/systemd/system/gmwaf.service
systemctl daemon-reload && systemctl enable --now gmwaf.service

# 3. Enable host Nginx bridge & sync sites (auto-backup + nginx -t validation)
gmwaf waf-nginx-enable
gmwaf waf-sites-sync
```

> → Detailed walkthroughs: **[Site Onboarding & CDN Real-IP Guide](./docs/ADD_SITE.md)** · **[Migrating from ModSecurity / Docker / Panel WAFs](./docs/MIGRATION.md)** · **[50+ CLI & Automation API Reference](./docs/CLI_API.md)**

---

## 6. FAQ

**What is the licensing and distribution model?**  
The current **Free Community Edition** includes all core protection features (17 detection categories, 13 CVE virtual patches, CC/5s JS shield, custom rules, alert webhooks, HMAC audit chain, host firewall linkage) free for both personal and commercial sites, with no mandatory login or telemetry. It is distributed as pre-built static binaries; third-party open-source dependencies are attributed in [THIRD-PARTY-NOTICES.md](./THIRD-PARTY-NOTICES.md).

**Does GM WAF require Docker?**  
No. It runs as a single statically compiled Go binary managed by `systemd` (~71 MB idle RSS, ~160 MB peak under full BlazeHTTP PL1 load) and hooks into your existing host Nginx.

**Will it slow down my website?**  
Static assets bypass WAF completely via native Nginx `sendfile()` (`66,551 QPS` on 4 KB JS; WordPress `?ver=` static bypass `65,210 QPS`). Dynamic requests are inspected over a local Unix socket (`~0.2 ms` RTT) and automatically fail open after `50 ms`; full 33,877-sample BlazeHTTP average latency is `9.37–9.38 ms` (`-c 10`).

**How does it compare to ModSecurity and Docker-based WAFs?**  
See [Section 4](#4-comparison-architecture--benchmark-reference). GM WAF runs as a single `systemd` binary (~71 MB idle RSS, ~160 MB full PL1 peak, zero Docker, no exposed admin port) and records `86.93%` detection / `0.69%` FP / `9.37–9.38 ms` avg latency on BlazeHTTP v0.3.0; we encourage side-by-side self-testing on your own hardware.

**Can it break my Nginx config or lock me out of SSH?**  
Every Nginx update is backed up and checked with `nginx -t` first, rolling back automatically on error. Loopback addresses (`127.0.0.1`, `::1`) cannot be blocked by rules, and L3/L4 host firewall sync only blocks Web TCP ports (`80,443`), never SSH (port 22).

**Can I run GM WAF without GMSSH?**  
Yes. The `gmwaf` daemon and all **50+ JSON-RPC CLI actions** ([docs/CLI_API.md](./docs/CLI_API.md)) run standalone under `systemd`. Using **[GMSSH](https://github.com/GMSSH/GMSSH)** adds the zero-login visual UI, 2D/3D attack map, and 1-click App Center deployment.

**How do I resolve a false positive?**  
Open **Attack Logs**, inspect the syntax-highlighted request, click **1-Click Whitelist** to create a site + URI + rule-ID exemption (`<1 ms` hot reload), and click **Replay** to confirm it passes.

**How do I verify protection is working?**  
Run `gmwaf waf-simulate-attack --json '{"host":"your-domain"}'` or use the 10-category `curl` smoke script in [docs/testing.md](./docs/testing.md).

> → More troubleshooting Q&As (Nginx Lua module, Cloudflare/CDN Real IP, WordPress tuning, uninstall/rollback): **[docs/FAQ.md](./docs/FAQ.md)**

---

## 7. Screenshots

<table>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/screenshots/01-overview-2d.png" alt="Security Overview — 2D Attack Map, 24h Trends & Top Hosts" />
      <br /><sub><b>Security Overview (2D Map)</b> — Real-time QPS, 24h trends & block breakdown</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/screenshots/02-overview-3d.png" alt="3D Global Attack Situation Globe & Live Feed" />
      <br /><sub><b>3D Attack Globe</b> — Interactive 3D threat trajectory globe & live intercept stream</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/screenshots/03-sites.png" alt="Protected Sites & Per-Site Policy Overrides" />
      <br /><sub><b>Protected Sites</b> — Auto-discovered Nginx sites, per-site toggles & Password Gate</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/screenshots/04-attack-logs.png" alt="Attack Logs & Syntax-Highlighted Request Inspector" />
      <br /><sub><b>Attack Logs & Inspector</b> — Highlighted HTTP payload, 1-click IP ban & whitelist</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/screenshots/05-base-protection.png" alt="Base Protection — 6 Scenario Presets & 17 CRS Categories" />
      <br /><sub><b>Base Protection</b> — 6 turn-key presets, 17 categories & hot-reloadable CVE patches</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/screenshots/06-cc-protection.png" alt="CC Rate Limiting, 4xx/5xx Error Limit & Waiting Room" />
      <br /><sub><b>CC & Error Limiting</b> — Global/per-path CC, 4xx/5xx error limit, Waiting Room & Auto-Ban</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/screenshots/07-custom-rules.png" alt="Custom Rules — Grouped AND/OR Builder & Rule Feeds" />
      <br /><sub><b>Custom Rules</b> — Templates, grouped AND/OR matcher, IP groups & external feeds</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/screenshots/08-alerts.png" alt="Alert Notifications — DingTalk, WeCom, Feishu & Generic HMAC" />
      <br /><sub><b>Alert Notifications</b> — DingTalk / WeCom / Feishu / Generic HMAC-SHA256 webhooks</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/screenshots/09-audit.png" alt="Operations Audit Trail & Atomic Configuration Snapshots" />
      <br /><sub><b>Audit Trail & Snapshots</b> — HMAC-SHA256 audit log & 50 atomic config snapshots</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/screenshots/10-settings.png" alt="General Settings — Real IP, Custom Block Pages & Engine Status" />
      <br /><sub><b>General Settings</b> — Real IP extraction, custom block/maintenance pages & Nginx status</sub>
    </td>
  </tr>
</table>

---

## 8. Testing & Verification

- **Sample Smoke Script**: Tests 1 benign control (`200`) + 10 live attack categories (`403`: SQLi, XSS, LFI, RCE, SSRF, SSTI, XXE, Log4Shell, `.php` upload, Scanner UA).
- **Engine Self-Check & Audit Integrity**: `gmwaf waf-simulate-attack` and `gmwaf waf-audit-verify`.
- **BlazeHTTP Full Reproduction**: `TARGET=http://127.0.0.1 HOST_HEADER=demo.gmwaf.test bash benchmarks/run_blazehttp.sh`.

→ Copy-pasteable scripts & sample matrix: **[docs/testing.md](./docs/testing.md)** · **[docs/PAYLOADS.md](./docs/PAYLOADS.md)** · **[docs/benchmark.md](./docs/benchmark.md)**

---

## 9. License & Security

- **License**: **Free Community Edition** — free to use for personal and commercial sites (pre-built binary distribution; see [LICENSE-COMMUNITY.md](./LICENSE-COMMUNITY.md)).
- **Third-Party Notices**: Full list of open-source third-party libraries and their licenses (Apache-2.0, MIT, BSD-3-Clause, ISC) is documented in [THIRD-PARTY-NOTICES.md](./THIRD-PARTY-NOTICES.md).
- **Offline GeoIP**: `ip.dat` is not bundled; at runtime `gmwaf` loads `/opt/gm/waf/ip.dat` or `GMWAF_IP_DAT`.
- **Community**: Join the **[GMSSH Discord](https://discord.gg/ZwjKdRG8en)** for Q&A, false-positive feedback, and feature requests.
- **Security Reporting**: See [SECURITY.md](./SECURITY.md) or report vulnerabilities privately via [GitHub Security Advisories](https://github.com/GMSSH/gm-waf/security/advisories).
- **Ecosystem**: Built by the team behind **[GMSSH](https://gmssh.com)** (*No Panel to Install. Just SSH.*) — star the main project at **[github.com/GMSSH/GMSSH](https://github.com/GMSSH/GMSSH)**.

---

## 10. Roadmap & Changelog

**Planned Directions**:
- AI-assisted false-positive triage & adaptive normal-traffic allowlist learning.
- Multi-node cluster config sync & Redis-backed distributed CC / Waiting Room.
- TLS JA3/JA4 & HTTP/2 fingerprinting, API-bound interactive challenges, and response protection (optional HTML/JS obfuscation & dynamic watermarking).
- Cloud threat feeds, Syslog SIEM delivery (RFC 5424 / 5425 / CEF), Prometheus / OpenTelemetry export, and HTTP/3 / SSE inspection presets.

→ Release history: **[CHANGELOG.md](./CHANGELOG.md)** · **[GitHub Releases](https://github.com/GMSSH/gm-waf/releases)**
