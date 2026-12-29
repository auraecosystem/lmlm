# LMLM · Indefinite Law integration

This integration exposes Aura Ecosystem's [Indefinite Law Conjecture](https://github.com/auraecosystem/INDEFINITE-LAW-CONJECTURE) as an optional, auditable reasoning component for LMLM.

## What it does

- Parses strict DIMACS CNF input.
- Runs the upstream DPLL baseline or its adaptive branch-heuristic policy.
- Verifies SAT assignments against the original formula.
- Independently checks the upstream exhaustive DPLL refutation tree before reporting UNSAT.
- Preserves UNKNOWN when a node budget is exhausted.
- Returns structured evidence and solver counters for LMLM orchestration.

The integration depends on the upstream project at an immutable commit. It does not copy or fork the solver implementation.

## Install

From the LMLM repository root:

```bash
python -m pip install -e "integrations/indefinite-law"
```

## Python API

```python
from lmlm_indefinite_law import IndefiniteLawService

service = IndefiniteLawService()
result = service.solve_dimacs(
    "p cnf 2 2\n1 2 0\n-1 2 0\n",
    strategy="adaptive",  # or "dpll"
    seed=7,
    node_limit=100_000,
)
print(result)
```

## CLI

```bash
lmlm-ilc examples/sat.cnf --strategy adaptive --seed 7 --node-limit 100000
```

Use `--include-proof` to include the exhaustive UNSAT decision tree in JSON output. Proof trees may be exponentially large; omit them for normal orchestration.

## LMLM contract

The result status is one of:

- `SAT`: includes a witness checked against the original CNF.
- `UNSAT`: includes a refutation certificate that passed the upstream independent checker. Certificate size can be exponential.
- `UNKNOWN`: no decision was reached within the configured resource budget. This must never be converted to UNSAT.

LMLM should treat this component as a bounded classical SAT laboratory / adaptive heuristic, not as a general-purpose industrial SAT solver. Adaptive selection changes branch ordering; DPLL still explores both truth values. No polynomial-time guarantee, quantum speedup, or P-vs-NP resolution is implied.

## Upstream provenance

- Project: `auraecosystem/INDEFINITE-LAW-CONJECTURE`
- Pinned revision: `77a7f66cc17a8dd13e5abe27c6711c419a6dc900`
- License: MIT (upstream)
- The upstream repository remains the source of truth for solver code and its tests.
