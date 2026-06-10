# veloscript_core

`veloscript_core` is a low-RAM browser micro-JS runtime written in V.

It executes a policy bounded DOM activation subset and emits host-owned DOM
operations. Wider compatibility belongs to the canonical VeloScript single
runtime contract.

Current v0.1.0 goals:

- no external JavaScript engine dependency in the shell process
- strict source, step, timer, and DOM budgets
- host-owned DOM snapshots and mutation records
- deterministic parsing and evaluation for small browser scripts
- reusable V module for `vbrowser_ai`, `veloscript`, and future low-RAM apps
