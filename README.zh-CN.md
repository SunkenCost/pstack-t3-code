# pstack-t3-code

[English](./README.md) | 简体中文

面向 **T3 Code（Antigravity、Codex、Claude 及跨 Provider 多模型编排）** 的 [`pstack`](https://github.com/cursor/plugins/tree/main/pstack) 完整适配与精简安装包。

上游 `pstack` 是 **Lauren Tan（`@poteto`，人称“土豆姐”）** 在 `cursor/plugins` 开源的 AI Coding Agent 工程化工作流套件：内置 22 套工程剧本（Playbook）、24 条工程原则、多模型对抗审查（`interrogate`）、多模型同题赛马（`arena`）、Prompt 深度打磨（`sharpen`）以及把反复犯的错固化成硬规则（`correct`）。

官方原版只提供 Cursor 和 Claude Code 适配，本项目将其完整适配到 **T3 Code**，同时解决 60 个零散 Skill 撑爆上下文的问题。

---

## 为什么要做 T3 Code 专属适配版？

1. **8 个精装入口，保留 100% 完整能力（零上下文膨胀）**：
   上游共有 60 个独立 Skill 目录（36 个命令 + 24 条 `principle-*` 原则），直接全塞进 Antigravity / Codex 会严重污染技能列表。本仓库顶层只暴露 **8 个高频入口 Skill**，其余 **22 套剧本、24 条原则、28 个辅助技能、2 个子 Agent 角色**全部收拢在 `poteto-mode/references/` 下按需读取，一字不丢。（如果你希望 36 个命令全部顶层可见，安装时加 `-Full` / `--full` 即可。）
2. **原生发挥 T3 Code 跨厂商多模型评审团优势**：
   Claude Code 版只能单跑 Claude，而 T3 Code 可以用 `delegate_task` + `isolation: "worktree"` 同时调度 **Antigravity（Gemini / Claude）+ Codex（GPT）+ Claude**。`pstack-interrogate` 和 `pstack-arena` 直接对接 `orchestrator_capabilities`，真正跑出跨厂商多模型对抗评审与赛马。
3. **完整的 T3 Code 工具与路径映射**：
   [adapter/t3-code.md](./adapter/t3-code.md) 将 Cursor 专属指令（`Task`、`AskQuestion`、`environment: "cloud"`、`~/.cursor/rules/pstack-models.mdc`、`control-ui`、PR 循环等）全部映射为 T3 Code 原生原语（`delegate_task`、`invoke_subagent`、`isolation: "worktree"`、`~/.t3/pstack-models.md`、`preview_*`、`pull_request_*`、`watch_pull_request`、`schedule_task`）。

---

## 快速上手

### 1. 克隆并一键安装

**Windows（PowerShell）：**

```powershell
git clone https://github.com/SunkenCost/pstack-t3-code.git
cd pstack-t3-code
.\install.ps1
```

**macOS / Linux：**

```bash
git clone https://github.com/SunkenCost/pstack-t3-code.git
cd pstack-t3-code
./install.sh
```

安装脚本默认会自动探测本机已存在的技能目录（`~/.cc-switch/skills`、`~/.codex/skills`、`~/.claude/skills`、`~/.agents/skills`）并安装 **8-Skill 精装版**。

常用参数：
- 指定目标：`.\install.ps1 -Target antigravity,codex` 或 `./install.sh --target antigravity,codex`
- 自定义目录：`.\install.ps1 -Target C:\your\skills`
- 安装全量 36 个顶层命令：加 `-Full`（Windows）或 `--full`（macOS/Linux）
- 仅预览不写入：加 `-DryRun` / `--dry-run`
- 干净卸载：加 `-Uninstall` / `--uninstall`

### 2. 配置 T3 Code 可用模型

新开一个 T3 Code 线程，直接说：

> 运行 `pstack-setup`

它会自动调用 `orchestrator_capabilities` 探测当前已启用的 Provider 与模型，让你选择推理档位（`large` / `medium` / `small`），并写入 `~/.t3/pstack-models.md`（示例见 [templates/pstack-models.example.md](./templates/pstack-models.example.md)）。

### 3. 日常怎么触发

- **主入口严谨模式**：`用 poteto-mode：复现并根治这个 bug，用真实浏览器验证结果后再交卷`
- **开工前磨深需求**：`用 pstack-sharpen 帮我把这段需求打磨得更深：...`
- **开工前先对齐目标**：`先用 pstack-in-your-own-words 复述你的理解，别急着改代码`
- **跨模型对抗审 diff**：`用 pstack-interrogate 拷打当前分支的改动`
- **多模型同题赛马**：`用 pstack-arena 对比几种架构方案并择优合并`
- **固化教训防再犯**：`用 pstack-correct 排查这个仓库里 AI 反复犯的错`
- **清理 AI 腔和废话**：`用 pstack-unslop 改写这份文档`

---

## 包含的能力

### 顶层暴露的 8 个核心 Skill（默认精装模式）

| Skill | 作用 |
| --- | --- |
| `poteto-mode` | 主入口总控：自动匹配 22 套剧本、按需加载 24 条工程原则与 28 个辅助技能、规范子 Agent 与真机验证 |
| `pstack-setup` | 调用 `orchestrator_capabilities` 探测本机 T3 Code 已启用模型，生成 `~/.t3/pstack-models.md` |
| `pstack-sharpen` | 只改写并加深你的 Prompt（补全专家视角、原始材料、方法工具与外部验收），不直接动手 |
| `pstack-in-your-own-words` | 开工前强制用大白话复述目标与问题，确认对齐再干活 |
| `pstack-interrogate` | 通过 T3 Code `delegate_task` + `worktree` 拉起跨模型对抗审查，只保留实跑证明的真问题 |
| `pstack-arena` | 多模型独立 worktree 并行出方案 + 跨厂商评委打分 + 选最优底座手工嫁接优点并实测验证 |
| `pstack-correct` | 挖掘反复出现的错误类型，按“架构 > 类型 > Lint/CI > 测试 > 文档”最高层级固化防呆 |
| `pstack-unslop` | 清除文档、说明和回复里的 AI 腔、套话与冗余表达 |

### 收拢在 `poteto-mode` 内部按需调用的完整组件

- **22 套内置剧本**（`skills/poteto-mode/playbooks/`）：`investigation`、`bug-fix`、`perf-issue`、`hillclimb`、`runtime-forensics`、`trace-forensics`、`feature`、`refactoring`、`prototype`、`visual-parity`、`authoring-a-skill`、`eval`、`babysit`、`shipping`、`autonomous-run`、`autopilot-full`、`autopilot-stack`、`session-pickup`、`pause-safely`、`multi-phase-plan`、`worktree-cleanup`、`opening-a-pr`。
- **24 条工程原则**（`skills/poteto-mode/references/principles/`）：包含 `experience-first`（体验优先）、`prove-it-works`（拿真实运行产物证明）、`never-block-on-the-human`（别动不动卡住问人）、`laziness-protocol`、`subtract-before-you-add`、`encode-lessons-in-structure` 等全部 24 条。
- **28 个辅助技能**（`skills/poteto-mode/references/skills/`）：`how`、`why`、`teach`、`architect`、`blast-radius`、`swarm`、`tdd`、`reframe`、`recall`、`ketchup`、`ketchup-video`、`benchmark-checklist`、`no-comments`、`no-prose`、`reflect`、`figure-it-out`、`show-me-your-work`、`create-verification-skill`、`maintain-verification-skill`、`create-formal-verification-skill`、`maintain-formal-verification-skill`、`statechart`、`bro`、`technical-writing`、`typescript-best-practices`、`poteto-help`、`automate-me`、`make-bot-ui`。
- **2 个子 Agent 角色定义**（`skills/poteto-mode/agents/`）：`poteto-agent.md`、`comment-sicko.md`。

---

## 同步上游与自检

随时同步上游 `cursor/plugins` 的最新更新并跑校验：

```bash
python scripts/sync-upstream.py
python scripts/validate.py
```

当前同步的上游 commit 记录在 [UPSTREAM.json](./UPSTREAM.json)。

---

## 致谢与协议

- 原版 **`pstack`** 由 **Lauren Tan（`@poteto`）** 创建于 [`cursor/plugins`](https://github.com/cursor/plugins/tree/main/pstack)，基于 MIT 协议开源。
- 本仓库的 T3 Code 适配层、精装分包结构、动态多 Provider 配置及安装脚本沿用 [MIT License](./LICENSE) 开源。
