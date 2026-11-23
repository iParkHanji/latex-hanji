---
title: Where a rule sits
subtitle: The Markdown path through latex-hanji
series: Illustrative sample — numbers are not from a real run
author: Kay Park
date: 2026-11-23
version: v0.1
license: MIT
bibliography: references.bib
abstract: |
  The same sample as the LaTeX article, shortened, written in Markdown and
  converted with pandoc and the hanji-blocks filter.
metrics:
  - value: "+31 pp"
    label: clean diffs
  - value: "12"
    label: turns it held
meta:
  - key: Source
    value: Markdown
---

# The rule as written

A rule in an instruction file competes with everything else the agent reads.

::: {.prompt label="STYLE.md · 87 tokens"}
Keep diffs easy to review. Where you can, try not to reformat code your change
does not touch, and save unrelated clean-ups for a separate commit.

- Name things after what they hold.
- 리뷰어가 읽을 변경만 남긴다. 정리 작업은 따로 커밋한다.
:::

# What the agent did

::: userturn
report.py에서 반환 타입 하나만 고쳐 줘.
:::

::: assistantturn
I changed the return type and will run the formatter to keep the file consistent.
:::

::: toolcall
```
fmt src/report.py
```
:::

::: {.toolresult badge="← OK · 1 file"}
```
reformatted src/report.py
213 lines changed
```
:::

::: {.finding title="Distance"}
The rule had been read, but it sat several tool results back.
:::

# Rewriting it

::: comparison
:::: {.before label="v1 · prose"}
Keep diffs easy to review. [Where you can, try not to reformat untouched code.]{.removed}
::::
:::: {.after label="v2 · trigger"}
Before formatting, [pass only the line ranges you changed]{.added}.
::::
:::

::: {.caveat title="When the user asks"}
A whole-file format is sometimes the request; the trigger says so.
:::

| Variant | Rule tokens | Clean diffs |
|:--------|------------:|------------:|
| v1 · prose, middle | 87 | 58% |
| v2 · trigger, by the tool | 33 | 89% |

: Two versions of one rule (illustrative).

The figures in the LaTeX sample are drawn with pgfplots [@pgfplots].

```python
def clean(diff, required):  # 고친 줄 밖을 건드리지 않았는가
    return diff.lines <= required.lines
```
