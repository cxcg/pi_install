# 子 Agent 自动配置提示词（发给 Pi 执行）

将下方提示词完整复制并发送给 Pi，由模型自动探测当前可用的 `luna` 模型 ID，并完成全局只读子 Agent（`explore`、`log-checker`）与主 Agent 调度规范（`AGENTS.md`）的配置。

---

```text
请帮我自动配置 `pi-subagents` 的全局子 Agent 及主 Agent 调度规范，具体要求如下：

1. **先探测环境与模型 ID**
   - 检查本机已配置的模型列表，确认 `luna` 对应的准确 `provider/model-id`（如果找不到，先列出可用模型让我确认）。
   - 检查 `~/.pi/agent/agents/` 和 `~/.pi/agent/AGENTS.md` 是否已存在；若已有内容，先备份或采用合并方式，不要覆盖我原有的自定义规则。

2. **创建只读代码探索子 Agent：`~/.pi/agent/agents/explore.md`**
   - YAML frontmatter：
     - `name: explore`
     - `description: 代码结构探索、跨文件检索、符号定位与大文件只读阅读`
     - `tools: read, grep, find, ls`（严格只读，禁止给 write/edit/bash）
     - `model`: 绑定上面查到的 `luna` 模型并设为 `high` 思考档位（如 `<provider/model-id>:high`）
   - 系统提示词约束：
     - 仅限只读代码研究，严禁修改文件或执行任务。
     - 优先返回「`文件路径:起始行-结束行` + 关键符号定义/调用点摘录」，严禁将整份大文件贴回主 Agent。

3. **创建日志与资源排查子 Agent：`~/.pi/agent/agents/log-checker.md`**
   - YAML frontmatter：
     - `name: log-checker`
     - `description: 查日志、报错摘要、GPU 显存、在跑进程与大文件只读排查`
     - `tools: read, grep, find, ls, bash`
     - `model`: 同样绑定 `luna` 模型并设为 `high` 思考档位
   - 系统提示词约束：
     - 仅允许执行只读检查命令（如 `nvidia-smi`、`ps`、`pueue status`、`tail`、`grep`、`df` 等），严禁修改文件，严禁启动训练、推理或生图任务。
     - 读取大日志必须截断或按关键字过滤，严禁把整段刷屏日志传回主上下文。
     - 返回内容必须精简且固定包含三部分：① 明确结论；② 关键原始报错片段（限 15–30 行，含异常栈与触发行）；③ 精确的 GPU 显存占用与运行中进程状态。

4. **更新主 Agent 全局规范：`~/.pi/agent/AGENTS.md`**
   - 写入主 Agent、`log-checker`、`explore` 的职责分工与协作原则：
     - 主 Agent 负责与用户沟通、拆解任务、修改代码、跑测试及启动训练/推理/生图/`pueue` 队列任务；**启动高资源任务前必须先调用 `log-checker` 检查显存与在跑任务**。
     - 大日志排查优先委派 `log-checker`，跨文件定位与大文件阅读优先委派 `explore`。
     - 简单确认参数或路径直接采用 `explore` 结论；准备改代码或排查复杂逻辑时，按 `explore` 返回的行号区间定向细读源码。

5. **校验与收尾**
   - 核对上述 `.md` 文件的 YAML frontmatter 语法是否符合当前已安装的 `pi-subagents` 规范。
   - 完成后汇总改动的文件路径和实际绑定的 `model` ID，并提示我执行 `/reload` 和 `/subagents-doctor` 验证。
```
