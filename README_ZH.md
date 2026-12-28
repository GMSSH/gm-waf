<div align="center">

# GM WAF —— 面向宿主机 Nginx 的免费 Web 应用防火墙（WAF）

<p align="center"><a href="#9-许可声明与安全反馈"><img src="https://img.shields.io/badge/版本定位-免费社区版-10b981.svg" alt="免费社区版" height="20" align="absmiddle"></a> <a href="#3-性能实测blazehttp-33877-样本基准"><img src="https://img.shields.io/badge/检出率-86.93%25-6366f1.svg" alt="BlazeHTTP 检出率 86.93%" height="20" align="absmiddle"></a> <a href="#3-性能实测blazehttp-33877-样本基准"><img src="https://img.shields.io/badge/平均耗时-9.37%20ms-0ea5e9.svg" alt="平均耗时 9.37 ms" height="20" align="absmiddle"></a> <a href="#3-性能实测blazehttp-33877-样本基准"><img src="https://img.shields.io/badge/压测峰值-160%20MB-14b8a6.svg" alt="压测峰值 160 MB" height="20" align="absmiddle"></a> <a href="#5-安装部署极目linux桌面gmssh-应用中心--独立二进制"><img src="https://img.shields.io/badge/Docker-无需依赖-3b82f6.svg" alt="无需 Docker" height="20" align="absmiddle"></a> <a href="./CHANGELOG.md"><img src="https://img.shields.io/badge/版本-v0.4.0%20(2026--12--28)-334155.svg" alt="版本 v0.4.0" height="20" align="absmiddle"></a></p>

<p align="center"><a href="./README.md">English</a> · <strong>简体中文</strong></p>

</div>

**GM WAF（命令 `gmwaf`）是面向已有 Nginx 的 Linux 服务器的免费 Web 应用防火墙（WAF）。** 它融合 **兼容 OWASP CRS v4 规范的规则引擎** 与纯 Go 语义分析引擎，检测 SQL 注入、XSS、恶意文件上传、SSRF、路径穿越、命令注入、反序列化、SSTI、XXE 等攻击。无需 Docker、不开放公网管理端口，静态资源由宿主机 Nginx 原生 `sendfile()` 直出，动态请求 50 ms 超时自动 Fail-Open。

> **发布模式**：**免费社区版**（当前全量核心防护功能面向个人与商业站点免费使用，采用预编译二进制分发）。本 GitHub 仓库用于发布官方文档、架构图、可复现的 BlazeHTTP 评测报告、预编译 Releases 与社区问题反馈。
>
> **官方入口**：[极目Linux桌面(GMSSH) 官网](https://gm.cn) · [GMSSH 主仓库](https://github.com/GMSSH/GMSSH) · [官方文档](https://doc.gm.cn/zh/guide/features-waf) · [文档索引](./docs/README.md) · [CLI 与 API](./docs/CLI_API.md) · [迁移指南](./docs/MIGRATION.md) · [更新日志](./CHANGELOG.md) · [Releases](https://github.com/GMSSH/gm-waf/releases) · [安全反馈](./SECURITY.md) · *最近更新：2026-12-28*

| 关键事实 | 说明 |
| :--- | :--- |
| **版本与授权** | **免费社区版**（当前全量核心功能免费使用，个人/商业通用） |
| **部署形态** | 预编译纯 Go 单二进制（`systemd`），附着宿主机 Nginx，**无需 Docker** |
| **BlazeHTTP v0.3.0（33,877 样本）** | **检出率 86.93%**（`572/658`）· **误报率 0.69%**（`229/33,219`）· **准确率 99.07%** · **平均 9.37–9.38 ms**（PL1, `-c 10`, 两轮实测） |
| **内存占用** | **待机 ~71 MB RSS**（33,877 全样本 PL1 压测峰值 **159.5–164.4 MB**，较 `v0.3.0` 直降 **54–57%**） |
| **测试口径** | `2026-12-28` · 8 vCPU / 7.8 GiB · Ubuntu 6.8 · `gmwaf v0.4.0` · [完整评测](./docs/benchmark.md) |

---

## 1. 什么是 GM WAF

**GM WAF** 是一款自托管 Web 应用防火墙，服务于在 Linux 宿主机上运行 Nginx 的个人站长、企业运维与开发者团队，同时作为原生免登录应用（**网站防火墙 WAF**）内置于 **[极目Linux桌面(GMSSH)](https://gm.cn)**（[github.com/GMSSH/GMSSH](https://github.com/GMSSH/GMSSH)）。

相比 **ModSecurity**（CRS PL1 误报率偏高、纯手工维护规则）以及 **常见容器化反向代理 WAF**（强依赖 Docker、常驻 2–4 GB 内存且额外增加反代跳数），GM WAF 直接挂载宿主机 Nginx，静态文件走内核零拷贝直出，动态请求经本机 Unix Socket 检测并具备 50 ms 自动 Fail-Open，以单二进制轻量形态提供免费社区版核心防护能力。

### 它是如何工作的

![GM WAF 工作原理](./docs/images/how-it-works-zh.svg)

---

## 2. 核心能力：为什么选 GM WAF

| 能力维度 | 工程实现 |
| :--- | :--- |
| **静态直出 + 50 行 Lua 薄桥** | 静态文件绕过 WAF 走原生 Nginx `sendfile()`（4 KB JS 实测 `66,551 QPS`；WordPress `?ver=` 静态直通 `65,210 QPS`）；内置 `try_files`/SPA 内部重定向去重防止重复计数；动态请求经本机 `run/inspect.sock`（`~0.2 ms`）送检，支持 `50 ms` 自动 Fail-Open 与零字节 TCP `444` 静默断连。 |
| **5 阶段可视化流水线（`<1 ms` 热更新）** | 支持调整 `白名单 → IP/地区封禁（混合 IPinfo Lite + ip2region）→ CC / 5秒 JS 盾 / 排队室 → 自定义组合规则 (AND/OR + 访问密码门) → 深度引擎 (OWASP CRS v4 + 语义 + 13 CVE)` 顺序；内置 **LLM 推理网关智能识别与一键防误报**、大 JSON（`>1 KB`）零绕过惰性剪枝、原生 GraphQL 兼容与 CJK UTF-8 / Markdown / CMS 富文本防误报优化。 |
| **生产安全护栏与混沌自愈** | 写 Nginx 配置前自动备份并执行 `nginx -t`（失败自动回滚）；支持桥接漂移检测与一键自愈（通过 7 场景终端破坏混沌实测）、二进制升级无感自动重启、`127.0.0.1`/`::1` 双栈与 OfficeGuard NAT 防误封、紧急防护控制面豁免、高负载自动降级，以及**仅封 TCP `80,443`（带 `GM-WAF` 注释）、绝不触碰 SSH 22** 的宿主机防火墙联动。 |
| **无额外暴露面** | 不开放公网管理端口、无需独立账号登录；控制面经 [极目Linux桌面(GMSSH)](https://gm.cn) SSH 通道或本地 `0600` 权限 `run/control.sock` 操作。 |
| **审计、订阅与告警** | AES-GCM 密钥加密、**HMAC-SHA256 防篡改审计链**、50 份原子配置快照一键回滚、百万级日志查询优化与零 `SQLITE_BUSY`、高优先级告警推送（钉钉 / 企业微信 / 飞书 / 通用 HMAC）与防 SSRF 外部**黑白名单 IP / 规则订阅**（支持 Bearer Token 与 ETag `304`）。 |

### 防护能力：17 类攻击 + 13 条 CVE 虚拟补丁

GM WAF 内置 **17 类可独立开关（拦截 / 观察 / 关闭）的防护分类**（SQL 注入、XSS、文件上传、SSRF、路径穿越/LFI、命令注入/RCE、PHP、Java、Java 反序列化、SSTI、XXE、ASP/.NET、Node.js 组件漏洞、CVE 虚拟补丁、扫描器、会话/Cookie、HTTP 协议），以及 **13 条可热加载的高危 CVE 虚拟补丁**（Next.js `CVE-2025-29927`、PHP-CGI `CVE-2024-4577`、Log4Shell、Spring4Shell、Confluence、WebLogic、ThinkPHP、Jenkins CLI 等）。

→ 查看完整独立表格：**[17 类防护能力矩阵](./docs/protection-matrix.md)** · **[13 条 CVE 虚拟补丁清单](./docs/cve-patches.md)**

### 系统架构

![GM WAF 系统架构](./docs/images/architecture-zh.svg)

---

## 3. 性能实测：BlazeHTTP 33,877 样本基准

**一句话结论**：在 `2026-12-28` 官方未修改 **33,877 样本 `chaitin/blazehttp v0.3.0`** 连续两轮复现实测中，`gmwaf v0.4.0` PL1 均衡模式稳定锁定 **86.93% 检出率**（`572/658`，较 `v0.3.0` 提升 `+2.43%`）、**0.69% 误报率**（`229/33,219`）、**99.07% 综合准确率**与 **9.37–9.38 ms 平均耗时**（提速 `27%`、`1,037 req/s`），峰值内存直降至 **159.5–164.4 MB**（较 `v0.3.0` 下降 `54–57%`）且 `0` 错误；`httpbench`（`c=50`，11 组共 134 万次请求 `0` 错误）实测静态直出 **66,551 QPS**（WordPress `?ver=` 直通 **65,210 QPS**）、动态全量深度检测 **4,703 QPS**、2 KB 大 JSON POST **3,956 QPS**、90% 正常 + 10% SQLi 混合流 **4,596 QPS** 且 **2,765/2,765（100%）** SQLi 拦截（`nr_throttled = 0`、`memory.events high = 0`）。

| 测试项 / 场景 | 并发 | 核心结果 | 平均延迟 | 峰值 / 待机 RSS |
| :--- | :---: | :--- | :---: | :---: |
| **BlazeHTTP v0.3.0 — PL1 均衡**（两轮） | 10 | **86.93%** 检出（`572/658`）· **0.69%** 误报（`229`）· **99.07%** 综合准确 | **9.37–9.38 ms** | **159.5–164.4** / ~71 MB |
| **BlazeHTTP v0.3.0 — PL2 严格** | 10 | **94.68%** 检出（`623/658`）· 32.73% 误报 | **16.40 ms** | **240.5** / ~71 MB |
| **BlazeHTTP v0.3.0 — PL3 最高防护** | 10 | **95.29%** 检出（`627/658`）· 33.50% 误报 | **18.72 ms** | **303.1** / ~71 MB |
| **httpbench — 静态直出** (`/static/app.js`, 4 KB) | 50 | **66,551 QPS**（WordPress `?ver=` 直通 **65,210 QPS**，0 错误） | **0.70 ms** | 231.6 MB *（零增长）* |
| **httpbench — 动态 API**（全量 CRS + 语义） | 50 | **4,703 QPS**（0 错误；`c=10` 同接口较 WAF OFF 仅增 `+1.71 ms`） | **10.60 ms** | 292.5 MB |
| **httpbench — 混合流 90% 正常 + 10% SQLi** | 50 | **4,596 QPS** · **100% SQLi 拦截**（`2,765/2,765`，0 错误） | **10.83 ms** | 290.4 MB |
| **httpbench — 大 JSON POST（2 KB）** | 50 | **3,956 QPS**（零绕过 `>1 KB` 惰性剪枝加速，0 错误） | **12.60 ms** | 343.7 MB |

> **测试环境与来源**：`2026-12-28`，8 vCPU Intel Xeon Gold 6148 / 7.8 GiB RAM / Ubuntu 6.8，完整在线链路 `Nginx 1.24.0 → bridge.lua → inspect.sock → gmwaf v0.4.0`（`SHA-256: 8dc6f42f...564902f9`），`chaitin/blazehttp v0.3.0`（`SHA-256: 808e6897...2ecd288`），`nr_throttled = 0`、`memory.events high = 0`。  
> → 完整矩阵、P50/P95/P99 尾延迟与复现脚本：**[docs/benchmark.md](./docs/benchmark.md)** · **[原始报告](./docs/BLAZEHTTP_BENCHMARK_REPORT.md)**

---

## 4. 架构与公开基准对比参考

**一句话结论**：相比传统 Nginx C 模块 WAF（如 ModSecurity CRS PL1）和常见容器化反向代理 WAF，GM WAF 以单二进制 `systemd` 形态直接附着宿主机 Nginx（**待机 ~71 MB**、**全样本 PL1 压测峰值仅 ~160 MB**、**免 Docker**、**无额外公网管理端口**），在 33,877 样本 BlazeHTTP v0.3.0 实测中录得 **86.93% 检出率**、**0.69% 误报率**与 **9.37–9.38 ms 平均耗时**。欢迎使用 [`benchmarks/run_blazehttp.sh`](./benchmarks/run_blazehttp.sh) 在同机环境独立盲测验证。

| 对比维度 | ModSecurity (CRS PL1)\* | 常见容器化反向代理 WAF（典型） | **GM WAF v0.4.0 (PL1, `-c 10`)** |
| :--- | :---: | :---: | :---: |
| **部署形态** | Nginx C 模块（`nginx.conf`） | 多容器 Docker 反代集群 | **纯 Go 单二进制（`systemd`）+ 50 行 Lua 桥** |
| **是否依赖 Docker** | 否 | 是 | **否** |
| **常驻内存 (RSS)** | ~300–500 MB | 2–4 GB | **待机 ~71 MB** *（PL1 全样本峰值 160–164 MB）* |
| **静态资源路径** | 经过模块钩子处理 | 经容器多一层网络转发 | **绕过 WAF 原生 `sendfile()` 直出**（`66,551 QPS`） |
| **公网管理暴露面** | 无（纯命令行配置） | 需开放独立 Web 管理端口 | **无公网端口**（本地 `0600` UDS / GMSSH SSH 通道） |
| **BlazeHTTP 恶意检出率** | 69.74%\* | 视具体引擎与档位而定 | **86.93%** *（572 / 658）* |
| **BlazeHTTP 误报率** | 17.58%\* | 视具体引擎与档位而定 | **0.69%** *（229 / 33,219）* |
| **BlazeHTTP 平均耗时** | 31.15 ms\* | 视硬件与容器网络而定 | **9.37–9.38 ms** |
| **当前版本授权** | 免费（开源） | 常见社区版 / 付费版分级 | **免费社区版（全量核心功能免费）** |

> **口径声明**：\*ModSecurity (CRS PL1) 数据引自公开 BlazeHTTP 基准报告（硬件与样本数存在差异：`33,669` vs `33,877`），仅作量级参考、不作跨硬件直接排位。GM WAF 实测时关闭了 CC 与自动封禁以避免同源压测干扰规则准确率。

---

## 5. 安装部署：极目Linux桌面(GMSSH) 应用中心 / 独立二进制

### 前置条件与适用场景
- **适用环境**：Linux（`amd64` / `arm64`）+ `systemd` + 宿主机 Nginx（需含 `ngx_http_lua_module`；未包含时 GM WAF 会自动检测并引导安装）。
- **不适用场景**：Windows 服务器，或无需自建、倾向纯云端 SaaS CDN WAF 的场景。

### 方式一：极目Linux桌面(GMSSH) 应用中心一键安装（推荐）

1. 使用 **[极目Linux桌面(GMSSH)](https://gm.cn)**（[github.com/GMSSH/GMSSH](https://github.com/GMSSH/GMSSH)）通过 SSH 连接您的 Linux 服务器（无需安装传统 Web 面板）。
2. 打开 **应用中心** → 搜索 **网站防火墙 WAF** → 点击 **安装**。
3. 打开 **网站防火墙 WAF** → 运行 **Nginx 桥接体检** → 点击 **开启防护** 即可接管站点动态流量。

### 方式二：独立 Linux 预编译二进制部署（`systemd`）

从 [GitHub Releases](https://github.com/GMSSH/gm-waf/releases) 下载对应架构的静态二进制文件（`linux-amd64` 或 `linux-arm64`）：

```bash
# 1. 下载最新发行版并核对 SHA-256（ARM64 服务器请替换为 gmwaf-linux-arm64）
curl -fL "https://github.com/GMSSH/gm-waf/releases/latest/download/gmwaf-linux-amd64" -o /usr/local/bin/gmwaf
curl -fL "https://github.com/GMSSH/gm-waf/releases/latest/download/SHA256SUMS.txt" | grep gmwaf-linux-amd64
chmod +x /usr/local/bin/gmwaf

# 2. 注册并启动 systemd 服务
gmwaf systemd-unit > /etc/systemd/system/gmwaf.service
systemctl daemon-reload && systemctl enable --now gmwaf.service

# 3. 一键接入宿主机 Nginx 并同步站点（自动备份 + nginx -t 校验）
gmwaf waf-nginx-enable
gmwaf waf-sites-sync
```

> → 详细操作手册：**[站点接入与 CDN 真实 IP 配置](./docs/ADD_SITE.md)** · **[从 ModSecurity / 容器化 / 面板 WAF 迁移](./docs/MIGRATION.md)** · **[50+ CLI 与自动化 API 手册](./docs/CLI_API.md)**

---

## 6. 常见问题（FAQ）

**GM WAF 的授权与分发方式是什么？**  
当前发布的**免费社区版**完整包含全部核心防护能力（17 类防护、13 条 CVE 虚拟补丁、CC / 5 秒盾 / 排队室、组合规则、实时告警推送、HMAC 审计链与宿主机防火墙联动），个人与商业站点均可免费使用，无强制登录与数据上报。发行形态为预编译静态二进制；所用第三方开源组件均严格遵循对应许可协议，完整声明见 [THIRD-PARTY-NOTICES.md](./THIRD-PARTY-NOTICES.md)。

**需要 Docker 吗？**  
不需要。纯 Go 静态单二进制，由 `systemd` 托管（待机 ~71 MB RSS，全样本 PL1 压测峰值仅 ~160 MB），直接附着宿主机现有 Nginx。

**会不会拖慢网站？**  
静态资源不经过 WAF（由宿主机 Nginx 原生 `sendfile()` 直出，4 KB JS 实测 `66,551 QPS`；WordPress `?ver=` 静态直通 `65,210 QPS`）；动态请求经本地 Unix Socket（`~0.2 ms`）送检，50 ms 超时自动放行；33,877 样本 BlazeHTTP 实测平均耗时 `9.37–9.38 ms`（`-c 10`）。

**和 ModSecurity 或容器化 WAF 怎么比？**  
见 [第 4 节对比表](#4-架构与公开基准对比参考)。GM WAF 无需 Docker、待机仅 ~71 MB（满载压测峰值仅 ~160 MB）且不开放公网管理端口，在 BlazeHTTP v0.3.0 本机实测录得 86.93% 检出率、0.69% 误报率与 9.37–9.38 ms 平均耗时，欢迎使用仓库脚本在同机环境自行复测对比。

**接入后会把 Nginx 搞挂或锁死 SSH 22 端口吗？**  
不会。写入 Nginx 前自动备份并校验 `nginx -t`，失败自动回滚；内置 `127.0.0.1` / `::1` 双栈防自锁；L3/L4 宿主机防火墙联动仅封禁 TCP `80,443` Web 端口，绝不触碰 SSH 22。

**不装极目Linux桌面(GMSSH) 能单独用吗？**  
可以。`gmwaf` 守护进程与 **50+ 个 JSON-RPC CLI 命令**（见 [docs/CLI_API.md](./docs/CLI_API.md)）均支持在任意 Linux 服务器通过 `systemd` 独立运行；配合 **[极目Linux桌面(GMSSH)](https://gm.cn)** 可获得免登录可视化控制台、2D/3D 攻击地图与一键部署体验。

**遇到业务误报怎么处理？**  
在 **攻击日志** 中查看语法高亮的原始请求，点击 **一键加白** 即可创建「站点 + URI + 规则 ID」精准豁免（`<1 ms` 热生效），再点 **重放验证** 即可确认放行。

**怎么验证拦截是否生效？**  
运行 `gmwaf waf-simulate-attack --json '{"host":"你的站点"}'`，或执行 [docs/testing.md](./docs/testing.md) 中的 10 类样本一键 `curl` 验证脚本。

> → 更多实战排错问答（Nginx 缺 Lua 模块、Cloudflare/CDN 真实 IP、WordPress 调优、无损卸载与回滚）：**[docs/FAQ.md](./docs/FAQ.md)**

---

## 7. 界面预览

<table>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/screenshots/01-overview-2d.png" alt="安全概览 — 2D 攻击态势地图、24 小时趋势与拦截分布" />
      <br /><sub><b>控制台总览（2D 态势）</b> — 实时 QPS、24 小时趋势与拦截类型分布</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/screenshots/02-overview-3d.png" alt="3D 全球攻击态势地球与实时拦截流" />
      <br /><sub><b>3D 攻击态势地球</b> — 可交互旋转 3D 威胁地球与右侧实时拦截流</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/screenshots/03-sites.png" alt="防护站点与单站独立防护配置" />
      <br /><sub><b>防护站点</b> — 自动扫描 Nginx 站点、单站局部开关与访问密码门</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/screenshots/04-attack-logs.png" alt="攻击日志与请求报文语法高亮详情" />
      <br /><sub><b>攻击日志详情</b> — HTTP 报文高亮、一键封禁 IP 与误报加白</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/screenshots/05-base-protection.png" alt="基础防护 — 6 个场景防护包与 17 类核心防护" />
      <br /><sub><b>基础防护</b> — 6 项开箱即用场景防护包、17 类攻击分类与热加载 CVE 补丁</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/screenshots/06-cc-protection.png" alt="CC 限流、4xx/5xx 异常错误限流与排队等待室" />
      <br /><sub><b>CC 与错误限流</b> — 全局/分路径 CC、4xx/5xx 错误限流、排队等待室与自动封禁</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/screenshots/07-custom-rules.png" alt="自定义规则 — 常用模板与 AND/OR 条件组合" />
      <br /><sub><b>自定义规则</b> — 常用规则模板、AND/OR 条件组编排、IP 分组与外部规则订阅</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/screenshots/08-alerts.png" alt="告警通知 — 钉钉 / 企业微信 / 飞书 / 通用 HMAC" />
      <br /><sub><b>告警通知</b> — 钉钉 / 企业微信 / 飞书 / 通用 HMAC-SHA256 Webhook</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/screenshots/09-audit.png" alt="运维审计 — 操作日志与原子配置快照" />
      <br /><sub><b>运维审计与快照</b> — HMAC-SHA256 操作审计日志与 50 份原子配置快照回滚</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/screenshots/10-settings.png" alt="通用设置 — 真实 IP 提取、自定义拦截页与引擎状态" />
      <br /><sub><b>通用设置</b> — 真实 IP 获取、自定义拦截/维护页、性能档位与 Nginx 接入状态</sub>
    </td>
  </tr>
</table>

---

## 8. 测试验证

- **10 类样本一键脚本**：验证正常基线（`200`）+ SQLi / XSS / LFI / RCE / SSRF / SSTI / XXE / Log4Shell / `.php` 上传 / 扫描器（`403`）。
- **引擎自检与审计校验**：`gmwaf waf-simulate-attack` 与 `gmwaf waf-audit-verify`。
- **33,877 全样本复现**：`TARGET=http://127.0.0.1 HOST_HEADER=demo.gmwaf.test bash benchmarks/run_blazehttp.sh`。

→ 完整可复制脚本与验证样本清单：**[docs/testing.md](./docs/testing.md)** · **[docs/PAYLOADS.md](./docs/PAYLOADS.md)** · **[docs/benchmark.md](./docs/benchmark.md)**

---

## 9. 许可声明与安全反馈

- **软件许可**：**免费社区版**，当前版本核心功能面向个人与商业站点免费使用（预编译二进制分发，完整条款见 [LICENSE-COMMUNITY.md](./LICENSE-COMMUNITY.md)）。
- **第三方许可声明**：本产品使用的第三方开源组件及其许可协议（Apache-2.0、MIT、BSD-3-Clause、ISC）完整清单见 [THIRD-PARTY-NOTICES.md](./THIRD-PARTY-NOTICES.md)。
- **离线地理库**：不随发行包分发 `ip.dat`，运行时自动加载 `/opt/gm/waf/ip.dat` 或 `GMWAF_IP_DAT`。
- **安全漏洞反馈**：请查阅 [SECURITY.md](./SECURITY.md) 并通过 [GitHub Security Advisories](https://github.com/GMSSH/gm-waf/security/advisories) 私密反馈。
- **所属生态**：属于 **[极目Linux桌面(GMSSH)](https://gm.cn)** 服务器管理生态，欢迎前往主仓库 **[github.com/GMSSH/GMSSH](https://github.com/GMSSH/GMSSH)** 点 Star 关注。

---

## 10. 路线图与更新日志

**演进方向**：
- AI 辅助误报解析与正常业务请求反向白名单自动学习。
- 多节点集群配置同步与基于 Redis 的分布式 CC / 排队等待室。
- TLS JA3/JA4 与 HTTP/2 指纹识别、API 绑定双模式人机校验、响应防爬（可选 HTML/JS 混淆与图片动态水印）。
- 云端威胁情报订阅、Syslog SIEM 日志外发（RFC 5424 / 5425 / CEF）、Prometheus / OpenTelemetry 导出与 HTTP/3 / SSE 优化。

→ 版本更新记录：**[CHANGELOG.md](./CHANGELOG.md)** · **[GitHub Releases](https://github.com/GMSSH/gm-waf/releases)**
