"""Structured, evidence-carrying adapter between LMLM and Indefinite Law."""

from __future__ import annotations

from dataclasses import asdict
from typing import Any, Literal

from indefinite_law import (
    CNF,
    SATStatus,
    solve_adaptive,
    solve_dpll,
    verify_assignment,
    verify_unsat_proof,
)

Strategy = Literal["dpll", "adaptive"]


class IndefiniteLawService:
    """Run the upstream SAT engine and expose only independently checked results."""

    def solve_dimacs(
        self,
        dimacs: str,
        *,
        strategy: Strategy = "dpll",
        seed: int = 0,
        temperature: float = 0.8,
        node_limit: int | None = None,
        include_proof: bool = False,
    ) -> dict[str, Any]:
        if strategy not in ("dpll", "adaptive"):
            raise ValueError("strategy must be 'dpll' or 'adaptive'")

        formula = CNF.from_dimacs(dimacs)
        if strategy == "adaptive":
            result = solve_adaptive(
                formula,
                seed=seed,
                temperature=temperature,
                node_limit=node_limit,
            )
        else:
            result = solve_dpll(formula, node_limit=node_limit)

        witness_verified = False
        proof_verified = False
        if result.status is SATStatus.SAT:
            if result.assignment is None or not verify_assignment(formula, result.assignment):
                raise RuntimeError("SAT result did not pass verification against the original CNF")
            witness_verified = True
        elif result.status is SATStatus.UNSAT:
            if result.proof is None or not verify_unsat_proof(formula, result.proof):
                raise RuntimeError("UNSAT result did not pass independent refutation checking")
            proof_verified = True

        payload: dict[str, Any] = {
            "schema": "lmlm.reasoning.indefinite-law.v1",
            "engine": "indefinite-law",
            "strategy": strategy,
            "status": result.status.value,
            "reason": result.reason,
            "assignment": result.assignment,
            "evidence": {
                "sat_witness_verified": witness_verified,
                "unsat_refutation_verified": proof_verified,
                "certificate_included": bool(
                    include_proof and result.status is SATStatus.UNSAT
                ),
            },
            "stats": asdict(result.stats),
            "claims": {
                "complete_for_exhaustive_dpll": result.status is not SATStatus.UNKNOWN,
                "polynomial_time_guarantee": False,
                "p_equals_np_claim": False,
            },
        }
        if include_proof and result.status is SATStatus.UNSAT:
            payload["proof"] = result.proof
        return payload


def solve_dimacs(dimacs: str, **kwargs: Any) -> dict[str, Any]:
    """Convenience function for LMLM agents and tool adapters."""
    return IndefiniteLawService().solve_dimacs(dimacs, **kwargs)
