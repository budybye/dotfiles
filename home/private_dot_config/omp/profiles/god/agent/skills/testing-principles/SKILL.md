---
name: testing-principles
description: Behavior-focused testing principles for writing, reviewing, or pruning tests in any language; examples use Vitest/Jest/Testing Library. Use when choosing unit/integration/smoke/E2E boundaries, consolidating over-split suites, auditing a whole suite (全テスト見直し, テスト削減・統合), or handling console and side-effect assertions. Not for the red-green TDD loop or test-runner API lookups.
---

# Testing Principles

Use **contract-first** tests: identify observable behavior, choose the smallest test level that proves it, then keep setup, actions, assertions, and side effects in one legible workflow.

## Situation

Decide one situation from the request wording and the repository state, and state it in the first line of your reply.

| Situation | Signals | First move | Edits |
|---|---|---|---|
| **New** | No test covers the behavior; "write tests", "add a test" | List the behaviors, then pick the smallest level that catches each (Test-level choice) | Add tests; leave existing tests unchanged |
| **Change** | Tests exist and must change: failing, flaky, slow, over-split; "fix", "reduce", "consolidate" | Classify the change (below) before touching a test | Yes |
| **Review** | "review", "audit", "what do you think"; no fix verb, or "don't change" | Suite audit steps 1–2, then report each finding with `path:line` and the rule it breaks | None |

No fix verb means Review. When wording and repository state disagree, the state wins (asked to "add tests" where tests already cover the behavior → Change).

Classify a Change first [SWE-BOOK ch. 12]:

- **Pure refactoring** → tests stay unchanged. Having to edit them means they are coupled to the implementation; fix that coupling.
- **New feature or bug fix** → add tests; existing tests stay unchanged.
- **Behavior change** → update the tests that pin the old behavior.
- **Flaky test** → find the root cause (async wait, concurrency, order dependency) and fix it with a condition wait or state cleanup. A rerun, skip, or longer timeout is a workaround, not a fix [FLAKY].

## Workflow model

Model each test on a **manual tester's workflow**, not on assertion count.

- One user-facing workflow or state transition → one top-level `test(...)`.
- **Single Arrange** per test; multiple Acts and Asserts are fine when the sequence itself is the behavior under test [LONGER-TESTS]. The test name still states one behavior without "and" [SWE-BOOK ch. 12].
- Keep intermediate-state assertions inside the workflow that produces them rather than splitting one assertion per test. Make each assertion identifiable when it fails: a distinct matcher or a message, never a row of look-alike asserts [XUNIT].
- Re-render the same component for prop updates inside one test; do not mount it twice in the same test for separate concerns.

## Test-level choice

Choose the smallest level whose failure class covers the risk under test:

| Test level | Failures only this level catches |
|---|---|
| Unit | Wrong results from pure logic or isolated handlers |
| Integration/server | Miswired interaction across real local boundaries — persistence, middleware, handlers |
| Smoke / contract | Transport, auth, or session failures invisible in-process |
| E2E | Browser-only failures: rendering, navigation, real input |

Keep E2E to a few important happy paths. Add a slower test only when its boundary catches a failure the smaller test cannot observe.

## Test design

- Name intent plainly, including expected behavior: `auth handler returns 400 for invalid JSON`.
- Split independent contracts into separate tests; combine assertions when they depend on the same rendered object, request, response, or state transition.
- Inline setup per test so tests share no mutable state; build factories that return ready-to-run objects; use `using`/`Symbol.dispose` only when cleanup is real.
- Start from observable contract; keep tests offline with local fakes and fixtures, not public internet or third-party services.
- Assert structured output, user-visible outcomes, or stable public contracts; incidental prose (tool descriptions, usage hints, warnings, configuration strings) is an unstable contract.
- Keep test bodies free of logic (loops, conditionals, built-up strings) and write expected values as literals [SWE-BOOK ch. 12].
- Test runtime behavior; leave what the static type checker already guarantees to the type check.
- Add regression tests when failure is plausible and the flow justifies maintenance cost — not bug histories whose contract value has lapsed.
- Delete or merge **low-signal tests**: tiny wrappers, magic-number asserts, impossible edge cases, and suites that only duplicate what a shorter workflow test already proves. More green checks ≠ more confidence; smell-laden tests are harder to understand [SMELLS].

## Console output

When the project guards console output in global test setup, unexpected `console.error` and `console.warn` should fail tests unless explicitly handled. Keep allowlists narrow so unrelated regressions stay visible. If the project has no guard, assert the console output your test expects and leave global setup unchanged unless asked to add a guard.

When logging is part of the contract, assert it with the project's exported spies:

```ts
test('retries on 429', () => {
  consoleWarn.mockImplementation(() => {}); // console spy exported by the project's test setup
  retry(request);
  expect(consoleWarn).toHaveBeenCalledWith('http.retry', expect.any(Error));
});
```

Prefer stable first-argument tags plus `expect.any(Error)`; assert call count when deterministic.

When the guard fails a test, classify the failing tag before silencing it:

| Failing output is | Action |
|---|---|
| Contract logging | Assert with the project's `consoleError`/`consoleWarn` spies as above |
| Expected incidental noise | Use the project's allowlist helper with exact expected message tags |
| Known runtime/tooling noise | Use the project's scoped runtime-noise silencer, if one exists |
| None of these | Investigate — an unexpected warning is often the regression the guard exists to surface |

## Side-effect sinks

When global test setup mocks a side-effect sink (audit log, metrics, analytics), import the shared spy and assert expected events, including `not.toHaveBeenCalled()` when no event is expected. Assert the spy only when the side effect itself is the contract; otherwise assert the resulting state [SWE-BOOK ch. 13].

When testing the real pipeline, opt out with `vi.unmock()` (Vitest) or `jest.unmock()` (Jest) on the **same module id the setup file registered** — read the setup file or spy module comment for the exact path/alias.

When overriding other exports from that module, declare a local `vi.mock(...)` / `jest.mock(...)` and route the sink function back through the shared spy so per-test assertions stay consistent.

## Suite audit

Use when asked to review all tests, reduce the test count, or raise suite quality. Goal: **fewer, higher-signal tests that are easier to maintain** — never fewer contracts covered.

If the `full-review` skill is installed, classify with the fuller smell table in its `test-audit.md`. That file defers deletions to a list; when the user asked to reduce tests, apply them as below instead.

1. **Inventory**: list test files by level, count tests, note runtime and flaky or order-dependent ones.
2. **Classify** each test: keep, merge, rewrite, or delete. Smells: hand-invented (not real-shaped) test data, mocks of your own modules or mock-only assertions, tests mirroring the implementation or test-only code in prod, the same contract proven at several levels, stale bug histories and removed features, shared mutable state / sleeps / real clock or network.
3. **Apply** (Change only) in that order. Merge before delete; delete only what no remaining test needs.
4. **Spot-check** (Change only): for 2–3 merged or deleted contracts, break the behavior briefly and confirm a remaining test fails [MUTATION]. Revert the break.
5. **Report**: counts before/after, what merged or was deleted and why, remaining gaps. In Review, report the classification with `path:line` evidence and stop.

## Running tests

Use the project's documented test command for the boundary you changed. Prefer targeted file or project paths when diagnosing failures — broad patterns often pull in slow smoke or E2E suites unrelated to the change.

## Completion check

Before finishing a test change, verify:

1. Each test's level is justified by the boundary it observes.
2. Console and side-effect assertions are made or explicitly allowlisted.
3. The appropriate project test command ran for the changed boundary; if unavailable, document a targeted substitute.
4. Each new or rewritten test was seen failing with its behavior broken or absent.

## Grounds

Bracketed IDs name sources. The main ones are *Software Engineering at Google* chapters 11–13 [SWE-BOOK], the Google Testing Blog on test sizes and end-to-end tests [TEST-SIZES, E2E], Kent C. Dodds on workflow tests [LONGER-TESTS], Meszaros's test smells [XUNIT], and the flaky-test and mutation-testing studies [FLAKY, MUTATION]. Titles, URLs, and the rule-to-source map are in [references/sources.md](references/sources.md); read it when asked why a rule holds or when a rule seems not to fit. Rules listed there as convention have no source.
