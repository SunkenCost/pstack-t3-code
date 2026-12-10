# pstack-t3-code

English | [简体中文](./README.zh-CN.md)

**`pstack` adapted for [T3 Code](https://github.com/pingdotgg/t3code)** (Antigravity, Codex, Claude, and multi-provider `delegate_task` orchestration).

Upstream [`pstack`](https://github.com/cursor/plugins/tree/main/pstack) is Lauren Tan's (`@poteto`) open-source engineering workflow for AI coding agents: 22 playbooks, 24 engineering principles, multi-model adversarial review (`/interrogate`), parallel candidate bakeoffs (`/arena`), prompt sharpening (`/sharpen`), and mistake-encoding (`/correct`).

Upstream ships adapters for Cursor and Claude Code. This repository packages `pstack` cleanly for **T3 Code** without dumping 60 top-level skills into your agent's context window.

---

## Why a dedicated T3 Code port?

1. **Compact 8-skill footprint, zero lost capability.** Upstream contains 60 separate skill folders (36 commands + 24 `principle-*` skills). Installing all 60 floods skill catalogs in Antigravity and Codex. `pstack-t3-code` exposes **8 high-leverage top-level skills** while bundling all **22 playbooks**, **24 principles**, **28 auxiliary skills**, and **2 subagent personas** inside `poteto-mode/references/` for progressive on-demand reading. (Pass `-Full` / `--full` to the installer if you prefer exposing all 36 commands at the top level.)
2. **True cross-provider multi-model panels.** Claude Code can only spawn Claude subagents. T3 Code can orchestrate **Antigravity (Gemini / Claude) + Codex (GPT) + Claude** in one thread via `delegate_task` with `isolation: "worktree"`. `pstack-interrogate` and `pstack-arena` wire directly into `orchestrator_capabilities` so your review panel uses real cross-vendor models you actually have enabled.
3. **Native T3 Code tool mapping.** [adapter/t3-code.md](./adapter/t3-code.md) translates Cursor-only primitives (`Task`, `AskQuestion`, `environment: "cloud"`, `~/.cursor/rules/pstack-models.mdc`, `control-ui`, PR loops) to T3 Code (`delegate_task`, `invoke_subagent`, `isolation: "worktree"`, `~/.t3/pstack-models.md`, `preview_*`, `pull_request_*`, `watch_pull_request`, `schedule_task`).

---

## Quick Start

### 1. Clone and install

**Windows (PowerShell):**

```powershell
git clone https://github.com/SunkenCost/pstack-t3-code.git
cd pstack-t3-code
.\install.ps1
```

**macOS / Linux:**

```bash
git clone https://github.com/SunkenCost/pstack-t3-code.git
cd pstack-t3-code
./install.sh
```

By default, the installer auto-detects existing skill directories (`~/.cc-switch/skills`, `~/.codex/skills`, `~/.claude/skills`, `~/.agents/skills`) and installs the **8-skill compact bundle**.

Installer options:
- Target specific providers: `.\install.ps1 -Target antigravity,codex` or `./install.sh --target antigravity,codex`
- Target a custom path: `.\install.ps1 -Target C:\path\to\skills`
- Expose all 36 commands at top level: add `-Full` (Windows) or `--full` (macOS/Linux)
- Preview without writing: add `-DryRun` / `--dry-run`
- Remove cleanly: add `-Uninstall` / `--uninstall`

### 2. Configure your live T3 Code models

Start a new T3 Code thread and say:

> Run `pstack-setup`

It calls `orchestrator_capabilities`, lists only your enabled providers and confirmed models, lets you choose a reasoning budget (`large` / `medium` / `small`), and writes `~/.t3/pstack-models.md` (see [templates/pstack-models.example.md](./templates/pstack-models.example.md)).

### 3. Use it

- **Default rigorous workflow**: `"Use poteto-mode: reproduce the scroll drift bug, root-cause it, fix it, and prove the fix in a real browser."`
- **Sharpen a vague prompt before starting**: `"Use pstack-sharpen on this task: ..."`
- **Align before writing code**: `"Use pstack-in-your-own-words before touching any files."`
- **Cross-model adversarial diff review**: `"Use pstack-interrogate on this branch."`
- **Parallel multi-model prototype bakeoff**: `"Use pstack-arena to compare designs for ..."`
- **Stop recurring agent mistakes**: `"Use pstack-correct on this repo."`
- **Clean up prose and docs**: `"Use pstack-unslop on this draft."`

---

## Included Skills

### Top-level skills (8 in compact mode)

| Skill | Purpose |
| --- | --- |
| `poteto-mode` | Main router. Matches tasks to 22 playbooks, enforces 24 engineering principles, manages delegates, and verifies against real artifacts. |
| `pstack-setup` | Detects live enabled T3 Code providers via `orchestrator_capabilities` and writes `~/.t3/pstack-models.md`. |
| `pstack-sharpen` | Deepens a prompt before execution (expert additions, raw source material, methods, outside verification check) without doing the task yet. |
| `pstack-in-your-own-words` | Forces the agent to restate your goals and problem in plain language before starting. |
| `pstack-interrogate` | Spawns cross-provider adversaries via `delegate_task` (`isolation: "worktree"`) to break a diff; only findings proven by an actual run survive. |
| `pstack-arena` | Runs N parallel candidates in isolated worktrees, cross-judges with another vendor, picks the best base, grafts top ideas, and verifies. |
| `pstack-correct` | Mines repeated agent mistakes and fixes them at the highest level (architecture, types, lint/CI, tests, docs last). |
| `pstack-unslop` | Removes AI phrasing, filler, and boilerplate from writing and replies. |

### Bundled inside `poteto-mode` (loaded on demand)

- **22 Playbooks** (`skills/poteto-mode/playbooks/`): `investigation`, `bug-fix`, `perf-issue`, `hillclimb`, `runtime-forensics`, `trace-forensics`, `feature`, `refactoring`, `prototype`, `visual-parity`, `authoring-a-skill`, `eval`, `babysit`, `shipping`, `autonomous-run`, `autopilot-full`, `autopilot-stack`, `session-pickup`, `pause-safely`, `multi-phase-plan`, `worktree-cleanup`, `opening-a-pr`.
- **24 Principles** (`skills/poteto-mode/references/principles/`): `laziness-protocol`, `foundational-thinking`, `redesign-from-first-principles`, `attack-the-premise`, `subtract-before-you-add`, `minimize-reader-load`, `outcome-oriented-execution`, `experience-first`, `exhaust-the-design-space`, `build-the-lever`, `model-the-domain`, `boundary-discipline`, `type-system-discipline`, `make-operations-idempotent`, `migrate-callers-then-delete-legacy-apis`, `separate-before-serializing-shared-state`, `prove-it-works`, `fix-root-causes`, `sequence-verifiable-units`, `test-behavior-not-implementation`, `explain-the-number`, `guard-the-context-window`, `never-block-on-the-human`, `encode-lessons-in-structure`.
- **28 Auxiliary Skills** (`skills/poteto-mode/references/skills/`): `how`, `why`, `teach`, `architect`, `blast-radius`, `swarm`, `tdd`, `reframe`, `recall`, `ketchup`, `ketchup-video`, `benchmark-checklist`, `no-comments`, `no-prose`, `reflect`, `figure-it-out`, `show-me-your-work`, `create-verification-skill`, `maintain-verification-skill`, `create-formal-verification-skill`, `maintain-formal-verification-skill`, `statechart`, `bro`, `technical-writing`, `typescript-best-practices`, `poteto-help`, `automate-me`, `make-bot-ui`.
- **2 Subagent Personas** (`skills/poteto-mode/agents/`): `poteto-agent.md` and `comment-sicko.md`.

---

## Syncing with Upstream & Validation

To refresh playbooks, principles, and auxiliary skills from upstream `cursor/plugins`:

```bash
python scripts/sync-upstream.py
python scripts/validate.py
```

Upstream commit metadata is tracked in [UPSTREAM.json](./UPSTREAM.json).

---

## Credits & License

- Upstream **`pstack`** created by **Lauren Tan (`@poteto`)** in [`cursor/plugins`](https://github.com/cursor/plugins/tree/main/pstack), released under the MIT License.
- T3 Code adapter, compact bundle packaging, dynamic `orchestrator_capabilities` model routing, and installers maintained in this repository under the same [MIT License](./LICENSE).
