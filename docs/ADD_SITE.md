# Site Onboarding & Nginx Bridge Guide / 站点接入与防护配置教程

> Back to [README (English)](../README.md) · [README (简体中文)](../README_ZH.md) · [Docs Index](./README.md)

This guide walks through attaching GM WAF to your existing host Nginx sites—including **zero-downtime rollout**, **CDN / reverse-proxy real client IP extraction**, **per-site protection overrides**, and **1-click false-positive whitelisting**.

本教程介绍如何将现有宿主机 Nginx 站点零停机接入 GM WAF，涵盖**站点自动发现、观察模式灰度上线、CDN/反代真实 IP 配置、单站独立策略与误报一键加白**。

---

## Step 1 — Pre-Flight Check & Enable Nginx Bridge / 环境体检与开启桥接

GM WAF attaches to your existing host Nginx via a 50-line Lua cosocket bridge (`bridge.lua`) and never replaces your existing vhost configs.

### Via GMSSH Visual Console / 极目Linux桌面(GMSSH) 界面操作
1. Open **Web Firewall (WAF)** / **网站防火墙 WAF** inside **[GMSSH](https://gmssh.com)** / **[极目Linux桌面(GMSSH)](https://gm.cn)**.
2. Go to **Settings → Nginx Bridge** and click **Run Health Check** (verifies `ngx_http_lua_module` and checks for third-party WAF hook conflicts).
3. Click **Enable Protection**. GM WAF automatically backs up Nginx config, writes the include snippet, runs `nginx -t`, and reloads Nginx only if validation succeeds.

### Via Standalone CLI / 独立命令行操作
```bash
# 1. Check Nginx binary, Lua module & conflict scan
gmwaf waf-nginx-status

# 2. Enable bridge (auto-backup + nginx -t validation + auto-rollback on error)
gmwaf waf-nginx-enable
```

> **Note**: If your Nginx was compiled without `ngx_http_lua_module`, GM WAF detects it immediately without modifying any config. Switch to OpenResty or an Nginx build with Lua module (e.g., `libnginx-mod-http-lua` on Debian/Ubuntu) and re-run `waf-nginx-status`.

---

## Step 2 — Discover & Sync Protected Sites / 自动扫描并同步网站

GM WAF automatically parses host Nginx `server_name` blocks and detects common web stacks (`wordpress`, `discuz`, `laravel`, `thinkphp`, `typecho`, `php`, `proxy`).

- **Visual Console**: Open **Protected Sites (防护站点)** → click **Sync Sites (同步站点)**.
- **CLI**:
  ```bash
  # Preview discovered Nginx vhosts
  gmwaf waf-nginx-scan-sites

  # Sync discovered sites into GM WAF
  gmwaf waf-sites-sync
  ```

### Adding a Site Manually via CLI / 手动添加或修改站点
```bash
gmwaf waf-site-save --json '{
  "name": "Production API",
  "domains": ["api.example.com"],
  "listen_ports": [80, 443],
  "mode": "observe",
  "enabled": true,
  "remark": "Initial 24h observation rollout"
}'
```

---

## Step 3 — Recommended Zero-Risk Production Rollout / 推荐的零风险生产灰度流程

1. **Start in `Observe` mode (`观察模式`)** for the first 24 hours on high-traffic production sites—GM WAF inspects every dynamic request and records alerts in Attack Logs without blocking users.
2. **Review Attack Logs**: Look for any legitimate business endpoints (e.g., rich-text CMS editors, WordPress `/wp-admin/`, GraphQL, or webhook callbacks) that triggered a CRS rule.
3. **1-Click Whitelist False Positives**: Open the log entry → inspect the highlighted payload → click **1-Click Whitelist** (`mode: "crs"` creates a narrow `site + URI + rule_id` exemption that hot-reloads in `<1 ms`), then click **Replay** to confirm it passes.
4. **Switch to `Block` mode (`拦截模式`)**: Either globally or per site in **Protected Sites**.

---

## Step 4 — Behind Cloudflare / CDN / Reverse Proxy (Real Client IP) / 套 CDN 或反代的真实 IP 配置

If your Nginx sits behind Cloudflare, Aliyun CDN, Tencent EdgeOne, AWS ALB, or another reverse proxy, configure **Trusted Proxies** so GM WAF extracts the real visitor IP instead of the CDN node IP (preventing accidental CC bans on CDN edge nodes):

1. Open **Settings → Client IP Extraction (真实 IP 提取)**.
2. Select the real-IP header (e.g. `CF-Connecting-IP` for Cloudflare, or `X-Forwarded-For` / `X-Real-IP`).
3. Add your CDN / load balancer CIDR ranges to **Trusted Proxy CIDRs** (required—GM WAF only trusts forwarded headers when the TCP peer matches a trusted proxy CIDR, preventing IP spoofing).
4. Save policy (hot-reloads in `<1 ms`).

---

## Step 5 — Optional Per-Site Protections / 单站进阶防护

Each site supports independent overrides without affecting other sites on the same server:
- **Per-Site Mode**: `Block` / `Observe` / `Off` / `Inherit Global`.
- **Per-Site CC Thresholds**: Custom `cc_window_sec` and `cc_max_requests` (e.g., stricter limits on `/login`, relaxed limits on high-QPS APIs).
- **Site Access Password Gate (`访问密码门`)**: Put staging environments, admin dashboards, or internal tools behind a built-in WAF password wall without changing application code.
- **Emergency 5-Second JS Shield (`紧急防护`)**: Toggle globally in one click during active Layer-7 DDoS / CC floods (`gmwaf waf-under-attack-toggle --json '{"enabled":true}'`).

---

## Step 6 — Verify Site Protection / 验证站点防护生效

Run the built-in dry-run simulator or the 10-category `curl` smoke script against your onboarded domain:

```bash
# Built-in dry-run self-check (does not hit upstream backend)
gmwaf waf-simulate-attack --json '{"host":"example.com"}'

# Live HTTP probe (replace Host with your domain; expect 403)
curl -i -H "Host: example.com" \
  "http://127.0.0.1/?id=1'%20UNION%20SELECT%201,2,3--"
```

For full 5-step verification and BlazeHTTP testing, see **[docs/testing.md](./testing.md)**.
