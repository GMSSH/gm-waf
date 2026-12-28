# GM WAF Extended FAQ & Troubleshooting / 常见问题与生产排错手册

> Back to [README (English)](../README.md) · [README (简体中文)](../README_ZH.md) · [Docs Index](./README.md)

---

## 1. Licensing, Distribution & Privacy / 授权、分发与隐私

### Q1: What features are included in the Free Community Edition? / 免费社区版包含哪些能力？
All core features in `v0.4.0` are included free for both personal and commercial websites: 17 detection categories (OWASP CRS v4 compatible + Go semantic engine), 13 built-in CVE virtual patches (including Next.js `CVE-2025-29927`), LLM inference gateway smart advisory & 1-click anti-FP, CC rate limiting / 5-second JS challenge / waiting room, custom grouped AND/OR rules, IP blocklist & allowlist feeds (Bearer + ETag `304`), site access password gate, alert webhooks (DingTalk / WeCom / Feishu / Generic HMAC), tamper-evident HMAC-SHA256 audit chain, 50 atomic config snapshots, and web-port-scoped host firewall linkage.

### Q2: Does GM WAF require cloud login or send telemetry? / 需要注册云账号或上报数据吗？
No. GM WAF runs 100% locally on your Linux host with zero mandatory cloud login, zero license-server phone-home, and zero analytics telemetry. External HTTP requests are made **only** when you explicitly configure an outbound alert webhook or an external rule feed.

### Q3: Where are third-party open-source attributions listed? / 第三方开源组件许可在哪里查看？
All open-source third-party libraries (Apache-2.0, MIT, BSD-3-Clause, ISC) and their upstream links are documented in **[THIRD-PARTY-NOTICES.md](../THIRD-PARTY-NOTICES.md)**; the binary license is in **[LICENSE-COMMUNITY.md](../LICENSE-COMMUNITY.md)**.

---

## 2. Installation & Nginx Compatibility / 安装与 Nginx 兼容

### Q4: `waf-nginx-status` says `ngx_http_lua_module` is missing. What should I do? / 提示缺少 `ngx_http_lua_module` 怎么办？
GM WAF's 50-line bridge uses `access_by_lua_file` so static traffic stays on native Nginx `sendfile()`. If your system Nginx lacks the Lua module:
- **Debian / Ubuntu**: Install `libnginx-mod-http-lua` (`apt install libnginx-mod-http-lua`) or switch to OpenResty.
- **RHEL / AlmaLinux / Rocky / CentOS**: Use OpenResty (`openresty`), or install Nginx via **[GMSSH](https://gmssh.com)** / **[极目Linux桌面(GMSSH)](https://gm.cn)** App Center (which ships with Lua enabled).
- Re-run `gmwaf waf-nginx-status` to confirm `Lua module = OK`.

### Q5: Can GM WAF coexist with OpenResty, panel-managed Nginx, or existing reverse proxies? / 支持 OpenResty 或已有 Nginx 吗？
Yes. GM WAF automatically discovers OpenResty and standard Nginx binaries and attaches via an `include` snippet. However, **do not enable two Lua WAF hooks simultaneously** in the same Nginx instance. Disable any existing Nginx WAF hook first—see **[docs/MIGRATION.md](./MIGRATION.md)**.

### Q6: Can I run GM WAF standalone without installing GMSSH? / 不安装极目Linux桌面(GMSSH) 能独立使用吗？
Yes. The `gmwaf` binary runs standalone as a `systemd` service (`gmwaf.service`) with **50+ JSON-RPC CLI commands** (see **[docs/CLI_API.md](./CLI_API.md)**). Pairing it with **[GMSSH](https://gmssh.com)** / **[极目Linux桌面(GMSSH)](https://gm.cn)** adds the zero-login visual dashboard, 2D/3D attack map, syntax-highlighted log replay, and 1-click App Center deployment.

### Q7: How do I cleanly disable or uninstall GM WAF? / 如何无损停用或卸载？
```bash
# 1. Cleanly detach Nginx bridge (auto-validates with nginx -t before reload)
gmwaf waf-nginx-disable

# 2. Stop and disable systemd daemon
systemctl disable --now gmwaf.service
rm -f /etc/systemd/system/gmwaf.service && systemctl daemon-reload
```
Your existing Nginx site configs remain intact.

---

## 3. Performance, Stability & Safety / 性能、稳定性与防自锁

### Q8: What happens if `gmwaf` crashes, restarts, or CPU spikes? / 守护进程重启或高负载会导致网站打不开吗？
No. `bridge.lua` enforces a strict **`50 ms` timeout** over local `run/inspect.sock` and automatically **fails open** (`return` to Nginx normal processing) if the daemon is unavailable or busy. In addition, `gmwaf` uses `CPUWeight=80`, `GOMEMLIMIT=512MiB < MemoryHigh=896M < MemoryMax=1G`, and automatic high-load degradation.

### Q9: Why do WordPress `?ver=x.y` assets stay fast? / 为什么 WordPress 静态资源带 `?ver=` 依然极快？
`bridge.lua` recognizes clean version-only query strings (such as `?ver=7.2` on `.js`/`.css`) and lets Nginx serve them directly (`65,210 QPS` in `httpbench` on 4 KB JS). If any attacker appends suspicious characters or payloads to `?ver=`, the request is immediately routed to deep inspection and blocked (`403`).

### Q10: Can host firewall linkage accidentally lock me out of SSH (port 22)? / 宿主机防火墙联动会误封我自己的 SSH 22 端口吗？
No. Two hard guardrails prevent lockout:
1. Dual-stack loopback (`127.0.0.1` and `::1`) is permanently exempt from all blocking rules.
2. L3/L4 host firewall linkage (`waf-host-ban-ip` and auto-ban sync) **only blocks Web TCP ports (`80,443`)**, never SSH (`22`) or management ports.

---

## 4. Production Tuning & Troubleshooting / 生产调优与排错

### Q11: My site is behind Cloudflare / CDN and all logs show CDN IPs. How do I fix it? / 套了 CDN 后日志全是节点 IP 怎么办？
Configure **Settings → Client IP Extraction**: choose `CF-Connecting-IP` (or `X-Forwarded-For` / `X-Real-IP`) and enter your CDN's official CIDR ranges into **Trusted Proxy CIDRs**. GM WAF deliberately ignores spoofed forwarded headers unless the direct TCP peer matches a trusted proxy CIDR.

### Q12: How do I handle false positives on WordPress admin, GraphQL, rich-text editors, or REST APIs? / WordPress 后台、GraphQL、富文本编辑器或 API 遇到误报怎么处理？
- **Built-in Optimizations**: GM WAF includes native GraphQL syntax compatibility (`{ user(id: $id) { ... } }` passes while real SQLi `user()` still blocks) and a **CMS / Rich-Text False-Positive Fix** toggle that coordinates `/wp-admin/` & `/wp-json/` rich-text `content` fields without weakening query/header SQLi checks.
- **Surgical 1-Click Exemption**: Open **Attack Logs** → inspect the highlighted parameter → click **1-Click Whitelist** (or run `gmwaf waf-attack-log-whitelist --json '{"id":"<log-id>","mode":"crs"}'`). This adds a narrow **`site + URI + rule_id`** exemption (`<1 ms` hot reload), then click **Replay** (`waf-attack-log-replay`) to confirm it passes.

### Q13: Should I use PL1 Balanced or PL2 Strict in production? / 生产环境选 PL1 均衡还是 PL2 严格？
- **PL1 Balanced (Recommended Default)**: `86.93%` BlazeHTTP detection (`572/658`) with `0.69%` false positives (`99.07%` overall accuracy, `9.37–9.38 ms` avg). Ideal for general websites, CMS, e-commerce, and public APIs.
- **PL2 Strict**: `94.68%` detection (`623/658`, `16.40 ms` avg) with `32.73%` false positives on generic traffic. Best reserved for high-sensitivity internal/financial APIs with explicit allowlists.

### Q14: How do I enable offline GeoIP region blocking (`ip.dat`)? / 如何启用离线地区封禁（`ip.dat`）？
GM WAF does not bundle proprietary GeoIP databases. Place your licensed `ip.dat` at `/opt/gm/waf/ip.dat` (or set `GMWAF_IP_DAT=/path/to/ip.dat` in `gmwaf.service`), restart `gmwaf`, and verify with `gmwaf waf-geo-regions` (`"ip_db_loaded": true`).

### Q15: How do I back up and roll back WAF configuration? / 如何备份与回滚配置？
Every policy/rule change automatically records an atomic snapshot (up to **50 versions**):
```bash
# List atomic snapshots
gmwaf waf-snapshot-list

# Roll back to snapshot version 5
gmwaf waf-snapshot-rollback --json '{"version":5}'

# Export portable JSON rules bundle
gmwaf waf-rules-export > waf-backup.json
```

### Q16: How do I check if the audit log was tampered with? / 如何验证审计日志未被篡改？
Run `gmwaf waf-audit-verify`. It recomputes the entire **HMAC-SHA256** hash chain across stored audit records and immediately reports any broken link or altered entry.
