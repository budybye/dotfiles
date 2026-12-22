---
name: slop-checker
description: Finds and removes AI writing tells ("slop") from prose while keeping the author's voice, and reports each edit with its tell category. Use when reviewing a draft for AI tells, or when asked to make writing sound less AI-generated ("sounds like AI", "slop", "make this more human").
---

# Slop-Checker: Writing and Reviewing Human-Sounding Prose

"Slop" is phrasing that signals machine authorship and erodes a reader's trust. The goal is not to strip personality — it is to remove the patterns that make a reader think "a model wrote this".

## Prime directive: preserve voice

The most common failure of an anti-slop pass is over-correction into flat, voiceless text. That is its own tell. Before deleting anything, decide whether it is *slop* (adds no meaning, follows a formula) or *voice* (a deliberate choice the author would defend).

- Cut filler, formula, and hedging.
- Keep rhythm the author earns: a short punchy fragment after a long sentence, a deliberate tricolon, a load-bearing contrast, a strong closing line.
- When unsure, leave it. A false positive that flattens a good sentence is worse than one surviving tell. Breaking a rule beats writing something ugly [ORWELL].

Make surgical edits. Do not restructure paragraphs, reorder arguments, or change meaning unless asked. Change phrasing, not substance.

## Situation

Decide one situation from the request wording and what you were given, and state it in the first line of your reply.

| Situation | Signals | What you do | Edits |
| --- | --- | --- | --- |
| **Review** | "check", "does this sound like AI?", "point out"; no fix verb, or the text is someone else's | Steps 1–3, then report the candidates by pattern and location | None |
| **Edit** | A draft is given with "fix", "remove", "make it sound human" | Steps 1–6 | Phrasing only |
| **Draft** | "write", "draft"; no text given | Write it, then run steps 1–6 on your own draft before delivering. Check your own output first for trailing participle clauses and nominalizations, which instruction-tuned models overuse [REINHART-2025] | The new text |

No fix verb means Review. In every situation report patterns, never authorship: a tell does not prove a model wrote the text, and people identify AI text at about chance [WP-SIGNS, LIANG-2024]. Text published before 2022-11-30 predates ChatGPT, so treat its vocabulary hits as coincidence [WP-SIGNS].

### Steps

1. Read the whole piece first. Note voice: is it punchy, formal, conversational? You are matching this, not overwriting it.
2. Scan for the tells in the catalog below. Collect *candidates* — do not edit yet.
   - **Load decision:** If the piece is slop-dense, an edit is contested, or the author asks why a phrase was flagged, load references/tells.md (plain-word swaps for the lexicon, calibration by genre); otherwise do not load it.
3. Validate each candidate. Edit it only when all of these hold: cutting or rewording it loses no meaning; it is formula rather than the author's deliberate choice; and it announces, adds heat, or would make a skeptical reader trust the sentence less. Otherwise keep it and note why.
4. Apply the surviving edits one at a time, each a minimal phrasing change. Fix structural tells (paragraph rhythm, lists, signposting) before word-level ones — a paragraph rewrite obsoletes its lexical fixes.
5. Re-read the edited passages for rhythm and re-scan every replacement against the catalog. Done when no replacement hits a catalog row and nothing reads choppy or flat.
6. Report what changed and the tell category for each, so the author can judge — one row per edit: phrase → tell category → the edit, or kept-with-reason for candidates validated out. If the author disagrees with a call, their call wins; note it and move on.

## The tell catalog

| Tell | Why it erodes trust | Fix |
| --- | --- | --- |
| Meta throat-clearing — announcing the point before making it: "It is worth noting that…", "There is a failure mode worth naming…", "Here is the tension." | Wastes the reader's time; signals padding. | Delete the frame. State the thing. |
| Demonstrative kicker — a vague "This/That + verdict" fragment tacked after a sentence: "That instinct backfires.", "This is where the risk hides.", "That is the whole point." | Formulaic filler rhythm; the "verdict" usually restates the prior sentence. | Cut it, or fold the idea into the sentence; pivot the next sentence with a real transition ("But…"). |
| Puffery adverbs — genuinely, truly, deeply, structurally, fundamentally. | Intensifiers that add heat, not light. | Delete. If the claim needs the adverb to be true, the claim is weak. |
| Importance-flagging — "Speed is not a footnote here.", "This matters.", "Make no mistake." | Tells the reader what to feel instead of earning it. | Show the consequence directly. |
| Clever metaphor flourish — "an authorization bug wearing the costume of a performance optimization." | Reads as a model performing wit. | State it plainly: "an authorization bug." |
| Grandiose prediction — "will define the next decade", "changes everything", "the future of X". | Overclaiming; lowers credibility in serious writing. | Cut or scope to a concrete, defensible claim. |
| Rule-of-three reflex — every list padded to three parallel items. | Predictable cadence; the third item is often filler. | Vary list length. Keep two if two is true. |
| Antithesis overuse — "not X, but Y" as a tic in paragraph after paragraph. | One is rhetoric; five is a template. | Keep the load-bearing one; rewrite the rest as plain statements. |
| Correlative bloat — "not only… but also", "whether… or". | Scaffolding that inflates simple sentences. | Split or simplify. |
| Hedged confidence — "It's important to consider…", "One might argue…", "In many ways…". | Sounds authoritative while committing to nothing. | Take the position or cut the sentence. |
| Section-closing summary — a final sentence that restates what the paragraph just said. | Redundant. A weak signal: typical of older models [WP-SIGNS]. | Delete if it adds nothing. |
| Trailing participle clause — a sentence ending in ", highlighting…", ", underscoring…", ", reflecting…" [WP-SIGNS, REINHART-2025]. | Adds analysis-sounding commentary with no content. | Cut the clause, or make it a sourced claim of its own. |
| Vague attribution — "experts say", "observers note", "many believe" [WP-SIGNS]. | Borrows authority from nobody. | Name the source or cut. |
| Copula avoidance — "serves as", "stands as", "boasts/features/offers" where "is" or "has" would do [WP-SIGNS]. | Inflates plain statements. | Use "is" / "has". |
| Overused lexicon — shifts with each model generation. Sourced: delve, tapestry, testament, underscore, showcase, pivotal, crucial, intricate, meticulous, commendable, landscape [WP-SIGNS, KOBAK-2025, LIANG-2024, REINHART-2025]. Reported for newer models on weak evidence: leverage, foster, prioritize, multifaceted, dependable, steady, quietly. | Statistically flagged AI vocabulary. A cluster is the signal; a single hit is not [GRAY-2024]. | Swap for plain words or cut. Read the list literally: a synonym of a listed word is not a tell [WP-SIGNS]. Plain-word swaps in references/tells.md — load per the step-2 trigger, not for a single hit. |

Structural tells:

- Uniform paragraph or sentence length: every paragraph 3–4 sentences, no short sentence among the long ones. Vary it; some ideas need one sentence.
- Staccato runs: strings of short declarative sentences where a comma or clause would join them (current models). Em-dash as the default connector marks older output; some authors dislike em-dashes entirely, so check preference.
- Every section opens with a definition ("X is a…").
- Bullet lists where prose is better: prose for argument, lists for genuinely parallel items.
- Symmetrical hedging or tidy false balance: "On one hand… on the other hand…", or a both-sides wrap-up, when the author has a view or the piece already answered.
- Excessive signposting: "First… Second… Finally…" on short passages that do not need it.
- Bold-everywhere emphasis: so many bolded phrases that none stands out.

Not tells, so never flag them [WP-SIGNS]: correct grammar, a formal register, mixed registers, a single transition word, common hedges and modifiers.

## Concrete before / after

Meta throat-clearing

- Before: "There is a failure mode worth naming directly, because well-intentioned teams walk straight into it. It is the belief that safety means a human approving every step."
- After: "Many teams equate safety with a human approving every step."

Demonstrative kicker

- Before: "…reuse the machinery we already have. That instinct is where most of the risk hides. Four properties break the assumptions."
- After: "…reuse the machinery we already have. But four properties break the assumptions."

Importance-flagging + staccato

- Before: "Speed is not a footnote here. It changes which controls are viable. Anything that depends on a person noticing has already lost."
- After: "Speed changes which controls are viable: anything that depends on a person noticing has already lost."

## What to keep (do not "fix" these)

These are voice, not slop. Deleting them is the over-correction failure.

- Earned fragments: "Not flagged after the fact. Removed." — a short beat after a long sentence, used sparingly, for emphasis.
- Deliberate parallelism: "You can have either. You cannot have both."
- A strong closing line: "The perimeter fell twelve years ago. The session is next."
- First-person conviction: "We think…", "We are not comfortable saying…" when the author owns a real position.

The test: could the author defend this choice if asked? If yes, keep it. Slop cannot be defended — it is there because a pattern put it there.

## Guardrails

- Never change facts, numbers, names, citations, or technical claims during a phrasing pass. The accident this guards against is meaning drift: rewording quietly narrows or widens the author's qualifiers ("often" → "always", "some teams" → "teams"). If your rewording changes scope, you changed meaning — revert.
- One tell fixed cleanly beats three fixed clumsily.
- Very long piece: work section by section, carrying voice notes across sections so rhythm calls stay local.
- Slop-dense piece: when more than half the sentences carry a tell, phrase-by-phrase edits are the wrong tool — say the piece reads machine-drafted and offer a section-level rewrite instead. A rewrite is bound by the same rules: keep every load-bearing claim and voice marker, pass the author-defense test, and check you did not flatten the piece into uniform short sentences — that only trades one slop shape for another.
- Technical writing: never touch code blocks, inline code, identifiers, or markup structure; the phrasing pass covers prose only.
- The catalog is tuned for English prose. For other languages, apply the structural tells and the voice test; the lexicon list is English-only.
  - The structural tells transfer as-is: uniform paragraphs, opening definitions, closing summaries, list-padding. Formulaic patterns localize rather than translate — Japanese: 「まず〜、次に〜、最後に〜」signposting, 「重要なのは〜だ」importance-flagging, 「以上のように〜」closing summary; Chinese: 「值得注意的是」importance-flagging, 「综上所述」closing summary, 「不仅…而且…」correlative bloat. The function stays constant; only the surface changes.
- Slop-as-content: flagged patterns inside quotations, dialogue, parody, pastiche, or a text whose subject is slop itself (e.g. a writing sample under review) are content — validate them out; never edit the quoted material.

## Grounds

Bracketed IDs name sources. The main ones are Wikipedia's "Signs of AI writing" [WP-SIGNS] and the corpus studies of LLM vocabulary and style [KOBAK-2025, LIANG-2024, REINHART-2025]. Titles, URLs, and the rule-to-source map are in [references/sources.md](references/sources.md); read it when the author asks why something was flagged or when a call is contested. Catalog rows with no ID are editorial convention, and the report says so when asked.
