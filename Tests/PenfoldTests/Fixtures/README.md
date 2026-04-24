# Fixtures

This directory contains test fixture files for the Penfold test suite.

## Structure

```text
mmd6/      — Sourced from the MultiMarkdown-6 test suite
              (https://github.com/fletcher/MultiMarkdown-6/tree/master/tests/MMD6Tests)
              Run: multimarkdown --to=html input.mmd > input.html for each fixture.

custom/    — Library-specific edge cases (math, strikethrough, highlight, etc.)
```

## Setup

Install the MultiMarkdown CLI:

```sh
brew install multimarkdown
```

Then generate expected HTML for each .mmd fixture:

```sh
for f in mmd6/*.mmd; do multimarkdown --to=html "$f" > "${f%.mmd}.html"; done
for f in custom/*.mmd; do multimarkdown --to=html "$f" > "${f%.mmd}.html"; done
```
