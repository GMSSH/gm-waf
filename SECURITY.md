# Security Policy / 安全漏洞反馈政策

## Supported Versions / 支持版本

| Version | Status | Security Fixes |
| :--- | :---: | :---: |
| `v0.3.x` | Active / 当前维护 | Supported / 提供安全修复 |
| `< v0.3.0` | End of Life / 已停止维护 | Upgrade to latest `v0.3.x` / 请升级至最新 `v0.3.x` |

---

## Reporting a Vulnerability / 漏洞私密上报方式

**Please do NOT report security vulnerabilities, WAF bypasses, or privilege escalation issues in public GitHub Issues.**  
**请勿在公开 GitHub Issues 中直接披露安全漏洞、WAF 绕过手法或提权问题。**

Use GitHub's private reporting channel instead:
- **GitHub Security Advisories (Recommended / 推荐)**: https://github.com/GMSSH/gm-waf/security/advisories/new

### What to Include / 上报请尽量附带
1. **GM WAF version & architecture**: output of `gmwaf version` and `uname -a`.
2. **Environment**: Nginx version (`nginx -V 2>&1 | head -n 5`), deployment mode (GMSSH App Center vs. standalone `systemd`).
3. **Minimal reproduction**: sanitized HTTP request / `curl` command, active policy level (`PL1` / `PL2`), and expected vs. actual behavior.
4. **Impact assessment**: e.g., detection bypass, false-open trigger, denial of service, or local privilege boundary issue.

### Response Commitments / 响应承诺
- **Acknowledgment / 确认收到**: within **48 hours** (business days).
- **Triage & severity assessment / 复现与定级**: within **5 business days**.
- **Patch & disclosure / 修复与致谢**: we coordinate patch release first and credit reporters in release notes (unless anonymity is requested).

---

## Security Boundaries & Out-of-Scope Notes / 安全边界说明

- **Fail-Open by Design**: Dynamic inspection intentionally fails open after `50 ms` (or during extreme host overload) to protect production site availability. Triggering Fail-Open via local host resource exhaustion is expected behavior unless caused by a single unauthenticated low-bandwidth request (algorithmic DoS).
- **Local Control Plane**: `run/control.sock` (`0600`) assumes root/trusted local operator access; issues requiring pre-existing root shell access are out of scope.
- **False Positives**: Regular business false positives are **not** security vulnerabilities—please submit them using the **False Positive Report** template under [GitHub Issues](https://github.com/GMSSH/gm-waf/issues/new/choose).
