---
name: manage-docs
description: >-
  Project documentation without fabricated facts. Bootstrap a minimal docs/ plus AGENTS.md from
  code, CI and manifests; Sync README and docs quotes to runtime facts after a change or release
  (docs drift, stale README); Add-topic for one file such as DESIGN.md, REVIEW.md, pattern or
  maintenance; Reorganize existing docs on request (merge, dedup, rename, move, split); Review
  docs against code read-only and report the drift.
  Not for tutorials, changelogs, prose-only rewrites, or README copywriting.
---

# manage-docs

## Read this first (canonical)

Before writing: intent or runtime? which file owns it? evidence this session?
Uncertain → omit. Empty or wrong files become the next session's source.

Asked *why* the docs are split this way → read [`references/background.md`](references/background.md). Every other `references/` file loads at the pointer inside the route that needs it.

### Terms

- **Runtime source** = code / CI / manifest (commands, defaults, deps, public surface). **Intent source** = `docs/` + DESIGN / ROADMAP (what to ship, duties, appearance). docs quote runtime; docs never become it.
- **Unknowns**: no owner or source → do not write; list in the report. **Gaps**: same axis, two sources disagree (two CIs, two schemas) → write neither; report both.
- **drift**: runtime vs intent disagree on one fact → code wins; patch the quote, or record it in `docs/problems.md` (if that file is absent, list it under Drifts in the Report). Not **Gaps** — that would freeze a stale quote as a second runtime source.
- **blocked**: cannot pass Verify or cannot read a required path → report what failed and stop. Do not continue the route or invent files.
- **navigation fails**: after the documented reading order (`AGENTS.md` → matching `docs/*`, else README → `docs/`), the reader cannot name one owner, one source, and one entry — or two files claim the same axis. Size alone does not count.
- **change set**: what the user named, or the PR / session diff. Absent both, Sync is Full.

### Deciding the source

- Commands: **CI > manifest scripts/targets > source comments**. CI is what actually runs.
- Defaults: **code / schema > README samples** (README mismatch → patch the quote).
- Dependencies: **lockfile / manifest > docs**.
- Silent / no owner → **Unknowns**. Same axis, still two sources → **Gaps**.

### Placement (purpose, not audience)

- **Entry**: `README`, `CONTRIBUTING`. Door only. Runtime quotes only (install, commands, flags, deps, samples); match Facts or report per Terms. Intent does not live here; leaks → move or **drift**.
- **Intent**: `docs/`, DESIGN, ROADMAP.
- **Facts**: code / CI / manifests.
- **Exploration**: `AGENTS.md` only. Short bans, reading order, and build/test command quotes. The commands are runtime quotes and follow the Sync table like README [AGENTS-MD].
- **Review guidance**: `REVIEW.md` only. Scrutiny areas, ignore list, review language; links to `docs/` over restatement.

Humans and agents read every file. "Root = entry + docs/ = intent" is default, not required. Single-layer docs or no AGENTS: keep placement; do not invent a catalog. Cannot decide → stop and ask. Non-interactive: **blocked**, because a guessed layout is coverage.

---

## Router (first match; never mix)

Mixed routes produce create+sync in one pass and leave both trees wrong.

**No `docs/`:** a named file or "add pattern.md" is Bootstrap (row 2), not Sync or Add-topic; row 1 still wins first. Sync cannot invent a tree. Add-topic is a leaf. Exception: a runtime-quote fix (command, flag, dep, install step) to a named existing README / CONTRIBUTING creates nothing, so it stays Sync Targeted (row 4).

| # | Signal | Route | Mix / tie-break |
|---|---|---|---|
| R | "review", "audit", "check only", "report", "don't change"; no write is asked for | **Review** | wins over every other row: nothing is written |
| 1 | Prose only / cosmetic rebuild of existing docs into this catalog | **Stop** | prose only + no `docs/` → this row |
| 2 | No `docs/` (init / spec-only / missing README / add a row but no tree), unless the ask is only a runtime-quote fix to a named existing README / CONTRIBUTING or a structural change among those two | **Bootstrap** | even one `docs/` file → never this row; named file + new contract row with no `docs/` → this row |
| 3 | Named structural change to existing docs (merge / dedup / rename / move / split); `docs/` exists, or the named files are root docs | **Reorganize** | structural verbs win even when phrased as catalog alignment |
| 4 | Named **existing** `README` / `CONTRIBUTING` or one docs path; `docs/` exists, or README / CONTRIBUTING runtime-quote fix with no `docs/` | **Sync Targeted** | named file + this change shipped → this row; + a new contract row with `docs/` → this row, report the row as not done |
| 5 | One contract row with a reason (UI → DESIGN, quality gate → pattern, review guidance → REVIEW.md, test matrix → testing, threats → security); **`docs/` exists** | **Add-topic** | |
| 6 | Reconcile every quote / release or all manifests, with no change set | **Sync Full** | release / everything **+** a named change set → row 7 |
| 7 | This change, PR, or session shipped; no filename | **Sync Post-ship** | tie vs 4: named file → Targeted, else this row |
| 8 | Ambiguous | Fallback | interactive: one question, create from nothing or sync facts? Non-interactive: **blocked** |

**Example (row 8 boundary):** "docs feel stale," `docs/` exists, no named file, no change set → row 6 (Sync Full), not row 8. Row 8 is only when create-vs-sync is itself undecidable.

After a router row wins, **run only that section**: Review / Bootstrap / Sync (Targeted, Full, Post-ship) / Reorganize / Add-topic. Stop is row 1 and Fallback is row 8; neither has a section. State the row and the signal that chose it in the first line of the report.

In plain terms: nothing exists yet → Bootstrap (初期設定); something exists and must change → rows 3–7 (修正); read-only → Review (レビュー). The row order is this skill's convention; the sources below back the individual routes, not their ranking.

| State | Do |
|---|---|
| Path unreadable / permission | **blocked** (path + failure). Do not invent files. Interactive: another path or access? Non-interactive: stop. |
| Relative link missing | **blocked**. Interactive: intended target? Else drop the link. |
| External URL | not a source. Pointer OK in `references.md`. Dead link → **Unknowns**, not **Gaps**. Do not fetch as owner. |
| Partial `docs/` (e.g. only requirements) | not Bootstrap; Sync or Add-topic |
| Two entry files (e.g. README.md and README.rst) both claim runtime facts | patch both quotes to the runtime source; no runtime source → **Unknowns** |
| Owner and source disagree | **drift** (Terms): code wins |
| Expected CI missing | this turn needs commands (README already quotes them, or user asked to sync commands) → **blocked**; otherwise omit as **Unknowns**. Do not guess the command. |
| Owner missing | user asked for that file/row → **blocked** (one question if interactive); otherwise **Unknowns** |

---

## Catalog

Bootstrap, Add-topic, or Reorganize: read [`references/catalog.md`](references/catalog.md) in full before creating, naming, or moving any file. It holds the Minimal profile (the three default files and the conditions that add more), the File contract (what each file owns and what it does not), and the block to write into `AGENTS.md`.

---

## Bootstrap

README/spec only → interview until every Minimal-profile file has an owner and a source, or is listed under Unknowns. Otherwise read evidence first, then ask only about Unknowns.

**Interview (2-3 at a time):** source for commands / defaults / public surface; owner per topic.

**Evidence:** every present manifest (`package.json`, `Cargo.toml`, `pyproject.toml`, `setup.py`, `go.mod`, `pom.xml`, `build.gradle*`). No `||` first-one. Monorepo: root vs package. README / AGENTS / CI if present. No `find | head` (later files can be the real source). Unlisted stack → its real manifest/CI.

**Example:** "Rust CLI, no docs, initialize." `Cargo.toml` + CI, no README → row 2. Read `cargo test`/`clippy` from CI, deps from the manifest. One question for unknown owner. Three files only; skip product/pattern. Report Skipped + Unknowns (release owner).

---

## Sync

Does not create `docs/` (that invents intent while quoting runtime). **Full** = every row in the table. **Post-ship** = rows the change set touched. **Targeted** = named file + its source. Read the runtime source, then patch only mismatches in the quote column. A **drift** in a `docs/` quote: patch it to match runtime; if the intent itself may be wrong, record it per **drift** (Terms) and leave the intent untouched. No mismatch → "no drift" and stop. One topic unless a batch was requested or the route is Full or Post-ship.

| Runtime source | Extract | Quote (runtime axis; mismatch → patch) | Intent quote (Terms **drift**) |
|---|---|---|---|
| manifest | scripts, deps, entry, published artifacts | README / CONTRIBUTING install & deps | — |
| CI | test/lint/build commands | README / CONTRIBUTING / AGENTS.md commands | — |
| code / schema | runtime defaults, public surface | README flags/samples | `docs/` that restates the same facts |
| config template | values people copy | README samples | — |
| source layout | module roles | README map | architecture; names in directory.md |

Monorepo: root README ↔ root manifest; package README ↔ that package. A package's own `AGENTS.md` is that package's entry (the nearest file wins [AGENTS-MD]); sync it against that package. Root scripts copied into every package make a wrong command canonical (NEVER). Polyglot: command source is the CI job that actually runs. Picking a "main language" is a silent Gaps resolution.

**Example:** "added `--dry-run` and one dependency, sync docs," no filename → row 7. Read sources; patch only README deps + flag (runtime quotes). `--dry-run` default false in code and true in `docs/` → **drift** (Terms). Report: Scope=post-ship / sources / patched=README, docs quote / drifts=--dry-run / Gaps=none.

---

## Review

Read-only. Run the Sync comparison (Targeted when a file is named, else Full) and report instead of patching: every drift as claim → source path, plus Unknowns, Gaps, and files with no owner or a stale freshness date [SWE-DOCS]. Change no file. Done when every row of the Sync table has been compared or is listed as not checked.

---

## Reorganize

Named structural change to an existing tree — merge, dedup, rename, move, split — on explicit request; `docs/` exists, or the named files are root docs. Cosmetic re-cataloging on the agent's own initiative stays row 1 **Stop**.

- Ownership survives the move: same decision, new home. Renaming onto catalog names is the user's call, never the agent's.
- Facts do not change during a move; runtime quotes still follow the Sync table.
- Dedup: one fact, two files → owner per Placement; the loser becomes a link or dies. Two-runtime-source conflicts stay **Gaps**; do not silently pick.
- Clean cutover: every reference to a moved / merged / renamed / deleted file updates in the same pass (indexes, related-docs lists, cross-links); grep-verify zero stale links before reporting.
- Split only at a contract boundary with owner and source, per [`references/bloat.md`](references/bloat.md).
- Decision records (`docs/adr/` or equivalent) stay as they are: keep the numbers, never merge or delete one, mark a replaced decision superseded and link its replacement [ADR].

**Example:** "merge setup.md into architecture.md, rename test.md to testing.md" → row 3. Content moves under the surviving owner's headings, every link updates, the emptied file dies, report ownership decisions + Gaps.

---

## Add-topic

One contract row, owner + source, **and `docs/` already exists**. Keep existing filenames and write only the one new contract file; a rename steals ownership and looks like Bootstrap.

`DESIGN.md` or `ROADMAP.md` (here or Sync Targeted) **and** the user asked for its structure → read [`references/design.md`](references/design.md) or [`references/roadmap.md`](references/roadmap.md) in full first. Without a structure request, write only what is seen/operated (DESIGN) or dated and owned (ROADMAP), from evidence read this session.

**Example (ok):** "added a UI, record the design," `docs/` exists → row 5 → one `DESIGN.md`. Do not touch architecture duties.

**Example (no):** "add pattern.md," no `docs/` → row 2, never row 5. After three files, Minimal profile decides pattern.md.

---

## Verify (all that apply, or not done)

- Every written claim traces to a path read this session; else delete or Unknowns
- Links: State table (relative missing vs external)
- Bootstrap: Skipped + why; if README was touched, AGENTS / docs remain reachable
- Sync: no out-of-scope prose; no code/config edits unless asked
- Add-topic: new content matches contract Role only; nothing from that row's **Does not** column
- Reorganize: facts unchanged in moves; every ownership decision listed; zero stale links after cutover
- Review: no file changed; every reported drift names both the doc line and the runtime source

Failed item → **blocked**: which check, truth vs docs, human must choose?

## Report

- **Review**: drifts (claim → source) / Unknowns / Gaps / not checked. Nothing patched
- **Stop**: Stopped (reason)
- **Bootstrap**: Created / Skipped (why) / Sources+owners / Unknowns
- **Sync**: Scope (`full` \| `targeted` \| `post-ship`) / sources read / Files patched / Drifts fixed or recorded / Gaps
- **Add-topic**: Created (path) / Skipped (why) / source+owner
- **Reorganize**: moved / merged / renamed / deleted / links updated / ownership decisions / Gaps
- **Trace**: claim → source path

## Grounds

Bracketed IDs name sources. The main ones are *Software Engineering at Google* chapter 10 on documentation ownership, single sources and freshness [SWE-DOCS], Diátaxis on never creating empty structure [DIATAXIS], the AGENTS.md convention [AGENTS-MD], Write the Docs on docs-as-code [DOCS-AS-CODE], and Nygard's decision records [ADR]. Titles, URLs, and the rule-to-source map are in [`references/sources.md`](references/sources.md); read it when asked why a rule holds or when a rule seems not to fit the repository.
