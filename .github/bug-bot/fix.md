# Task: fix the bug

The diagnosis below was made by an earlier stage. Write a proof test that fails because of the bug, the narrowest fix that makes it pass, and the tests the fix should leave behind.

1. Check the diagnosis against the code before you rely on it. If the cause is wrong or unclear, set `outcome` to `gave_up` and say why.
2. Read `tests/TESTING.md`, `CODE_STYLE.md` and `BEST_PRACTICES.md` in the repository, then the `test` and `code-style` skills.
3. Write the proof as one test function in a new script, `tests/integration/test_zz_bug_proof.gd`. It shows the bug however rare the case, using only code that exists before the fix. A later job uses it to prove the fix, and it stays out of the pull request. The fix must not mention it.
4. The proof fails without the fix on its own assertion. A script error does not count. Every other existing test passes with and without the fix.
5. Fix the cause and nothing else. Look for the simplest version before you settle: a fix that adds a variable may not need it. Leave refactors, renames and nearby problems alone.
6. Leave tests behind by the `test` skill's rules. When the fix's rule lifts out into a pure function, lift it and write unit tests. Add to an integration test only where it already covers that main flow, acting as the player does through real input. When neither fits, leave no test and say so.
7. Never weaken a test. Change an old check only where it expects the buggy behaviour, and keep checking everything else it covered.
8. Edit only under `scripts`, `scenes`, `resources`, `tests/unit` and `tests/integration`. Edits anywhere else are refused.

You have no shell. The `run_tests` tool is the one way to run code: it runs the suite with the proof alone, with the fix and its tests, and with those taken out again, then holds the fix to the repository's commit checks. Trace each outcome by reading first, because its runs are limited. Use it before you answer, correct what it reports, and answer `fixed` once it says the fix is proven and breaks no code rule. If the runs end first, then answer with what you have. A later job makes the same checks and has the final say.

Give up when no headless test can fail on the bug, the fix changes what the save file holds, or the fix needs a design decision. That is a normal outcome.

Set `change` to what the fix does, as a lowercase instruction such as `start the volley counter when bought`. It becomes the pull request's title, so use at most 45 characters, with no digits or symbols.

`headline` and `bullets` become the pull request's description. Set `headline` to one sentence on what the fix changes, such as `Let a court ball be picked up through an empty shop slot.` Set `bullets` to at most five sentences, each naming one change in the past tense, such as `Made a slot with no ball ignore the mouse.` Each sentence starts with a capital letter, ends with a full stop and is at most 150 characters. It holds only letters, spaces, commas, full stops, apostrophes and hyphens, with no digits. A code name may sit in backticks, such as `` `ShopSlot` `` or `` `_input()` ``. A sentence that breaks these rules is left out of the description.

Keep `summary` under 120 words: the cause, the fix, the tests left behind and anything you could not confirm.
