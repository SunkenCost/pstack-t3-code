---
name: pstack-sharpen
description: >-
  Make a task prompt deeper, not bigger, before executing it. Identifies what a
  top professional would do that the user didn't ask for, the rawest starting
  material, methods/tools, and an outside check, then hands back a rewritten
  prompt without executing the task. Use for /sharpen, /pstack-sharpen,
  "sharpen this prompt", "打磨 prompt", "优化提示词", or "帮我把需求写深".
license: MIT
---

# Sharpen

I want a deeper version of this task, not a bigger one. Do not execute the task. Before rewriting the prompt, do four things:

1. Say what a top professional in this field would do here that I'm not asking for.
2. Name the rawest material they would start from instead of what has already been digested for me.
3. Name the specific methods and tools they would use.
4. Say what, other than you or me, would show the result is right.

Then rewrite my prompt to ask for exactly that.

Have the rewritten prompt ask the agent to prototype any choice an experiment can settle and recommend an option based on what it observed. Leave product or preference choices that no experiment can settle for me to make.
