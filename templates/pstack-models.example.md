# pstack-t3-code model configuration (~/.t3/pstack-models.md)
# Format: <role>: <providerInstanceId>/<model> [optionKey=optionValue ...]
# Use `inherit-parent` to run a role on the current thread's provider and model.
# Panel roles accept a comma-separated list (one delegate per entry).
# Run `pstack-setup` to regenerate this file automatically from `orchestrator_capabilities`.
# defaults: t3-1
# budget: large (xhigh)

feature, refactoring: inherit-parent
bug-fix: inherit-parent
perf-issue: inherit-parent
hillclimb: inherit-parent
judgment and prose: inherit-parent
swarm workers: inherit-parent
arena runners: antigravity/gemini-4-neon thought_level=xhigh, codex/gpt-6.2-astra reasoningEffort=xhigh, antigravity/claude-opus-5-5 thought_level=high
arena cross-judge pool: codex/gpt-6.2-astra reasoningEffort=xhigh, antigravity/gemini-4-neon thought_level=xhigh
interrogate reviewers: codex/gpt-6.2-astra reasoningEffort=xhigh, antigravity/claude-opus-5-5 thought_level=high, antigravity/gemini-4-neon thought_level=xhigh
