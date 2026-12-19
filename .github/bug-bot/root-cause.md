# Task: root-cause analysis

Trace the bug below to the file and line that cause it, using static reading only.

1. Follow your agent instructions to separate the symptom from the cause, ruling out known engine quirks first.
2. Say how to reproduce it in a headless GUT test, or why it cannot fail headlessly. A visual, platform or browser-only bug cannot, and that is a normal outcome.
3. Set `outcome` to `hand_off` only when the cause is certain, one narrow fix addresses it and a headless test can fail on it. Otherwise set `diagnosis`.
4. Keep `summary` under 120 words: the cause, the evidence and the narrowest fix. If you run short of budget, answer with what you have and say what stayed unconfirmed.
