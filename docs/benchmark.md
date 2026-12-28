# GM WAF Benchmark Summary / 性能与拦截基准汇总

> Back to [README (English)](../README.md) · [README (简体中文)](../README_ZH.md) · [Docs Index](./README.md) · [Raw Report](./BLAZEHTTP_BENCHMARK_REPORT.md)

## Test Environment & Provenance / 测试环境与口径

- **Date / 测试时间**: `2026-12-28` (`2026-12-28 15:31–15:38 UTC`)
- **Hardware / 硬件环境**: 8 vCPU Intel Xeon Gold 6148 @ 2.40 GHz / 7.8 GiB RAM / Ubuntu Linux 6.8.0-48-generic
- **Live Pipeline / 被测链路**: `Nginx 1.24.0 (Ubuntu) → bridge.lua → run/inspect.sock → gmwaf.service` (`CPUWeight=80`, `GOMEMLIMIT=512MiB`, `MemoryHigh=896M`, `MemoryMax=1G`, cgroup v2 `GOMAXPROCS`)
- **Benchmark Binary / 评测工具**: Official unmodified `chaitin/blazehttp v0.3.0` (33,877 samples; SHA-256: `808e68973c8f386a4583f0d8c3a6606c7177d145fca8ff40d23cca6952ecd288`)
- **Evaluated Binary / 被测发行二进制**: Exact `gmwaf-linux-amd64 v0.4.0` release binary (`SHA-256: 8dc6f42fd0af970bdec8934e2c407bc3fbd58fd94777f9ff3d90400e564902f9`)
- **Policy Configuration / 策略口径**: CC rate limiting, auto-ban, error rate limit, waiting room, login brute-force, and hotlink protection disabled during BlazeHTTP runs so single-source high-frequency testing does not distort rule detection accuracy. Full OWASP CRS v4 compatible rule engine + Go semantic engine + 13 built-in CVE virtual patches + `gzip`/`deflate` body decompression enabled.
- **No Corpus Hardcoding / 非刷榜声明**: GM WAF uses general-purpose OWASP CRS v4 rules and lexical/semantic analysis with **zero BlazeHTTP-specific rule hardcoding** (evidenced objectively by 86 undetected attack samples and 229 FPs at PL1). Independent blind evaluation with **GoTestWAF**, **OWASP FTW**, or **Nuclei** is encouraged.

---

## 1. BlazeHTTP v0.3.0 Detection Accuracy Matrix (33,877 Samples, `v0.4.0`)

| Profile / 测试组 | Concurrency | Samples / Errors | Detection (TP / 658) | False Positives (FP / 33,219) | Overall Accuracy | Avg Latency | Wall Time (Throughput) | Peak / Post-Test RSS |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Control (WAF OFF)** | 10 | Probe exit / 0 | — | 0% | — | — | 0.02 s | 73.4 / 73.4 MB |
| **PL1 Balanced (Run 1)** | 10 | 33,877 / **0** | **86.93%** (572/658) | **0.69%** (229) | **99.07%** | **9.38 ms** | 32.67 s (**1,036.9 req/s**) | **159.5 / 140.3 MB** |
| **PL1 Balanced (Run 2)** | 10 | 33,877 / **0** | **86.93%** (572/658) | **0.69%** (229) | **99.07%** | **9.37 ms** | 32.65 s (**1,037.6 req/s**) | **164.4 / 155.4 MB** |
| **PL1 Balanced (Medium)** | 20 | 33,877 / **0** | **86.93%** (572/658) | **0.67%** (222) | **99.09%** | **18.57 ms** | 32.19 s (**1,052.4 req/s**) | **184.5 / 155.8 MB** |
| **PL1 Balanced (High)** | 50 | 33,877 / **0** | **86.17%** (567/658) | **0.59%** (196) | **99.15%** | **47.31 ms** | 32.79 s (**1,033.2 req/s**) | **251.1 / 157.7 MB** |
| **PL2 Strict** | 10 | 33,877 / **0** | **94.68%** (623/658) | 32.73% (10,874) | 67.80% | **16.40 ms** | 56.45 s (**600.1 req/s**) | **240.5 / 230.8 MB** |
| **PL3 Paranoid** | 10 | 33,877 / **0** | **95.29%** (627/658) | 33.50% (11,127) | 67.06% | **18.72 ms** | 64.30 s (**526.9 req/s**) | **303.1 / 292.8 MB** |

### Version-over-Version Progress (`v0.3.0` → `v0.4.0`, Same Hardware & Pipeline)

| Metric (BlazeHTTP v0.3.0, PL1 `-c 10`) | `v0.3.0` (`2026-12-17`) | **`v0.4.0` (`2026-12-28`)** | Improvement / 变化 |
| :--- | :---: | :---: | :---: |
| **Detection Rate (TP / 658)** | 84.50% (556/658) | **86.93% (572/658)** | **+2.43% (+16 attacks, -15.7% FN)** |
| **False Positives (FP / 33,219)** | 0.68–0.69% (227–229) | **0.69% (229, 0 variance)** | **Unchanged (zero FP inflation)** |
| **Overall Accuracy** | 99.02–99.03% | **99.07%** | **+0.04–0.05%** |
| **Avg Latency** | 12.89–12.92 ms | **9.37–9.38 ms** | **-27.3% faster** |
| **Full-Corpus Throughput** | 756.5–758.0 req/s | **1,036.9–1,037.6 req/s** | **+36.9% higher** |
| **Peak RSS (PL1 `-c 10`)** | 349.1–384.1 MB | **159.5–164.4 MB** | **-54.3% to -57.2% lower** |
| **Peak RSS (PL2 `-c 10`)** | 543.9 MB | **240.5 MB** | **-55.8% lower** |

> **Transparent Note on `-c 50` Saturation / 饱和并发透明说明**：At `-c 50` saturation (average latency `47.31 ms`), a small fraction of oversized corpus samples reaches `bridge.lua`'s `50 ms` Fail-Open timeout (intentionally prioritizing site availability over blocking latency spikes), shifting FP from `229 → 196` and TP from `572 → 567`. Across `-c 10` (Run 1 & Run 2) and `-c 20`, detection remains strictly locked at `572/658 (86.93%)` with `0` errors.

---

## 2. Throughput & Tail Latency (`httpbench`, HTTP/1.1 Keep-Alive, 1,343,196 Requests, `0` Errors)

| Workload / 压测场景 | Concurrency | QPS | Avg Latency | P50 | P95 | P99 | Peak RSS |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **WAF OFF — Dynamic GET** | 10 | 14,976.2 | 0.65 ms | 0.61 ms | 1.06 ms | 1.42 ms | 293.1 MB\* |
| **WAF OFF — Dynamic GET** | 50 | 24,645.6 | 2.01 ms | 1.83 ms | 3.87 ms | 5.13 ms | 231.6 MB |
| **WAF OFF — Dynamic GET** | 100 | 28,427.6 | 3.48 ms | 3.19 ms | 6.78 ms | 9.00 ms | 231.6 MB |
| **WAF ON — Static Fast Path** (`/static/app.js`, 4 KB) | 50 | **66,551.5** | **0.70 ms** | **0.42 ms** | **2.20 ms** | **3.51 ms** | 231.6 MB *(flat)* |
| **WAF ON — WordPress `?ver=7.2` Static Bypass** | 50 | **65,210.9** | **0.72 ms** | **0.43 ms** | **2.22 ms** | **3.63 ms** | 231.6 MB *(flat)* |
| **WAF ON — Dynamic API** (Full CRS + Semantic) | 10 | **4,201.2** | **2.36 ms** | **2.09 ms** | **4.16 ms** | **6.35 ms** | 263.5 MB |
| **WAF ON — Dynamic API** (Full CRS + Semantic) | 50 | **4,703.0** | **10.60 ms** | **7.57 ms** | **29.16 ms** | **51.49 ms** | 292.5 MB |
| **WAF ON — Dynamic API** (Full CRS + Semantic) | 100 | **4,570.9** | **21.80 ms** | **10.51 ms** | **85.61 ms** | **208.49 ms** | 323.1 MB |
| **WAF ON — Mixed 90% Normal + 10% SQLi** | 50 | **4,596.1** | **10.83 ms** | **7.79 ms** | **29.06 ms** | **51.27 ms** | 290.4 MB |
| **WAF ON — POST JSON Body (180 B)** | 50 | **1,907.8** | **26.13 ms** | **13.34 ms** | **87.73 ms** | **174.84 ms** | 337.3 MB |
| **WAF ON — POST Large JSON Body (2 KB)** | 50 | **3,956.2** | **12.60 ms** | **8.01 ms** | **39.03 ms** | **69.73 ms** | 343.7 MB |

*\* Note: `WAF OFF` (`c=10`) ran immediately after `PL3` completed (`293.1 MB` residual GC before settling to `231.6 MB` during the next run). Throughout all 790,811 static fast-path and WordPress `?ver=` requests, `gmwaf` RSS stayed completely flat (`231.6 MB`), proving zero WAF daemon involvement on static paths.*

- Same-endpoint dynamic comparison at `c=10`: WAF OFF `0.65 ms` vs. WAF ON `2.36 ms` (**+1.71 ms** overhead for full OWASP CRS v4 + Go semantic inspection).
- Mixed 90/10 workload: **2,765 / 2,765 (100%)** SQLi probes blocked, `0` errors.
- Large JSON (`2 KB`, `>1 KB` inert-leaf pruning): **3,956.2 QPS / 12.60 ms avg** (`2.07×` faster than unpruned 180 B JSON while preserving zero-bypass attack detection).
- Across all **1,546,458 total requests** (203,262 BlazeHTTP + 1,343,196 `httpbench`): **`0` errors**, **`nr_throttled = 0`**, **`memory.events high = 0`**, **`memory.events max = 0`**.

---

## 3. End-to-End QA, Chaos Self-Healing & Regression Suite

| Verification Suite / 核验套件 | Scope / 覆盖范围 | Result / 结果 |
| :--- | :--- | :---: |
| **Go Race Test Suite (`v0.4.0`)** | All 7 Go packages (`adapter/cli`, `control`, `geoip`, `nginxbridge`, `service`, `storage`, `waf`) under `go test -race -count=1 ./...` | **7 / 7 PASS (0 races)** |
| **Chaos Self-Healing (7 Scenarios)** | Nginx stopped, corrupted `nginx.conf`, deleted `systemd` + `kill -9`, deleted `inspect.sock`, tampered `bridge.token`, `chmod 000 bridge.lua`, external config drift | **7 / 7 PASS** |
| **Deep Combo, Pipeline & Live IP Feeds** | Pipeline stage reordering, DNF AND/OR truth table, IP group protection, live blocklist/allowlist feeds (Bearer + ETag 304, `< /16` anti-self-ban), cross-site isolation, Waiting Room | **21 / 21 PASS** |
| **Real Business & Anti-FP Truth** | Live WordPress journey, LLM inference gateway advisory & 1-click anti-FP, CJK UTF-8 & Markdown backtick FP elimination, 16 KB JSON zero-bypass pruning, GraphQL, Next.js `CVE-2025-29927`, zero-byte `444` drop | **PASS** |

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
