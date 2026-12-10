# pstack in T3 Code

Upstream `pstack` skills and playbooks use Cursor tool names, model slugs, and paths. In **T3 Code** (Antigravity, Codex, Claude, and multi-provider sessions), read this adapter once per session and map every Cursor reference using the tables below.

`<poteto-mode>` is the absolute directory containing `poteto-mode/SKILL.md`. `<skills-root>` is its parent directory (for example `~/.cc-switch/skills`, `~/.codex/skills`, `~/.claude/skills`, or `~/.agents/skills`). Never pass a Cursor-only tool field or unconfirmed model slug to any T3 Code tool.

## 1. Tool Mapping

| Upstream Cursor concept | T3 Code equivalent |
| --- | --- |
| `Task` (same provider, same model, no extra settings, shared checkout) | Native subagent tool: Antigravity `invoke_subagent` (`TypeName: "self"` or `"research"`), Codex `spawn_agent`, or Claude `Agent` (`run_in_background: false`). |
| `Task` (different provider, cross-model review/arena, custom model options, background worker, or `environment: "cloud"`) | T3 Code `delegate_task` (`target: { providerInstanceId, model, options }`, `isolation: "worktree"` or `"shared"`, `mode: "async"`). |
| `AskQuestion` | Antigravity `ask_question` for multi-choice decisions, or a concise direct question. Workers obey `worker.md` and never block on reversible choices. |
| Open a todolist / copy playbook steps | Antigravity `update_steps` (3-12 steps) when available, otherwise a markdown checklist updated at each phase. |
| Run another pstack skill (`/name` or "the **name** skill") | Read the local file directly (never fetch from GitHub). Resolution order: 1. `<skills-root>/pstack-<name>/SKILL.md` (or `<skills-root>/<name>/SKILL.md` in full install), 2. `<poteto-mode>/references/principles/principle-<name>/SKILL.md`, 3. `<poteto-mode>/references/skills/<name>/SKILL.md`, 4. `<poteto-mode>/playbooks/<name>.md`. |
| `Grep`, `Glob` | Native search/read tools, or shell (`rg` / PowerShell / Python) when absent. |
| `control-ui` (browser/UI verification) | T3 Code `preview_*` (`preview_status`, `preview_open`, snapshot locators) when browser work is requested, or Playwright/headless scripts for automated E2E. Close tabs you opened unless the user asked for them. Use `html_preview` -> `html_render` for inline visuals. |
| `pull request` / `babysit` / `/loop` for PRs | T3 Code `pull_request_*`, `ci_logs`, `ci_rerun`, `link_pull_request`, `watch_pull_request` (discover via `tool_search`, run via `tool_call`). Fall back to `gh` CLI only if requested or absent. Never poll PRs with `sleep` or `gh --watch`. |
| Scheduled or recurring checks | T3 Code `schedule_task` (or Antigravity `schedule` for session timers). |
| `SendToUser` secret request | T3 Code `request_secret` (never ask for credentials or passwords in plain chat). |
| Referencing a child or sibling thread in replies | Always cite the thread's `link` verbatim, never a bare id or plain title. |

## 2. Subagent and Delegate Fields

| Upstream Cursor field | T3 Code equivalent |
| --- | --- |
| `subagent_type: "poteto-agent"` | Start a delegate (or native subagent for same provider/model) whose first line of `task` / `Prompt` is: `Read <poteto-mode>/worker.md and <poteto-mode>/SKILL.md before anything else.` |
| `subagent_type: "comment-sicko"` | Read `<poteto-mode>/agents/comment-sicko.md` and pass its instructions plus the scoped diff to a read-only `delegate_task` (`role: "review"`) or `research` subagent. |
| `subagent_type: "generalPurpose"` | `delegate_task` (`role: "implementation"` or `"general"`) or native subagent (`self`). |
| `readonly: true` | Set `role: "review"` or `"research"` (or Antigravity `research` subagent), state `"Read-only: do not edit files"` in the brief, and check `git status` afterward. |
| `environment: "cloud"` | `delegate_task` with `isolation: "worktree"`. Note: T3 Code worktrees start from the parent commit and exclude uncommitted edits; when reviewing uncommitted changes, export a patch or diff path into the brief. Never create a delegate's worktree manually in the shell. |
| `environment: "local"` | `isolation: "shared"` (default). |
| `run_in_background: true` | `delegate_task` with `mode: "async"` (default) or Antigravity `invoke_subagent`. Never poll `task_status` in a loop; follow a running delegate's `next` and wait for reactive wakeup. |
| `resume` | Start a fresh `delegate_task` with the original brief, later directives, and the prior delegate's report/branch. Never use `t3_thread_send` for a new review or re-check. |
| Cancel an extra or obsolete delegate | Call `task_cancel`, never `t3_thread_interrupt`. |
| `file_attachments` | List exact absolute file paths in the brief. |

## 3. Multi-Provider Models (`~/.t3/pstack-models.md`)

T3 Code supports multiple live providers in one session (such as `antigravity`, `codex`, `claudeAgent`, `opencode`).

1. **Always call `orchestrator_capabilities` once per thread before the first `delegate_task`.** Re-call only after an error or a user-requested provider switch.
2. **Read `~/.t3/pstack-models.md` if it exists.** Each role maps to one or more T3 Code model specs:
   - Single role: `<providerInstanceId>/<model> [optKey=optVal ...]` or `inherit-parent`
   - Panel role (`arena runners`, `arena cross-judge pool`, `interrogate reviewers`): comma-separated list of specs.
3. **Provider option keys** (verify exact allowed values against `orchestrator_capabilities`):
   - `antigravity`: `thought_level` (`low`, `medium`, `high`, `xhigh`)
   - `codex`: `reasoningEffort` (`low`, `medium`, `high`, `xhigh`, `max`, `ultra`)
   - `claudeAgent`: `effort` (`low`, `medium`, `high`, `xhigh`, `max`, `ultrathink`)
4. **Fallback when `~/.t3/pstack-models.md` is absent**:
   - Single roles (`feature, refactoring`, `bug-fix`, `perf-issue`, `hillclimb`, `judgment and prose`, `swarm workers`): use `inherit-parent` (current session model).
   - Panel roles (`arena runners`, `interrogate reviewers`): pick 2-3 distinct models across enabled providers returned by `orchestrator_capabilities` (for example, `antigravity/gemini-4-neon` + `codex/gpt-6.2-astra` + `antigravity/claude-opus-5-5` if available).
   - `arena cross-judge pool`: pick the first enabled model from a different vendor/family than the parent thread.
5. **Disabled or missing provider/model**: Never pass a disabled provider or unconfirmed slug, and never silently substitute a different provider when the user explicitly named one. Report unavailability clearly in one line.

## 4. Paths and Rules

| Upstream Cursor path | T3 Code equivalent |
| --- | --- |
| `~/.cursor/rules/pstack-models.mdc` | `~/.t3/pstack-models.md` |
| `~/.cursor/skills/`, `.cursor/skills/` | `<skills-root>` (`~/.cc-switch/skills`, `~/.codex/skills`, `~/.claude/skills`, `~/.agents/skills`) or project `.agents/skills/` |
| `.cursor/rules/*.mdc` | Project `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, or `.agents/rules/*.md` |
| `https://github.com/cursor/plugins/blob/main/pstack/<path>` | Read the local installed file under `<poteto-mode>/` instead of fetching. |
| Session transcripts | Current harness transcript log (in Antigravity: `<appDataDir>/brain/<conversation-id>/.system_generated/logs/transcript.jsonl`; in T3 Code threads: `t3_thread_read`). |

## 5. Cursor-Only Features

T3 Code has no Cursor Automations (`benny`, `api2.cursor.sh/automations`), Cursor cloud dashboard, or Cursor Bugbot trigger. When a playbook step calls for one, write one line in your reply:

`Skipped in T3 Code: <step>. <reason>.`

Then continue to the next step without stopping. GitHub PR comments left by Bugbot are standard PR review threads and are triaged normally.
