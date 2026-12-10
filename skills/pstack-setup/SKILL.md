---
name: pstack-setup
description: >-
  Configure which T3 Code providers and models pstack uses per role and
  reasoning budget. Calls orchestrator_capabilities to detect live enabled
  providers (Antigravity, Codex, Claude, etc.) and writes ~/.t3/pstack-models.md.
  Use for /pstack-setup, /setup-pstack, "configure pstack models", "pstack
  budget", or "配置 pstack 模型".
license: MIT
---

# Setup pstack for T3 Code

Write `~/.t3/pstack-models.md` so `poteto-mode`, `pstack-arena`, `pstack-interrogate`, and bundled `swarm` route each role to confirmed, enabled T3 Code providers and models.

## Steps

### 1. Detect live T3 Code providers and models

Call `orchestrator_capabilities` once. Inspect every provider in `providers`:
- Keep only providers with `canRunChildTask: true` (skip disabled providers and note them briefly).
- Record each enabled provider's `providerInstanceId`, available `models[].id`, and exact option keys and allowed values (for example `thought_level` for `antigravity`, `reasoningEffort` for `codex`, `effort` for `claudeAgent`).
- Record the current session's `inheritedProviderInstanceId` and `inheritedModel`.
- Never write a provider or model id not confirmed by `orchestrator_capabilities`. The alias `inherit-parent` is always valid.

### 2. Load existing config

If `~/.t3/pstack-models.md` exists, read its `# budget` line and role assignments. Drop any retired or malformed role lines and flag any configured provider/model that is currently disabled or absent in `orchestrator_capabilities`.

### 3. Pick reasoning budget and role assignments

**(a) Ask for a budget** using `ask_question` (or plain text if unavailable), showing the current budget when `~/.t3/pstack-models.md` exists:
- `large — xhigh reasoning (default)`
- `medium — high reasoning`
- `small — medium reasoning`

Map the budget to each provider's supported reasoning option key, clamping to the highest valid value at or below the target:
- `large`: `xhigh` (or `high` if the model caps at `high`)
- `medium`: `high` (or `medium` if capped)
- `small`: `medium` (or `low` if capped)

**(b) Propose smart T3 Code defaults using only enabled providers:**
- Single-worker roles (`feature, refactoring`, `bug-fix`, `perf-issue`, `hillclimb`, `judgment and prose`, `swarm workers`): default to `inherit-parent` unless the user wants a dedicated provider/model.
- Multi-model panel roles (`arena runners`, `interrogate reviewers`): pick 2-3 distinct models prioritizing **cross-provider / cross-vendor diversity** among enabled providers. Example when `antigravity` and `codex` are enabled:
  - `antigravity/gemini-4-neon thought_level=<target>`
  - `codex/gpt-6.2-astra reasoningEffort=<target>`
  - `antigravity/claude-opus-5-5 thought_level=<target-or-high>`
- `arena cross-judge pool`: list enabled models from distinct vendors in preference order (Arena picks the first entry from a vendor different from the parent thread's model). Never put `inherit-parent` in the judge pool.

**(c) Show the proposed table and confirm.** Allow the user to accept as-is or edit specific roles.

### 4. Validate

Verify every non-alias entry matches an enabled `providerInstanceId`, a confirmed `model` id, and valid option keys/values from step 1. Stop and ask if any requested model is unavailable.

### 5. Write `~/.t3/pstack-models.md`

Overwrite `~/.t3/pstack-models.md` cleanly so re-runs are idempotent:

```markdown
# pstack-t3-code model configuration (~/.t3/pstack-models.md)
# Format: <role>: <providerInstanceId>/<model> [optionKey=optionValue ...]
# Use `inherit-parent` to run a role on the current thread's provider and model.
# Panel roles accept a comma-separated list (one delegate per entry).
# defaults: t3-1
# budget: <label> (<effort>)

feature, refactoring: <spec>
bug-fix: <spec>
perf-issue: <spec>
hillclimb: <spec>
judgment and prose: <spec>
swarm workers: <spec>
arena runners: <spec1>, <spec2>, <spec3>
arena cross-judge pool: <spec1>, <spec2>
interrogate reviewers: <spec1>, <spec2>, <spec3>
```

### 6. Confirm and optionally offer verification skills

Tell the user `~/.t3/pstack-models.md` was written and takes effect immediately across T3 Code threads.

If the current workspace has no project-local verification skill (`verify-*`) or formal verification skill, you may offer once to generate one using `../poteto-mode/references/skills/create-verification-skill/SKILL.md` or `../poteto-mode/references/skills/create-formal-verification-skill/SKILL.md`. On no, move on without pushing.
