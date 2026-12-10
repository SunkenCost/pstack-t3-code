---
name: pstack-arena
description: >-
  Spawn N parallel multi-model candidates on the same task via T3 Code
  delegate_task in isolated worktrees, cross-judge with a different vendor,
  pick the cleanest base, graft the best ideas from losing candidates, and
  verify. Use for /arena, /pstack-arena, "arena this", "throw it in the arena",
  "多模型赛马", or when one attempt at a non-trivial artifact could lock in the
  wrong shape.
license: MIT
---

# Arena (T3 Code)

Read `../poteto-mode/references/t3-code-adapter.md` if you have not read it this session. Open a step checklist (`update_steps` or markdown list) with one entry per phase (Frame, Fan out, Cross-judge, Pick, Graft, Verify) before launching anything.

## Phase A: Frame

Every candidate gets the same prompt, so the prompt is the contract.

1. State the artifact each candidate is producing.
2. Derive the rubric: 3-6 concrete, gradeable criteria for what success looks like on *this* task. The rubric is the picker's tool in Phase D; candidates only see the task.
3. Call `orchestrator_capabilities` once (if not yet called in this thread) and read `arena runners` from `~/.t3/pstack-models.md`.
   - If `~/.t3/pstack-models.md` is missing, pick 2-3 distinct models across enabled providers returned by `orchestrator_capabilities` (keep at least two runners).
   - Never pass a disabled provider or unconfirmed model id. If a configured seat is unavailable, report it in one line and adjust among enabled models (or stop and say so if the user explicitly named that unavailable provider).
4. Isolate each candidate per `../poteto-mode/references/principles/principle-separate-before-serializing-shared-state/SKILL.md`:
   - For repository code tasks, pass `isolation: "worktree"` to `delegate_task` (never create child worktrees manually in the shell).
   - For non-git standalone artifacts, assign each candidate a distinct output path (for example `arena-<slug>/candidate-<n>/`).

## Phase B: Fan out

Spawn all N candidates in one turn using `delegate_task` (`mode: "async"`, `isolation: "worktree"` for repo edits, explicit `target: { providerInstanceId, model, options }`). Give every candidate the exact same task, shared grounding paths, its output boundary, and instructions to produce both the artifact and a short rationale naming alternatives considered and rejected.

Wait for delegates via reactive wakeup (never poll `task_status` in a loop). If a candidate produces no usable output, proceed with N-1 and note the dropout.

## Phase C: Cross-judge

After all Phase B candidates complete, read `arena cross-judge pool` from `~/.t3/pstack-models.md` (or enabled models from `orchestrator_capabilities`). Pick the first enabled model from a **different vendor/family** than the parent thread (never `inherit-parent`).

Spawn one read-only `delegate_task` (`role: "review"`, `isolation: "shared"`, brief states `"Read-only: do not edit files"`) with the rubric and each candidate's diff/artifact path label. Ask it to score every candidate criterion by criterion and recommend a base. If no other vendor is enabled, skip Phase C and say so.

## Phase D: Pick a base

Read every candidate end to end before picking. Score each against the rubric criterion by criterion, not on holistic feel, and compare with the cross-judge's scores. Agreement confirms the pick; disagreement signals bias or an ambiguous rubric. Read both rationales before deciding.

Pick the base a future maintainer can extend most easily without breaking invariants. When two feel tied, prefer the cleaner boundary or smaller API, per `../poteto-mode/references/principles/principle-laziness-protocol/SKILL.md`.

## Phase E: Graft

Walk each losing candidate once more for what is worth porting into the base (usually 1-2 ideas per candidate, not most of it). Fold each graft in by hand per `../poteto-mode/references/principles/principle-redesign-from-first-principles/SKILL.md` so the result stays coherent under one mental model. Do not paste mechanically.

If candidates converge on one shape, ship the consensus shape with no graft needed. If they wildly diverge, Phase A was under-specified; reframe and re-run instead of averaging divergence.

## Phase F: Verify

Verify the synthesized artifact against the real runtime/output per `../poteto-mode/references/principles/principle-prove-it-works/SKILL.md`. If verification catches a defect the arena missed, either Phase A was wrong (reframe and re-run) or a candidate caught it and the graft missed it (return to Phase E).

## Outputs

One synthesized artifact, plus a concise synthesis note naming:
- The chosen base and why (citing candidate thread `link`s verbatim),
- The cross-judge's verdict (or why Phase C was skipped),
- Each graft and its source candidate,
- What was rejected and why,
- Any convergence or dropouts, and the verification evidence.
