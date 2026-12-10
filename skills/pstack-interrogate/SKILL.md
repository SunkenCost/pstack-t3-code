---
name: pstack-interrogate
description: >-
  Adversarial multi-model review for T3 Code: spawns independent adversaries
  across enabled providers (Antigravity, Codex, Claude) via delegate_task to
  try to break a diff or design. Only findings proven by an actual run survive.
  Use for /interrogate, /pstack-interrogate, "adversarial review", "multi-model
  review", "challenge this", "stress test this code", "tear this apart", or
  "多模型对抗审查 / 拷打这个改动".
license: MIT
---

# Interrogate (T3 Code)

Adversaries try to break a change or a design. A finding survives only when a run proves it. Report the findings. Do not apply fixes.

Read `../poteto-mode/references/t3-code-adapter.md` if you have not read it this session.

## Frame

The scope is what the user names. Otherwise it is the branch diff from its merge base with the base branch, through the working tree. State the intent in your own words (per `../pstack-in-your-own-words/SKILL.md`) from the user's message, the commits, and any PR description. Ask the user when the intent is unclear.

## Fan out

1. Call `orchestrator_capabilities` once (if not yet called in this thread).
2. Read the `interrogate reviewers` line from `~/.t3/pstack-models.md`. If missing, pick 2-3 distinct models across enabled providers returned by `orchestrator_capabilities` (for example one Codex model + one or two Antigravity models). Never pass a disabled provider or unconfirmed model id.
3. Handle uncommitted changes safely: T3 Code `delegate_task` with `isolation: "worktree"` starts from the parent commit and excludes uncommitted edits.
   - If the scope has uncommitted working-tree edits, export `git diff` (and list untracked files in scope) to a temp patch file before fanning out, and instruct each worktree adversary to apply that patch in its isolated worktree before running repros.
   - If the scope is already committed on HEAD, pass the commit/diff range directly.
4. Spawn all adversaries in parallel using `delegate_task` (`mode: "async"`, `role: "review"`, `isolation: "worktree"`, explicit `target: { providerInstanceId, model, options }`). Follow each running delegate's `next`; never poll `task_status` in a loop.
5. Give each adversary the scope, the intent, and this brief:

> Break this change. Prove each finding with a run against the real code, such as a failing test, a repro script, or command output that shows the wrong behavior. For a design or plan, run a prototype or probe the current tree. Keep repros in your own worktree. Report each finding with a title, the exact command, the output it printed, and the output the intent requires. Leave out anything you did not run. That covers style, naming, structure, and risks that need a future change to matter. No findings is a valid result.

## Verify

Verify each reported finding yourself by rerunning its exact proof command against the real scope. Keep a finding only when the output reproduces the failure and the failure breaks the intent. Drop everything unproven, non-reproducible, or outside the intent. Merge findings that share a root cause.

Adversaries catch different failure modes, so the verdict keeps every verified finding across all runners, not just one runner's list.

## Output

- **Intent**: the restatement.
- **Findings**: for each verified finding, the exact command, its output, how it breaks the intent, and the adversaries (citing their thread `link`s verbatim) that found it. Say "no verified findings" when none survive.
- **Dropped**: for each adversary, the count of dropped findings and why.
