# GM WAF CLI & Automation API Reference / CLI 与自动化 API 手册

> Back to [README (English)](../README.md) · [README (简体中文)](../README_ZH.md) · [Docs Index](./README.md)

GM WAF does not expose any public HTTP management API by default. All **50+ JSON-RPC actions** run over the local `0600` Unix Domain Socket (`run/control.sock`) through the `gmwaf` CLI, making it straightforward to automate from Bash, Python, Ansible, or CI/CD pipelines over SSH.

GM WAF 默认不开放公网管理端口，所有 **50+ 个 JSON-RPC 指令**均通过本机 `0600` 权限的 Unix Domain Socket（`run/control.sock`）由 `gmwaf` 命令调用，可直接集成到 Shell、Python、Ansible 或 CI/CD 流水线中。

---

## 1. Calling Convention & Flags / 调用规范与参数

```bash
gmwaf <action> [--json '<payload>'] [--json-b64 '<base64>'] [--json-stdin] [--json-b64-stdin] [--actor '<operator>']
```

| Flag / 参数 | Description / 说明 |
| :--- | :--- |
| `--json '<json>'` | Inline JSON request payload / 行内 JSON 入参 |
| `--json-b64 '<b64>'` | Base64-encoded JSON payload (avoids shell quoting issues) / Base64 编码 JSON 入参 |
| `--json-stdin` | Read raw JSON payload from `stdin` (max 4 MiB) / 从标准输入读取 JSON（推荐脚本调用） |
| `--json-b64-stdin` | Read Base64-encoded JSON payload from `stdin` (max 6 MiB) / 从标准输入读取 Base64 JSON |
| `--actor '<name>'` | Operator identity written into the HMAC-SHA256 audit log (fallback: `GMWAF_ACTOR` → `GM_USER` → `gm-cli`) |

### Standard Response Envelope / 统一返回格式

```json
{
  "code": 0,
  "msg": "ok",
  "data": { ... }
}
```

- `code == 0`: success (`exit 0`).
- `code != 0`: error message in `msg` (`exit 1`).

---

## 2. Full Action Index (50+ Actions) / 全量指令索引

### 2.1 Daemon, Health & Nginx Bridge / 运行、体检与 Nginx 桥接

| Action / 指令 | Payload Example / 请求参数示例 | Description / 说明 |
| :--- | :--- | :--- |
| `daemon` | — | Run the foreground WAF engine daemon (managed by `systemd`) / 启动常驻守护进程 |
| `systemd-unit` | — | Print ready-to-use `gmwaf.service` unit file / 输出 `systemd` 单元配置 |
| `version` / `ping` | — | Print `gmwaf` version or daemon liveness / 查询版本号与连通性 |
| `waf-health-check` | — | Check daemon, SQLite, sockets, GeoIP & bridge health / 综合健康体检 |
| `waf-overview` | — | Real-time QPS, today's requests/blocks, top hosts & attack types / 安全概览统计 |
| `waf-bootstrap` | — | Fetch overview + sites + policy + rules + IP groups + advisories in one call / 一次性拉取全量状态 |
| `waf-nginx-status` | — | Check Nginx binary, `ngx_http_lua_module`, conflict scan & bridge status / 检测 Nginx 桥接状态 |
| `waf-nginx-enable` | `{"force_conflict":false}` | Auto-backup Nginx, install `bridge.lua`, run `nginx -t` & reload / 一键启用 Nginx 桥接 |
| `waf-nginx-disable` | — | Cleanly detach `bridge.lua` from Nginx (`nginx -t` verified) / 一键卸载 Nginx 桥接 |
| `waf-engine-control` | `{"action":"restart"}` | Start, restart, or stop the `gmwaf` daemon (`start` / `restart` / `stop`) / 启停或重启引擎守护进程 |
| `waf-nginx-scan-sites` | — | Scan host Nginx vhosts without modifying WAF config / 扫描宿主机 Nginx 站点 |
| `waf-sites-sync` | — | Sync discovered Nginx vhosts into GM WAF site list / 同步宿主机站点到防护列表 |

### 2.2 Sites & Policies / 站点与防护策略

| Action / 指令 | Payload Example / 请求参数示例 | Description / 说明 |
| :--- | :--- | :--- |
| `waf-site-list` | — | List all protected sites / 查询防护站点列表 |
| `waf-site-save` | `{"name":"Shop","domains":["example.com"],"mode":"block","enabled":true}` | Create or update a protected site / 新增或修改站点策略 |
| `waf-site-delete` | `{"id":"site-id"}` | Remove a site entry / 删除站点 |
| `waf-site-reset` | `{"id":"site-id"}` | Reset per-site overrides back to global defaults / 重置单站覆盖策略 |
| `waf-policy-get` | — | Get global policy (secrets masked) / 获取全局策略 |
| `waf-policy-save` | `{"mode":"block","paranoia_level":1,...}` | Save global policy (hot-reloads in `<1 ms`, auto-creates snapshot) / 保存全局策略 |
| `waf-under-attack-toggle` | `{"enabled":true}` | Toggle global 5-second JS Under-Attack emergency shield / 一键开关紧急 5 秒盾 |
| `waf-waiting-room-status` | — | Inspect active waiting-room queue count / 查看排队等待室状态 |
| `waf-waiting-room-clear` | — | Clear waiting-room tokens / 清空等待室队列 |

### 2.3 Custom Rules, Virtual Patches, IP Groups & Feeds / 规则、虚拟补丁、IP 组与订阅

| Action / 指令 | Payload Example / 请求参数示例 | Description / 说明 |
| :--- | :--- | :--- |
| `waf-rule-list` | — | List custom access control & CRS exemption rules / 查询自定义规则与豁免 |
| `waf-rule-save` | `{"name":"Allow Webhook","type":"whitelist","priority":10,"enabled":true,"match_field":"uri","match_op":"prefix","match_value":"/webhook/"}` | Save custom rule (supports grouped AND/OR conditions) / 保存自定义规则 |
| `waf-rule-delete` | `{"id":"rule-id"}` | Delete a custom rule / 删除自定义规则 |
| `waf-vpatch-list` | — | List built-in & custom CVE virtual patches / 查看 CVE 虚拟补丁 |
| `waf-vpatch-save` | `{"id":"...","cve_id":"CVE-2024-4577","enabled":true,...}` | Create or toggle a virtual patch / 新增或启停虚拟补丁 |
| `waf-vpatch-delete` | `{"id":"vpatch-id"}` | Delete a custom virtual patch / 删除自定义虚拟补丁 |
| `waf-ipgroup-list` | — | List reusable IP/CIDR groups / 查询 IP 组 |
| `waf-ipgroup-save` | `{"name":"Office","entries":["203.0.113.10","198.51.100.0/24"]}` | Create or update an IP/CIDR group / 保存 IP 组 |
| `waf-ipgroup-delete` | `{"id":"group-id"}` | Delete an IP group / 删除 IP 组 |
| `waf-geo-regions` | — | List available GeoIP regions & `ip.dat` load status / 查询可用地理区域与库状态 |
| `waf-rules-export` | — | Export rules/IP groups/virtual patches as portable JSON bundle / 导出规则包 |
| `waf-rules-import` | `{"mode":"merge","bundle":{...}}` | Import rules JSON bundle (`merge` or `replace`) / 导入规则包 |
| `waf-feed-save` / `waf-feed-delete` / `waf-feed-sync` | `{"id":"feed-id"}` | Manage & trigger SSRF-hardened external threat/rule feeds / 管理与同步外部规则订阅 |

### 2.4 IP Banning & Web-Port Host Firewall Linkage / 封禁与宿主机防火墙联动

| Action / 指令 | Payload Example / 请求参数示例 | Description / 说明 |
| :--- | :--- | :--- |
| `waf-autoban-list` | — | List currently auto-banned IPs and TTLs / 查看自动封禁列表 |
| `waf-autoban-unban` | `{"ip":"203.0.113.42"}` | Unban an IP from WAF auto-ban memory / 解封自动封禁 IP |
| `waf-host-ban-ip` | `{"ip":"203.0.113.42","note":"scanner"}` | Ban IP on host firewall (TCP `80,443` only, never SSH 22) / 宿主机端口级封禁 |
| `waf-host-unban-ip` | `{"ip":"203.0.113.42"}` | Remove IP from host firewall Web-port blocklist / 解除宿主机封禁 |
| `waf-ip-unban` | `{"ip":"203.0.113.42"}` | Unban IP across WAF auto-ban + host firewall in one call / 一键全量解封 IP |

### 2.5 Attack Logs, Replay, Advisories, Alerts & Audit / 日志、重放、告警与防篡改审计

| Action / 指令 | Payload Example / 请求参数示例 | Description / 说明 |
| :--- | :--- | :--- |
| `waf-attack-log-list` | `{"host":"example.com","category":"sqli","page":1,"page_size":20}` | Query attack logs (filter by `host`, `client_ip`, `category`, `action`, `keyword`, `since`, `until`) / 条件查询攻击日志 |
| `waf-attack-log-detail` | `{"id":"log-id"}` | Retrieve full HTTP headers/body & matched rule trace / 查询单条攻击详情 |
| `waf-attack-log-whitelist` | `{"id":"log-id","mode":"crs"}` | 1-click false-positive exemption (`mode`: `"crs"`, `"uri"`, or `"ip"`) / 一键误报加白 |
| `waf-attack-log-replay` | `{"id":"log-id"}` | Dry-run replay a logged request against current rules / 重放验证当前策略是否放行 |
| `waf-simulate-attack` | `{"host":"example.com"}` | Run built-in dry-run attack self-test without hitting upstreams / 模拟自检 |
| `waf-alert-test` | `{"enabled":true,"webhook_type":"generic","webhook_url":"https://..."}` | Send a test alert webhook (`dingtalk` / `wecom` / `feishu` / `generic`) / 发送测试告警 |
| `waf-snapshot-list` | — | List up to 50 atomic configuration snapshots / 查询配置快照 |
| `waf-snapshot-rollback` | `{"version":12}` | Roll back config atomically to snapshot `version` / 一键回滚至指定快照 |
| `waf-audit-log-list` | `{"page":1,"page_size":20,"keyword":""}` | Query operator audit trail / 查询运维审计日志 |
| `waf-audit-verify` | — | Verify entire **HMAC-SHA256** audit log hash chain integrity / 校验审计链防篡改完整性 |
| `waf-advisories` / `waf-advisory-apply` / `waf-advisory-dismiss` | `{"id":"adv-id"}` | Inspect, apply, or dismiss tuning advisories / 查看、应用或忽略调优建议 |

---

## 3. Automation Examples / 自动化脚本示例

### Bash: Inspect Recent SQLi Logs & Export Rules Backup

```bash
# Query latest 10 SQLi attack logs
gmwaf waf-attack-log-list --json '{"category":"sqli","page":1,"page_size":10}'

# Export all custom rules, IP groups & virtual patches to a dated JSON backup
gmwaf waf-rules-export > "gmwaf-rules-$(date +%F).json"

# Verify HMAC audit chain in a nightly cron job
gmwaf waf-audit-verify --actor "nightly-cron"
```

### Python: Reusable Helper (`gmwaf_client.py`)

```python
#!/usr/bin/env python3
"""Minimal Python wrapper for GM WAF local JSON-RPC CLI (zero dependencies)."""
import json
import subprocess
from typing import Any, Dict, Optional


def gmwaf(action: str, payload: Optional[Dict[str, Any]] = None, actor: str = "automation") -> Any:
    cmd = ["gmwaf", action, "--actor", actor]
    stdin_bytes = None
    if payload is not None:
        cmd.append("--json-stdin")
        stdin_bytes = json.dumps(payload).encode("utf-8")

    proc = subprocess.run(cmd, input=stdin_bytes, capture_output=True, check=False)
    resp = json.loads(proc.stdout.decode("utf-8"))
    if resp.get("code") != 0:
        raise RuntimeError(f"gmwaf {action} failed: {resp.get('msg')}")
    return resp.get("data")


if __name__ == "__main__":
    # 1. Check real-time overview
    overview = gmwaf("waf-overview")
    print("Today requests:", overview.get("today_requests"), "blocked:", overview.get("today_blocked"))

    # 2. Ban an abusive IP on Web ports (TCP 80,443 only; SSH 22 untouched)
    # gmwaf("waf-host-ban-ip", {"ip": "203.0.113.99", "note": "automated scanner"})

    # 3. Verify tamper-evident HMAC audit chain
    audit = gmwaf("waf-audit-verify")
    print("Audit chain valid:", audit.get("valid"), "checked:", audit.get("checked"))
```
