---
title: Verbatim turns in Markdown
---

::: toolcall
```
echo ${HOME} && awk '{print $1}' notes.txt
find . -name '*.tmp' -exec rm {} \;
```
:::

::: toolresult
```
$ ls -1
first-line
second-line
```
:::
