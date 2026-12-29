---
name: suno-song
description: Write a song for Suno as a one-line style prompt plus section-tagged lyrics built on a chantable hook. Use when the user wants a song, rap, or anthem to generate in Suno, or wants a Suno song revised.
---

# suno-song

## Situation

State the situation in one line before the title; for a new song, the same line names the genre, language, mood and length you chose.

| Situation | Signals | What you do |
| --- | --- | --- |
| **New song** | A topic; no earlier output | Output the title and both blocks |
| **Revise** | Feedback on a song already written ("faster chorus", "more Japanese in verse 2") | Change only what was named and output the title and both blocks again. Add one plain-language instruction the user can give Suno to edit just that line or section [SUNO-V6] |
| **Lyrics supplied** | The user pastes lyrics | Keep them word for word; add the tags and the style prompt. If someone else wrote them, say that using them needs that person's permission [SUNO-LYRICS] |
| **Instrumental** | No vocals wanted (BGM, jingle) | Output the title and the style prompt; put only section tags in the lyrics block and tell the user to turn on Instrumental [SUNO-CUSTOM] |

## Output

Output a `Title: …` line, then exactly two blocks, both in code fences so they paste cleanly into the Title, Styles and Lyrics fields of Suno's Custom mode [SUNO-CUSTOM].

1. Style prompt (one line, most important tags first): genre + sub-genre, tempo, key instruments, vocal character
   (rap/sung/toasting, call-and-response, gritty/airy), mood, production words.
2. Lyrics with section tags on their own lines: [Intro] [Verse 1] [Pre-Chorus] [Chorus] [Drop] or [Break]
   [Verse 2] [Bridge] [Final Chorus] [Outro].

After the blocks, add the setup notes that apply: choose the singer's gender with Vocal Gender under Advanced
Options, not in the style line [SUNO-VOICE]; set the Variety slider to 0 to keep the style tags as written [SUNO-V6].

## Rules
- One short chantable hook; repeat it in every chorus and the outro. If the user gives a phrase, use it word for word.
- English lines: 6 to 10 syllables, end rhymes in pairs. Ad-libs and crowd shouts in brackets: (Hey!) (Let's go!).
- Use concrete pictures from the topic, not generic words. Use the genre's slang lightly.
- Songs about family or kids: warm, age-appropriate, and true to what the user said.
- Japanese songs: natural Japanese; match line lengths in morae within a section; end rhyme is optional; romaji only if asked.
- No artist names, real song titles, brand slogans, or trademarked terms: Suno may refuse to generate them [SUNO-MODERATION].
- If Suno rejects a line, replace the flagged phrase with a plain one of the same rhythm and keep the rest.
  Example: いただきます -> さあ食べようぜ.
- Public or company songs: no prices, no market numbers, no claims that could be wrong.
- Before output, check that every tag sits on its own line and that the hook rule holds. For supplied lyrics, change nothing; mention a missing hook in one line after the blocks. An instrumental needs no hook.

## Defaults
Given only a topic, choose genre, language (the user's), mood and length yourself. Ask only when there is no topic
at all.

## Iterate
After the blocks, add one line asking the user to generate once or twice in Suno (each run makes two songs
[SUNO-V6]) and reply with what to change.

## Grounds
- SUNO-MODERATION: Suno Help, "Does Suno moderate songs?" https://help.suno.com/en/articles/3198209
- SUNO-CUSTOM: Suno Help, "Android Create: Custom Mode" https://help.suno.com/en/articles/3726721
- SUNO-VOICE: Suno Help, "Can I choose the gender of the singer in my song?" https://help.suno.com/en/articles/10153473
- SUNO-V6: Suno Help, "v6 FAQ" https://help.suno.com/en/articles/13924481
- SUNO-LYRICS: Suno Help, "What if someone else wrote lyrics in my song?" https://help.suno.com/en/articles/2478529

Community practice with no official Suno documentation (checked 2026-12-04): the section tags, the one-line style
prompt, the syllable range, and the hook rule. Say so if the user asks where a rule comes from.
