# Single-node Ubuntu bootstrap — 2 November 2026

CKA Scenario 1 was rebuilt for one Ubuntu VM. The published companion uses `ubuntu-4GB` for headroom and was tested from a fresh session in Chrome after source commit `01cf7fe07bfde1ca2020e71fd66fd2856ef2bbd8` was pushed.

## Published companion

All 16 displayed command blocks matched the book/manual and passed in order. The background setup checked prerequisites only. No solution helper was called. The fresh unsolved verifier returned 1 and the initial browser CHECK stayed on the task. After installation, one Ready `cka01` node, Cilium, CoreDNS, ordinary Pod scheduling, both DNS lookups and real nginx Service HTTP passed. The final direct verifier passed, then the actual CHECK advanced to **Cluster created**. All six automatically delivered assets matched the captured aggregate before and after execution. `published-ubuntu/replay.json` binds each literal command and screenshot separately. The test VM was exited afterwards.

## Standard Ubuntu playground

A separate fresh standard Ubuntu playground (1 CPU, 1.9 GiB RAM) passed the same 16 blocks, real DNS/HTTP and final direct verifier. That official playground has no CHECK button. Only four checker/setup files were manually transferred for validation. The initial transfer added a trailing blank line; exact bytes were transferred again and fingerprinted before the final verifier. This is not automatic delivery evidence for all six assets. Full details are in `plain-ubuntu/replay.json`.

## Evidence scope

These records refresh only the bootstrap lab. The other 32 labs retain 8 October 2026 evidence and byte-equivalence checks. Historical dated records are preserved. `evidence/current/results.json` combines those inputs without calling them a new full-course replay.

`commandSha256` hashes a literal Bash block including its final newline. `proofSha256` hashes PNG bytes. The independent privacy review is recorded in `privacy-check.json`.
