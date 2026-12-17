# GM WAF Protection Matrix (17 Categories) / 防护能力矩阵（17 类）

> Complete reference for the summary in [README (English)](../README.md) · [README (简体中文)](../README_ZH.md) · [Docs Index](./README.md)  
> Every category can be independently set to `Block` (`拦截`), `Observe` (`观察`), or `Off` (`关闭`), globally or per site.

| ID | Category / 防护分类 | Detection Layer / 检测层 | Default / 默认 | Coverage / 核心拦截范围 |
| :--- | :--- | :--- | :---: | :--- |
| `sqli` | **SQL Injection** / SQL 注入 | OWASP CRS `942xxx` + Go Semantic | `Block` | Boolean, UNION, error, stacked, time-based SQLi; NoSQL/MongoDB injection |
| `xss` | **Cross-Site Scripting** / XSS 跨站脚本 | OWASP CRS `941xxx` + Go Semantic | `Block` | `<script>` tags, event handlers, `javascript:` URIs, DOM & HTML attribute injection |
| `file_upload` | **File Upload** / 文件上传防护 | Go Semantic | `Block` | Dangerous executable suffixes (`.php`, `.jsp`, `.asp`, `.aspx`, `.htaccess`), double extensions, WebShell uploads (normal business files pass) |
| `ssrf` | **SSRF** / SSRF 内网探测 | Go Semantic | `Block` | Cloud IMDS (`169.254.169.254`, `100.100.100.200`, `fd00:ec2::254`, `metadata.google.internal`), octal/hex/IPv6 bypasses, `gopher://`, `dict://`, `file://` |
| `lfi` | **Path Traversal & LFI** / 路径穿越与文件包含 | OWASP CRS `930–931xxx` + Go Semantic | `Block` | `../` traversal, single/multi URL-encoded traversal, sensitive file reads (`/etc/passwd`, `.env`, `.git`), RFI |
| `rce` | **Command Injection** / 命令注入与 RCE | OWASP CRS `932xxx` + Go Semantic | `Block` | OS shell metacharacters, command substitution, reverse shells, Unix/Windows RCE payloads |
| `php` | **PHP Injection** / PHP 注入与反序列化 | OWASP CRS `933xxx` + Go Semantic | `Block` | PHP code execution, object deserialization (`O:n:"Class"`), `phar://`, `php://filter` |
| `java` | **Java Code Injection** / Java 代码注入 | OWASP CRS `944xxx` + Go Semantic | `Block` | OGNL, JSP EL, SpEL, Java `ScriptEngine`, BCEL bytecode injection |
| `java_deser` | **Java Deserialization** / Java 反序列化 | Go Semantic | `Block` | Fastjson `@type`, Log4j2 JNDI, Jackson, Shiro, JDBC/H2, SnakeYAML, XMLDecoder, Hessian, XStream |
| `ssti` | **Template Injection** / 模板注入 (SSTI) | Go Semantic | `Block` | Jinja2, Twig, Smarty, FreeMarker, Velocity, Thymeleaf server-side template injection |
| `xxe` | **XXE** / XML 外部实体注入 | Go Semantic | `Block` | Malicious `<!DOCTYPE` / `<!ENTITY`, parameter entity exfiltration, XInclude file reads |
| `asp_dotnet` | **ASP / ASP.NET** / ASP.NET 注入 | Go Semantic | `Block` | ASP VBScript/JScript injection, ASP.NET C# execution, `__VIEWSTATE` deserialization probes |
| `app` | **Node.js & Web Components** / Node.js 与组件漏洞 | OWASP CRS `934xxx` + Go Semantic | `Block` | Node.js `child_process` / `vm` escapes, prototype pollution (`__proto__`, `constructor.prototype`) |
| `cve` | **CVE Virtual Patches** / CVE 虚拟补丁 | Hot-Reload Patch Engine | `Block` | 13 built-in critical CVE virtual patches (incl. Next.js `CVE-2025-29927`) — see [cve-patches.md](./cve-patches.md) |
| `scanner` | **Scanners & Bots** / 扫描器与恶意爬虫 | OWASP CRS `913xxx` | `Block` | Automated vulnerability scanners (`sqlmap`, `nikto`, `acunetix`, `nuclei`, etc.) |
| `session` | **Session & Cookie** / Cookie 与会话安全 | OWASP CRS `943xxx` | `Observe` | Session fixation and anomalous cookie injection |
| `protocol` | **HTTP Protocol** / HTTP 协议规范校验 | OWASP CRS `920–921xxx` | `Observe` | Malformed HTTP headers, request smuggling indicators, invalid encodings (default `Observe` to minimize false positives) |
