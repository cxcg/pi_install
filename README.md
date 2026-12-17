# pi_install

一键安装 [Pi](https://pi.dev) CLI 及常用插件配置（Linux / macOS / WSL / Termux）。

---

## 一键安装

**1. 默认安装（核心精简组合 `core`，6 个插件）：**

```bash
curl -fsSL https://raw.githubusercontent.com/cxcg/pi_install/main/install.sh | bash
```

**2. 完整安装 + 同步全局 `AGENTS.md`（`full`，12 个插件）：**

```bash
curl -fsSL https://raw.githubusercontent.com/cxcg/pi_install/main/install.sh | bash -s -- --profile full --sync-agents
```

**3. 仅更新/补装插件（跳过 Pi 本体安装）：**

```bash
curl -fsSL https://raw.githubusercontent.com/cxcg/pi_install/main/install.sh | bash -s -- --skip-pi
```

**4. 仅演练不实际执行（Dry Run）：**

```bash
curl -fsSL https://raw.githubusercontent.com/cxcg/pi_install/main/install.sh | bash -s -- --dry-run
```

> 安装脚本会自动在 `~/.pi/agent/settings.json` 中无损合并写入 `powerline.cache_read.format = "both"` 及 `custom:quotas`（`usage-bars`）第二行布局配置，状态栏默认同时显示缓存读取 token 数、命中率百分比以及 5h / 7d 订阅额度条。

---

## 脚本参数

| 参数 | 说明 |
| :--- | :--- |
| `--profile <core\|full>` | 选择插件清单（默认：`core`） |
| `--skip-pi` | 跳过 Pi 本体安装/更新，仅安装插件 |
| `--sync-agents` | 同步 `templates/AGENTS.md` 到 `~/.pi/agent/AGENTS.md`（原文件存在时自动备份） |
| `--dry-run` | 仅打印将执行的命令，不实际安装 |
| `-h`, `--help` | 显示帮助信息 |

---

## 安装的插件条目与功能详解

Pi 默认仅内置 `read`、`write`、`edit`、`bash` 四个基础工具。本仓库将常用扩展分为 `core`（默认精简版）和 `full`（完整进阶版）两档，按需安装。

### 一、核心精简组合（`profiles/core.txt`，默认安装）

适合日常主力开发，兼顾子 Agent 隔离、上下文压缩、联网查询、状态栏缓存/额度可视化，轻量且启动快。

| 插件条目（安装名） | 类别 | 核心功能说明 |
| :--- | :--- | :--- |
| **`npm:pi-subagents`** | 子 Agent 调度 | 补齐子 Agent 委派与多 Agent 编排能力。可将查日志、看显存、跨文件检索等高噪声只读任务下放给轻量模型子 Agent，与高阶主 Agent 隔离上下文；可配合 `--sync-agents` 同步全局分工规范。 |
| **`npm:pi-rtk-optimizer`** | 省 Token / 压输出 | 自动压缩冗长的终端命令输出和工具返回内容（如构建日志、测试刷屏、大段命令回显），避免单次命令快速撑爆上下文窗口，降低 token 消耗。 |
| **`npm:pi-web-access`** | 联网与文档抓取 | 为 Pi 补齐联网搜索、网页正文抓取与 PDF 内容提取能力，方便直接查询最新文档、依赖变更日志或线上报错信息。 |
| **`npm:pi-powerline-footer`** | 状态栏增强 | 替换默认底部栏为信息更丰富的 Powerline 风格状态栏，实时展示上下文窗口占用率、当前 Git 分支、模型与输出速率等关键指标；脚本默认将其 `cache_read.format` 设为 `both`，同时显示缓存 token 数与命中率百分比。 |
| **`npm:pi-sandbox-usage-status`** | 订阅额度监控 | 获取当前订阅渠道（如 Codex / Kimi）的 5 小时与 7 天额度使用情况及重置倒计时；脚本默认通过 `usage-bars` 将其挂载到 `pi-powerline-footer` 第二行状态栏。 |
| **`npm:@juicesharp/rpiv-todo`** | 任务管理组件 | 在界面底部挂载常驻任务列表小组件，直观跟踪多步骤拆解任务的执行进度与完成状态，适合中长程开发与排错任务。 |

### 二、完整进阶组合（`profiles/full.txt`，追加安装）

包含 `core.txt` 的全部 6 个核心插件，并额外安装以下 6 个进阶扩展（共 12 个），适合大型代码库、重度 MCP 工具链、跨会话长期项目与主题配色需求。

| 插件条目（安装名） | 类别 | 核心功能说明 |
| :--- | :--- | :--- |
| **`npm:pi-mcp-adapter`** | MCP 工具桥接 | 通过单个轻量代理按需加载外部 MCP（Model Context Protocol）服务与工具，避免启动时一次性把所有 MCP 工具定义塞进提示词而白白吃掉大量上下文。 |
| **`npm:pi-lens`** | 代码静态检查 | 接入 LSP（语言服务器）、linter 和类型检查，在模型编辑代码时提供实时语法/类型诊断反馈，减少低级编译错误和反复试错轮次。 |
| **`npm:@ff-labs/pi-fff`** | 极速模糊检索 | 提供高性能的模糊文件定位与跨文件文本检索能力，在文件数量庞大的代码仓库中比常规目录遍历和检索更快、更省上下文。 |
| **`npm:@juicesharp/rpiv-ask-user-question`** | 交互式澄清 | 当需求存在歧义或存在多种实现方案时，让模型弹出结构化交互提问让用户确认，而不是自行猜测后直接改代码返工。 |
| **`npm:pi-memory`** | 长期记忆 | 提供跨会话的长期语义记忆存储与检索能力，可沉淀项目约定、历史排错结论与个人偏好，避免每次开新会话重复交代背景。 |
| **`npm:pi-themes`** | 纯配色主题包 | 提供 `catppuccin-latte`、`gruvbox-light`、`solarized-light` 等经典浅色/深色主题，**仅换配色不改动原生 UI 布局与输入框样式**，支持 `/theme` 交互选择与 `Ctrl+Shift+T` 快捷切换。 |

---

## 插件清单管理

* 插件清单独立存放在 `profiles/core.txt` 和 `profiles/full.txt`，每行一个 `pi install` 支持的包名（支持 `#` 注释）。
* 如需锁定某个插件版本，可直接将清单中的条目改为 `npm:<包名>@<版本号>`（例如 `npm:pi-subagents@0.90.0`），无需修改 `install.sh`。

---

## 目录结构

```text
pi_install/
├── README.md                    # 使用说明、参数文档与插件功能详解
├── install.sh                   # 主安装脚本
├── profiles/
│   ├── core.txt                 # 默认精简插件清单（6 个核心插件）
│   └── full.txt                 # 完整进阶插件清单（12 个插件）
├── prompts/
│   └── setup-subagents.md       # 发给 Pi 自动配置子 Agent 与边界的提示词
└── templates/
    └── AGENTS.md                # 全局子 Agent 职责与只读边界模板
```

---

## 安装后初始化

```bash
pi
# 在 Pi 交互界面中执行：
# /login              配置模型认证
# /reload             热重载已安装的扩展
# /theme              切换纯配色主题（推荐浅色：catppuccin-latte）
# /settings           调整默认思考档位与其他设置
# /subagents-doctor   检查子 Agent 运行环境与配置状态
```

### 让 Pi 自动配置子 Agent

打开 [`prompts/setup-subagents.md`](prompts/setup-subagents.md) 复制提示词发给 Pi，即可自动探测可用模型并生成 `~/.pi/agent/agents/explore.md`、`log-checker.md` 及全局 `AGENTS.md`。
