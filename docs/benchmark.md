# GM WAF Benchmark Summary / 性能与拦截基准汇总

> Back to [README (English)](../README.md) · [README (简体中文)](../README_ZH.md) · [Docs Index](./README.md) · [Raw Report](./BLAZEHTTP_BENCHMARK_REPORT.md)

## Test Environment & Provenance / 测试环境与口径

- **Date / 测试时间**: `2026-12-17` (`2026-12-16 17:40–17:46 UTC`)
- **Hardware / 硬件环境**: 8 vCPU Intel Xeon Gold 6148 @ 2.40 GHz / 7.8 GiB RAM / Ubuntu Linux 6.8.0-48-generic
- **Live Pipeline / 被测链路**: `Nginx 1.24.0 → bridge.lua → run/inspect.sock → gmwaf.service` (`CPUWeight=80`, `GOMEMLIMIT=512MiB`, `MemoryHigh=896M`, cgroup v2 `GOMAXPROCS`)
- **Benchmark Binary / 评测工具**: Official unmodified `chaitin/blazehttp v0.3.0` (33,877 samples; SHA-256: `808e68973c8f386a4583f0d8c3a6606c7177d145fca8ff40d23cca6952ecd288`)
- **Evaluated Build / 被测构建**: `gmwaf v0.3.0` pre-GA build (`SHA-256: 162913eecba872d6b48530bce38461a4260626c1d2451256660deb81b2e68415`). Subsequent `v0.3.0` GA patches added `CVE-2025-29927`, zero-bypass large-JSON pruning, and `try_files` deduplication (verified via 3-round live QA & unit regression).
- **Policy Configuration / 策略口径**: CC rate limiting, auto-ban, error rate limit, waiting room, and hotlink protection disabled during BlazeHTTP runs so single-source high-frequency testing does not distort rule detection accuracy. Full OWASP CRS v4 compatible rule engine + Go semantic engine + built-in CVE virtual patches + `gzip`/`deflate` body decompression enabled.
- **No Corpus Hardcoding / 非刷榜声明**: GM WAF uses general-purpose OWASP CRS v4 rules and lexical/semantic analysis with **zero BlazeHTTP-specific rule hardcoding** (evidenced objectively by 102 undetected attack samples and 227–229 FPs at PL1). Independent blind evaluation with **GoTestWAF**, **OWASP FTW**, or **Nuclei** is encouraged.

---

## 1. BlazeHTTP v0.3.0 Detection Accuracy Matrix (33,877 Samples)

| Profile / 测试组 | Concurrency | Samples / Errors | Detection (TP / 658) | False Positives (FP / 33,219) | Overall Accuracy | Avg Latency | Peak / Post-Test RSS |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Control (WAF OFF)** | 10 | Probe exit / 0 | — | 0% | — | — | 68.1 / 68.2 MB |
| **PL1 Balanced (Run 1)** | 10 | 33,877 / **0** | **84.50%** (556/658) | **0.68%** (227) | **99.03%** | **12.92 ms** | 349.1 / 188.3 MB |
| **PL1 Balanced (Run 2)** | 10 | 33,877 / **0** | **84.50%** (556/658) | **0.69%** (229) | **99.02%** | **12.89 ms** | 384.1 / 216.2 MB |
| **PL1 Balanced (Medium)** | 20 | 33,877 / **0** | **84.50%** (556/658) | **0.64%** (213) | **99.07%** | **25.94 ms** | 454.5 / 256.9 MB |
| **PL1 Balanced (High)** | 50 | 33,877 / **0** | **84.50%** (556/658) | **0.55%** (182) | **99.16%** | **66.10 ms** | 543.8 / 512.4 MB |
| **PL2 Strict** | 10 | 33,877 / **0** | **94.22%** (620/658) | 32.51% (10,798) | 68.01% | **24.08 ms** | 543.9 / 424.1 MB |

> **Why FP decreases slightly at `-c 20` / `-c 50` (`227 → 213 → 182`) / 并发升高时误报略降的透明解释**：At `-c 50` (average latency `66.10 ms`), a subset of oversized benign corpus requests hits `bridge.lua`'s `50 ms` Fail-Open timeout (intentionally preserving site availability under saturation), whereas all 658 malicious payloads match quickly in the early semantic/CRS stages and remain locked at `556/658 (84.50%)`. Operators requiring stricter timeout margins on saturated nodes can scale vCPU cores or tune bridge timeout accordingly.

---

## 2. Throughput & Tail Latency (`httpbench`, HTTP/1.1 Keep-Alive, 636,995 Requests, `0` Errors)

| Workload / 压测场景 | Concurrency | QPS | Avg Latency | P50 | P95 | P99 | Peak RSS |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **WAF OFF — Dynamic GET** | 10 | 9,909.8 | 0.99 ms | 0.94 ms | 1.59 ms | 2.02 ms | 424.1 MB\* |
| **WAF OFF — Dynamic GET** | 50 | 14,634.8 | 3.39 ms | 3.18 ms | 6.03 ms | 7.88 ms | 194.8 MB |
| **WAF OFF — Dynamic GET** | 100 | 17,802.7 | 5.59 ms | 5.27 ms | 9.85 ms | 12.65 ms | 194.4 MB |
| **WAF ON — Static Fast Path** (`/static/app.js`) | 50 | **16,434.7** | **3.03 ms** | **2.83 ms** | **5.41 ms** | **7.06 ms** | 194.4 MB |
| **WAF ON — WordPress `?ver=7.2` Static Bypass** | 50 | **27,865.0** | **1.76 ms** | **1.55 ms** | **3.68 ms** | **5.16 ms** | 194.6 MB |
| **WAF ON — Dynamic API** (Full CRS + Semantic) | 10 | **4,023.5** | **2.47 ms** | **2.23 ms** | **4.29 ms** | **6.21 ms** | 220.5 MB |
| **WAF ON — Dynamic API** (Full CRS + Semantic) | 50 | **4,536.5** | **10.99 ms** | **8.12 ms** | **29.19 ms** | **43.29 ms** | 239.5 MB |
| **WAF ON — Dynamic API** (Full CRS + Semantic) | 100 | **4,418.8** | **22.56 ms** | **10.37 ms** | **78.51 ms** | **249.97 ms** | 267.3 MB |
| **WAF ON — Mixed 90% Normal + 10% SQLi** | 50 | **4,373.8** | **11.40 ms** | **8.23 ms** | **30.01 ms** | **50.08 ms** | 252.9 MB |
| **WAF ON — POST JSON Body (180 B)** | 50 | **2,009.0** | **24.82 ms** | **14.25 ms** | **74.80 ms** | **140.34 ms** | 273.5 MB |
| **WAF ON — Live WordPress Home (PHP 8.5 + MySQL 9.7)** | 10 | **100.3** | **95.87 ms** | **92.37 ms** | **129.93 ms** | **145.47 ms** | 262.2 MB |

- Same-endpoint dynamic comparison at `c=10`: WAF OFF `0.99 ms` vs. WAF ON `2.47 ms` (**+1.48 ms** overhead for full OWASP CRS v4 + Go semantic inspection).
- Mixed 90/10 workload: **2,629 / 2,629 (100%)** SQLi probes blocked, `0` errors, `nr_throttled = 0`, `memory.events high = 0`.
- Post-load memory settled to **191.4 MB** within 3 seconds (no memory leak).

---

## 3. End-to-End QA, Chaos Self-Healing & Business Truth Verification (`2026-12-17`) / 全量功能、混沌自愈与真实业务核验

Beyond synthetic corpus benchmarks, `v0.3.0` passed 3 rounds of live-host HTTP & UI closed-loop QA (`0` open defects):

| Verification Suite / 核验套件 | Scope / 覆盖范围 | Result / 结果 |
| :--- | :--- | :---: |
| **Chaos Self-Healing (7 Scenarios)** | Nginx stopped, corrupted `nginx.conf`, deleted `systemd` + `kill -9`, deleted `inspect.sock`, tampered `bridge.token`, `chmod 000 bridge.lua`, external config drift | **7 / 7 PASS** |
| **Deep Combo, Pipeline & Live IP Feeds** | Pipeline stage reordering, DNF AND/OR truth table, IP group protection, live Cloudflare HTTPS CIDR sync (`< /16` wide-mask anti-self-ban), cross-site isolation, Waiting Room | **21 / 21 PASS** |
| **Real Business & UI Setting Truth** | Live WordPress journey, CMS rich-text FP fix, 4 global modes + ACME bypass, zero-byte `444` TCP drop, per-category `Block`/`Observe`/`Off`, 6 presets, Auth Shield, header rewrites | **21 / 21 PASS** |
| **Large JSON Pruning, GraphQL & `CVE-2025-29927`** | Clean 16 KB JSON inert-leaf pruning (`200`), 16 KB filler + SQLi/XSS/NoSQL/Fastjson zero-bypass (`403`), benign GraphQL (`200`), Next.js `x-middleware-subrequest` (`403`) | **PASS** |
| **Go Race Tests & Native i18n** | All 7 Go packages under `go test -race` + 2,360 `vue-i18n` EN/ZH keys compiled cleanly | **0 errors** |

---

## 4. Reproduce / 一键复现

```bash
# 1. Reproduce the 33,877-sample official chaitin/blazehttp v0.3.0 benchmark
TARGET=http://127.0.0.1 HOST_HEADER=demo.gmwaf.test bash benchmarks/run_blazehttp.sh

# 2. Independently verify static fast-path & dynamic API throughput using standard wrk or hey
# Static fast path (c=50, 10s):
wrk -t4 -c50 -d10s -H "Host: demo.gmwaf.test" http://127.0.0.1/static/app.js
# Dynamic API full CRS + semantic inspection (c=50, 10s):
wrk -t4 -c50 -d10s -H "Host: demo.gmwaf.test" "http://127.0.0.1/api/products?page=1&sort=price"
```
