"""__PROJECT_NAME__."""


def slugify(text: str) -> str:
    """Minuscules, mots séparés par un tiret."""
    return "-".join(text.lower().split())
