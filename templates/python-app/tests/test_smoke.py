from app import slugify


def test_slugify() -> None:
    assert slugify("  Mon   Premier Projet ") == "mon-premier-projet"
    assert slugify("") == ""
