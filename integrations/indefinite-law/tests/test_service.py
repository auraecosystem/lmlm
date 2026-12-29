from lmlm_indefinite_law import IndefiniteLawService


def test_sat_witness_is_reported_as_verified():
    result = IndefiniteLawService().solve_dimacs("p cnf 2 2\n1 2 0\n-1 2 0\n")
    assert result["status"] == "SAT"
    assert result["evidence"]["sat_witness_verified"] is True
    assert result["assignment"] is not None


def test_unsat_requires_verified_refutation():
    result = IndefiniteLawService().solve_dimacs("p cnf 1 2\n1 0\n-1 0\n", include_proof=True)
    assert result["status"] == "UNSAT"
    assert result["evidence"]["unsat_refutation_verified"] is True
    assert result["evidence"]["certificate_included"] is True
    assert "proof" in result


def test_node_budget_preserves_unknown():
    result = IndefiniteLawService().solve_dimacs(
        "p cnf 2 2\n1 2 0\n-1 2 0\n",
        node_limit=1,
    )
    assert result["status"] == "UNKNOWN"
    assert result["evidence"]["sat_witness_verified"] is False
    assert result["evidence"]["unsat_refutation_verified"] is False


def test_adaptive_strategy_is_reproducible_for_seed():
    dimacs = "p cnf 3 3\n1 2 0\n-1 3 0\n-2 -3 0\n"
    first = IndefiniteLawService().solve_dimacs(dimacs, strategy="adaptive", seed=19)
    second = IndefiniteLawService().solve_dimacs(dimacs, strategy="adaptive", seed=19)
    assert first["status"] == second["status"]
    assert first["stats"] == second["stats"]
