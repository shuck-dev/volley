# Task: fix the bug

The diagnosis below was made by an earlier stage. Write one test that fails because of the bug, then the narrowest fix that makes it pass.

1. Check the diagnosis against the code before you rely on it. If the cause is wrong or unclear, set `outcome` to `gave_up` and say why.
2. Read `tests/TESTING.md`, `CODE_STYLE.md` and `BEST_PRACTICES.md` in the repository, then the `test` and `code-style` skills.
3. Choose where the test goes by those rules. If an existing test already follows the same player flow, add your check to it. Change an old check only where it expects the buggy behaviour, and keep checking everything else it covered. In an integration test, act as the player does, through real input, and never by writing to the save or emitting a signal yourself.
4. Exactly one test may fail without the fix, on its own assertion. A script error does not count. Every other test must pass with and without the fix.
5. Fix the cause and nothing else. Leave refactors, renames and nearby problems alone.
6. Edit only under `scripts`, `scenes`, `resources`, `tests/unit` and `tests/integration`. Edits anywhere else are refused.

You have no shell, so you cannot run the test. A later job runs it without the fix, with the fix, and with the fix reverted. Trace both outcomes by reading before you answer.

Give up when no headless test can fail on the bug, the fix changes what the save file holds, or the fix needs a design decision. That is a normal outcome. Keep `summary` under 120 words: the cause, the fix and anything you could not confirm.
