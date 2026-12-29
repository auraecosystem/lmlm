"""Command-line entry point for LMLM's optional Indefinite Law integration."""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from .service import IndefiniteLawService


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Run LMLM's Indefinite Law SAT adapter.")
    parser.add_argument("input", type=Path, help="Path to a DIMACS CNF file")
    parser.add_argument("--strategy", choices=("dpll", "adaptive"), default="dpll")
    parser.add_argument("--seed", type=int, default=0)
    parser.add_argument("--temperature", type=float, default=0.8)
    parser.add_argument("--node-limit", type=int, default=None)
    parser.add_argument("--include-proof", action="store_true")
    return parser


def main() -> None:
    args = build_parser().parse_args()
    dimacs = args.input.read_text(encoding="utf-8")
    result = IndefiniteLawService().solve_dimacs(
        dimacs,
        strategy=args.strategy,
        seed=args.seed,
        temperature=args.temperature,
        node_limit=args.node_limit,
        include_proof=args.include_proof,
    )
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
