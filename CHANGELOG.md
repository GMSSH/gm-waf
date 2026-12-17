# Changelog / 版本更新日志

All notable changes to **GM WAF** (`gmwaf`) are documented in this file.  
本文件记录 **GM WAF（`gmwaf`）** 免费社区版的重要功能演进与性能修复。

---

## [v0.3.0] — 2026-12-17

### Detection & Engine / 检测与规则引擎
- Integrated an **OWASP CRS v4 compatible rule engine** alongside a pure Go multi-layer lexical/semantic engine covering **17 independently configurable protection categories** (`Block` / `Observe` / `Off`, globally or per site).  
  融合兼容 OWASP CRS v4 规范的规则引擎与纯 Go 多层词法语义引擎，覆盖 17 类可按全局/单站独立开关（拦截 / 观察 / 关闭）的防护分类。
- Added **13 built-in hot-reloadable CVE virtual patches** (`CVE-2025-29927`, `CVE-2024-4577`, `CVE-2024-3400`, `CVE-2024-23897`, `CVE-2023-38646`, `CVE-2023-22515`, `CVE-2022-22965`, `CVE-2022-22963`, `CVE-2022-22947`, `CVE-2021-44228`, `CVE-2021-41773`, `CVE-2020-14882`, `CVE-2018-20062`), including Next.js middleware auth bypass (`x-middleware-subrequest`).  
  内置 13 条免重启热加载的高危 CVE 虚拟补丁（新增 Next.js `CVE-2025-29927` 中间件鉴权绕过防护）。
- Added zero-bypass inert-leaf pruning for large (`>1 KB`) JSON bodies, native GraphQL query compatibility (`user(id: $id)` without weakening real SQLi detection), and coordinated CMS rich-text false-positive optimization (`/wp-admin/`, `/wp-json/`).  
  新增大 JSON（`>1 KB`）零绕过惰性剪枝加速、原生 GraphQL 语法兼容与 CMS 富文本防误报联动优化。
- Added rule MRU compile cache and Go-side `<1 ms` per-site/URI/rule-ID CRS exemptions hardened against path-traversal and multi-encoded bypasses.  
  新增规则 MRU 编译缓存与 Go 侧 `<1 ms` 站点+URI+规则 ID 精准豁免，防止路径穿越与多重编码绕过。
- Added bounded `gzip`/`deflate` request body decompression and `text/plain` JSON inspection.  
  支持受限大小解压缩（`gzip`/`deflate`）与 `text/plain` JSON 载荷检测。

### Performance & Production Reliability / 性能与生产可靠性
- Aligned `systemd` resource limits (`GOMEMLIMIT=512MiB < MemoryHigh=896M < MemoryMax=1G`, `CPUWeight=80`) and added Linux cgroup v2 `GOMAXPROCS` auto-tuning, achieving **`nr_throttled = 0`**, **`memory.events high = 0`**, **84.50%** BlazeHTTP detection (`12.89 ms` avg, `~68 MB` idle RSS), **16,434 QPS** static fast-path (**27,865 QPS** WordPress `?ver=` static bypass), and **4,536 QPS** dynamic API throughput.  
  对齐 cgroup v2 内存与公平 CPU 权重并支持 `GOMAXPROCS` 自适应，压测全程零节流；实现 BlazeHTTP 84.50% 检出 / 12.89 ms 平均耗时 / 待机 ~68 MB、静态直出 16,434 QPS（WordPress `?ver=` 直通 27,865 QPS）与动态全量 4,536 QPS。
- Refactored auto-ban persistence into a coalesced non-blocking async queue with bounded memory and zero hot-path SQLite I/O.  
  重构自动封禁落盘为有界内存合并异步队列，彻底消除热路径 SQLite 阻塞。
- Scoped L3/L4 host firewall linkage (GM Host Firewall & `iptables`/`ip6tables` fallback) strictly to Web TCP ports (`80,443`) so SSH (port 22) and management channels are never locked out.  
  宿主机防火墙联动严格限定 TCP `80,443` Web 端口，永不锁死 SSH 22 端口。
- Added Nginx internal-redirect deduplication (`try_files`/SPA) in `bridge.lua`, true zero-byte HTTP `444` silent TCP drop, Nginx bridge drift detection & 1-click self-healing (7 chaos scenarios verified), zero-downtime binary upgrade auto-restart, and `waf-engine-control` (`start`/`restart`/`stop`).  
  新增 `bridge.lua` 内部重定向去重、零字节 HTTP `444` 静默断连、Nginx 桥接漂移检测与 7 场景混沌自愈、二进制升级无感重启与 `waf-engine-control` 引擎控制指令。
- Hardened dual-stack loopback anti-lockout (`127.0.0.1` and `::1`), Under-Attack control-plane exemption, `nginx -t` auto-rollback, `50 ms` Lua bridge Fail-Open, and high-load auto-degradation.  
  加固双栈回环防自锁、紧急模式控制面豁免、`nginx -t` 预检回滚、50 ms 超时自动 Fail-Open 与高负载自动降级。

### Observability, Security & UI / 可观测性、安全审计与界面
- Added tamper-evident **HMAC-SHA256 audit log chain** (`waf-audit-verify`) with contiguous-prefix retention pruning and 50 atomic configuration snapshots with one-click rollback.  
  新增 HMAC-SHA256 防篡改审计链校验与 50 份原子配置快照一键回滚。
- Added priority-queued security alert webhooks (DingTalk, WeCom, Feishu, Generic HMAC-SHA256) and SSRF-hardened outbound webhook/feed clients.  
  新增高优先级告警队列（钉钉 / 企业微信 / 飞书 / 通用 HMAC-SHA256）与防 SSRF 外部规则订阅。
- Added syntax-highlighted HTTP request inspector, Attack Log Replay (`waf-attack-log-replay`), one-click false-positive whitelisting, deduplicated attack-source map, full native `en-US` / `zh-CN` i18n, and host light/dark theme sync in the GMSSH visual console.  
  新增 HTTP 请求报文语法高亮详情、攻击日志重放验证、一键加白闭环、去重攻击态势地图、完整中英文原生国际化与宿主明暗主题同步。
