"""LMLM adapter for the upstream Indefinite Law SAT research framework."""

from .service import IndefiniteLawService, solve_dimacs

__all__ = ["IndefiniteLawService", "solve_dimacs"]
