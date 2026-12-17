# pi_install

一键安装 [Pi](https://pi.dev) CLI 及常用插件配置（Linux / macOS / WSL / Termux）。

## 一键安装

**默认安装（核心精简组合 `core`）：**

```bash
curl -fsSL https://raw.githubusercontent.com/cxcg/pi_install/main/install.sh | bash
```

**按档位安装 / 同步全局 `AGENTS.md`：**

```bash
# 安装完整插件组合，并同步全局子 Agent 规范到 ~/.pi/agent/AGENTS.md
curl -fsSL https://raw.githubusercontent.com/cxcg/pi_install/main/install.sh | bash -s -- --profile full --sync-agents
```

**仅演练不实际执行（Dry Run）：**

```bash
curl -fsSL https://raw.githubusercontent.com/cxcg/pi_install/main/install.sh | bash -s -- --dry-run
```

## 脚本参数

| 参数 | 说明 |
| :--- | :--- |
| `--profile <core\|full>` | 选择插件清单（默认：`core`） |
| `--skip-pi` | 跳过 Pi 本体安装/更新，仅安装插件 |
| `--sync-agents` | 同步 `templates/AGENTS.md` 到 `~/.pi/agent/AGENTS.md`（若已存在会自动备份） |
| `--dry-run` | 仅打印将执行的命令，不实际安装 |
| `-h`, `--help` | 显示帮助信息 |

## 插件清单

* **`profiles/core.txt`（默认）**
  * `npm:pi-subagents` — 子 Agent 调度与编排
  * `npm:pi-rtk-optimizer` — 终端输出压缩，节省上下文
  * `npm:pi-web-access` — 联网搜索、网页与 PDF 抓取
  * `npm:pi-powerline-footer` — 底部状态栏（上下文占比 / Git / 速率）
  * `npm:@juicesharp/rpiv-todo` — 常驻任务列表
* **`profiles/full.txt`**
  * 包含 `core.txt` 全部插件，并追加 `pi-mcp-adapter`、`pi-lens`、`@ff-labs/pi-fff`、`@juicesharp/rpiv-ask-user-question`、`pi-memory`

## 目录结构

```text
pi_install/
├── README.md              # 使用说明与参数文档
├── install.sh             # 主安装脚本
├── profiles/
│   ├── core.txt           # 默认精简插件清单
│   └── full.txt           # 完整插件清单
└── templates/
    └── AGENTS.md          # 全局子 Agent 职责与边界模板
```

## 安装后初始化

```bash
pi
# 在 Pi 中执行：
# /login              配置模型认证
# /reload             重载扩展
# /subagents-doctor   检查子 Agent 状态
```
