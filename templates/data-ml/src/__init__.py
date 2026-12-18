"""__PROJECT_NAME__."""


def missing_ratio(values: list[float | None]) -> float:
    """Part de valeurs manquantes ; 0.0 pour une liste vide."""
    if not values:
        return 0.0
    return sum(value is None for value in values) / len(values)
