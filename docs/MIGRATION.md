# Migration Guide: Moving from ModSecurity, Docker WAFs, or Panel Lua WAFs to GM WAF
# WAF 迁移指南：从 ModSecurity / 容器化反向代理 WAF / 传统面板 Lua WAF 平滑切换至 GM WAF

> Back to [README (English)](../README.md) · [README (简体中文)](../README_ZH.md) · [Docs Index](./README.md)

This guide explains how to migrate existing Linux Nginx sites to **GM WAF** safely with minimal downtime and zero risk of breaking Nginx or locking out SSH.

本指南帮助您将已有 Linux Nginx 站点从 **ModSecurity**、**常见容器化反向代理 WAF（Docker）** 或 **传统 Web 面板内置 Nginx Lua 防火墙** 平滑切换至 **GM WAF**，全程保留回滚路径、不破坏原有站点配置、不锁死 SSH 22 端口。

---

## Before You Migrate: Quick Architecture Comparison / 迁移前架构对比

| Dimension / 维度 | ModSecurity (`libmodsecurity`) | Typical Docker Reverse-Proxy WAFs (常见容器化 WAF) | Panel-Bundled Lua WAF (传统面板内置 WAF) | **GM WAF (Free Community Edition)** |
| :--- | :--- | :--- | :--- | :--- |
| **Deployment / 部署方式** | Nginx C module (`nginx.conf`) | Multi-container Docker reverse-proxy cluster | Panel-coupled Lua plugin | Single Go `systemd` binary + 50-line host Nginx Lua bridge |
| **Idle Memory / 待机内存** | ~300–500 MB | 2–4 GB | ~150–400 MB (plus panel) | **~71 MB RSS** (160 MB full PL1 peak, zero Docker) |
| **BlazeHTTP PL1 Detection / 检出率** | 69.74%\* | Varies by engine/tier | Varies by ruleset | **86.93%** (`9.37–9.38 ms` avg) |
| **Static Assets / 静态资源路径** | Passes through module hooks | Proxied through Docker container | Passes through Nginx Lua | **Bypasses WAF via native `sendfile()`** (`66,551 QPS`) |
| **Public Admin Port / 管理暴露面** | None (CLI config only) | Exposes separate web management port | Exposes panel web port | **Zero public admin ports** (local UDS / GMSSH over SSH) |

*\* ModSecurity (CRS PL1) figure cited from published BlazeHTTP benchmark reports (different hardware/sample count; see [docs/benchmark.md](./benchmark.md)).*

---

## 1. Migrating from ModSecurity / 从 ModSecurity 迁移

1. **Export custom exemptions**: Note any `SecRuleRemoveById` rule IDs and whitelisted URIs from your ModSecurity `crs-setup.conf` / `REQUEST-900-EXCLUSION-RULES-BEFORE-CRS.conf`.
2. **Disable ModSecurity in Nginx** (do not leave two WAF hooks running simultaneously):
   ```nginx
   # Comment out or disable in nginx.conf / vhost files:
   # modsecurity on;
   # modsecurity_rules_file /etc/nginx/modsec/main.conf;
   ```
   Verify with `nginx -t && nginx -s reload`.
3. **Install & enable GM WAF**:
   - Install **Web Firewall (WAF)** / **网站防火墙 WAF** via **[GMSSH](https://gmssh.com)** App Center or standalone `systemd` binary (see [README Section 5](../README.md#5-installation--deployment)).
   - Run `gmwaf waf-nginx-status` to confirm no residual ModSecurity conflict, then run `gmwaf waf-nginx-enable`.
4. **Re-apply CRS rule exemptions**: Because GM WAF supports OWASP CRS v4 rule IDs (`941xxx`, `942xxx`, `932xxx`, etc.), you can recreate the exact `site + URI + crs_rule_id` exemptions in **Policies → Whitelist** (or via `waf-rule-save`)—with `<1 ms` hot reload and zero Nginx restart.
5. **Observe 24h → Switch to Block**: Start in `Observe` mode, confirm zero false positives in Attack Logs, then switch to `Block`.

---

## 2. Migrating from Containerized Reverse-Proxy WAFs (Docker) / 从容器化反向代理 WAF 迁移

Docker-based WAF stacks typically bind public TCP `80/443` inside containers and reverse-proxy to your host Nginx on an internal port (e.g. `127.0.0.1:8080`). Moving to GM WAF removes the extra reverse-proxy hop and reclaims 2–4 GB of RAM:

1. **Record your current allowlists & custom rules** from your existing WAF (IP whitelists, IP blacklists, CC thresholds, and site domains).
2. **Prepare host Nginx**: Confirm your host Nginx vhosts are ready to listen directly on `80/443` (with your existing TLS certificates configured).
3. **Cut over ports (`80/443`)**:
   ```bash
   # Stop your existing Docker WAF containers (keeps data intact for easy rollback)
   cd /path/to/your-docker-waf && docker compose stop

   # Switch host Nginx back to 80/443 and test
   nginx -t && systemctl reload nginx
   ```
4. **Attach GM WAF directly to host Nginx**:
   ```bash
   gmwaf waf-nginx-status
   gmwaf waf-nginx-enable
   gmwaf waf-sites-sync
   ```
5. **Import IP groups & rules**: Add your allowlisted/blocklisted IPs in **Blacklist & Whitelist → IP Groups** (or via `waf-ipgroup-save`).
6. **Verify & reclaim RAM**: Run `gmwaf waf-simulate-attack --json '{"host":"your-domain"}'` (and [docs/testing.md](./testing.md)). Once verified for 24–48 hours, you can remove the stopped Docker containers and reclaim memory/disk.

---

## 3. Migrating from Panel-Bundled Nginx Lua WAFs / 从传统 Web 面板内置 Lua WAF 迁移

> **Important**: Never run two `access_by_lua_file` WAF hooks in the same Nginx instance at the same time—GM WAF's pre-flight scanner (`waf-nginx-status`) automatically detects third-party Lua WAF hooks and warns you before enabling.

1. **Export IP blacklists / whitelists & URI exclusions** from your existing panel's WAF settings.
2. **Disable the existing Nginx Lua WAF hook**:
   - Turn off the third-party WAF plugin switch (or comment out its `include ...waf.conf;` directive in `nginx.conf`).
   - Run `nginx -t && nginx -s reload`.
3. **Verify Nginx Lua module**: Most panel-managed Nginx builds already include `ngx_http_lua_module`, so GM WAF attaches out of the box.
   ```bash
   gmwaf waf-nginx-status   # Confirm Lua module = OK and Conflicts = 0
   gmwaf waf-nginx-enable   # Auto-backup + nginx -t + reload
   gmwaf waf-sites-sync     # Auto-import all existing vhosts
   ```
4. **Upgrade to GMSSH (Optional)**: If you also want to eliminate the exposed web panel port entirely, manage the same Linux server and GM WAF visually over pure SSH with **[极目Linux桌面(GMSSH)](https://gm.cn)** ([github.com/GMSSH/GMSSH](https://github.com/GMSSH/GMSSH)).

---

## 4. Instant Rollback Plan / 随时秒级回退方案

If anything behaves unexpectedly during migration, you can revert in under 5 seconds:

```bash
# 1. Switch WAF globally to Observe mode (zero blocking, keeps logging)
#    or cleanly detach Nginx bridge (auto-runs nginx -t before reload):
gmwaf waf-nginx-disable

# 2. Roll back any WAF policy change to a previous atomic snapshot:
gmwaf waf-snapshot-list
gmwaf waf-snapshot-rollback --json '{"version":1}'
```
