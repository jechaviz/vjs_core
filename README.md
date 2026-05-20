# veloscript_core

`veloscript_core` is a low-RAM browser micro-JS runtime written in V.

It is intentionally not a full JavaScript engine. It executes a small, policy
bounded DOM activation subset and emits host-owned DOM operations. Full
compatibility remains a job for a cold fallback engine such as QuickJS.

Current v0.1.0 goals:

- no QuickJS or V8 dependency in the shell process
- strict source, step, timer, and DOM budgets
- host-owned DOM snapshots and mutation records
- deterministic parsing and evaluation for small browser scripts
- reusable V module for `vbrowser_ai`, `veloscript`, and future low-RAM apps
