# btc-pq-antt

Minimal, executable [AnTT](https://github.com/anthropics/rattle/tree/main/antt) models comparing an unkeyed vs. key-bound multi-key SHRINCS state store (BIP-363).

Live field notes, benchmarks, and follow-up proofs are posted first on X at [@quantum_ket](https://x.com/quantum_ket).

> **Status notice**: Rattle and AnTT are experimental, unmaintained research previews with known soundness holes, not for production use. This repository is a small educational specification experiment.

## What this demonstrates

A formal proof checker only verifies the specification you wrote, not unstated security assumptions (see the spec-review discussion in [anthropics/rattle#24](https://github.com/anthropics/rattle/issues/24)).

We model the multi-key state synchronization issue from `bip-0363/docs/state.md` discussed in [bitcoin/bips#2407](https://github.com/bitcoin/bips/pull/2407) and addressed by [SHRINCS/shrincs-bip#198](https://github.com/SHRINCS/shrincs-bip/pull/198) (commit `748eae4` in `bitcoin/bips#2407`):

1. **`src/NaiveState.antt` (missing `key_id` binding)**:
   - Proves local single-key signing always advances the counter (`s.ctr < (sign_step s).ctr`).
   - Proves monotone sync preserves the lower bound when `local.ctr <= incoming.ctr`.
   - Passes `antt check` with 0 errors (`9/9 declarations admitted`), while **also** admitting a concrete counterexample (`cross_key_overwrite_rolls_back`) where syncing Key B (`ctr = 1`) into Key A (`ctr = 5`) rolls Key A back to leaf `1`, causing one-time WOTS+C leaf reuse.
2. **`src/BoundState.antt` (explicit `key_id` binding)**:
   - Binds every counter record to its `key_id` and requires proof terms for both `incoming.key_id ≡ local.key_id` and `local.ctr ≤ incoming.ctr`.
   - Valid same-key monotonic updates pass `antt check` cleanly (`14/14 declarations admitted`).
3. **`negative/Lib.antt` (illegal cross-key overwrite rejected at type-check time)**:
   - Attempts to sync Key B (`key_id = 2, ctr = 8`) into Key A (`key_id = 1, ctr = 5`). Even though the counter alone (`5 <= 8`) is monotonic, `antt check` rejects it immediately with:
     `TypeMismatch: expected Path ℕ 2 1, found Path ℕ 2 2`.

## Quick reproduction on macOS (Apple Silicon)

Full Rattle compiler bootstrapping requires x86-64 Linux (AVX2, 32 GiB RAM, 4-6 hours). AnTT itself is pure Rust and builds natively on macOS arm64 in minutes:

```sh
# 1. Sparse-clone only antt/ and build the checker (~3 min fast dev build, or --release for fat LTO)
./scripts/build-antt-mac.sh

# 2. Check both positive models (exits 0)
/path/to/antt check src

# 3. Verify that cross-key overwrite is rejected (exits 1 with TypeMismatch Path N 2 1 vs Path N 2 2)
(cd negative && /path/to/antt check Lib.antt)
```

### Practical macOS notes

- `antt/rust-toolchain.toml` pins `nightly-2026-08-15` (`rustc 1.99.0-nightly`), which `rustup` installs automatically on first run.
- `[profile.release]` sets `lto = "fat"` and `codegen-units = 1` (`11m 18s` on Apple M1 Max); `[profile.dev]` already sets `opt-level = 1` and `debug = 0`, cutting compile time to `2m 56s`.
- On macOS, `/proc/self/exe` does not exist, so `antt` prints a one-line cache fallback notice and checks without disk cache (`Verdicts are unaffected`; `src/` checks in `0.07s`).

## Ongoing Notes and Next Experiments

This repo holds the frozen reproducible proofs and Mac build script. Live field notes, benchmarks, and new edge cases drop first on X at [@quantum_ket](https://x.com/quantum_ket).

Next up on [@quantum_ket](https://x.com/quantum_ket):
- Full dissection of all 13.27M lines in `anthropics/rattle` (why 49.6% is one folder and 0.35% is the trusted kernel)
- Testing whether coding models quietly weaken AnTT specs to make formal proofs pass green
- Modeling BIP-360 P2MR rules and hardware side-channel limits formal provers do not cover

## License

Apache-2.0
