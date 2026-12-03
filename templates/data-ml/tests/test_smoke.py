from src import missing_ratio


def test_missing_ratio() -> None:
    assert missing_ratio([1.0, None, 3.0, None]) == 0.5
    assert missing_ratio([]) == 0.0
