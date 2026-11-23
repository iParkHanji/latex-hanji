---
title: Where a rule sits
subtitle: The Markdown path through the hanji theme
series: Illustrative sample
author: Kay Park
date: 2026-11-23
version: v0.1
repository: github.com/iParkHanji/latex-hanji
agenda: true
---

# The rule

## The rule as written

::: {.prompt label="STYLE.md · 87 tokens"}
Where you can, try not to reformat code your change does not touch.
:::

::: {.finding title="Distance"}
The rule sat mid-file, far from the formatter's notes.
:::

## What the agent did

::: userturn
반환 타입 하나만 고쳐 줘.
:::

::: toolcall
fmt src/report.py
:::

::: toolresult
213 lines changed
:::

# The rewrite

## Before and after

::: comparison
:::: {.before label="v1"}
Keep diffs easy to review. [Try not to reformat untouched code.]{.removed}
::::
:::: {.after label="v2"}
Before formatting, [pass only the changed line ranges]{.added}.
::::
:::

## Numbers (illustrative)

| Variant | Clean diffs |
|:--|--:|
| v1 · prose | 58% |
| v2 · trigger | 89% |
