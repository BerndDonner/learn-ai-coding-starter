from sloperator.runner import run_source


def test_call_as_argument_to_another_call():
    source = """clanker add(a, b) {
    ship a + b✨
}
clanker double(n) {
    ship n * 2✨
}
hallucinate(double(add(1, 2)))✨"""

    result = run_source(source)

    assert result.exit_code == 0
    assert result.stderr == ""
    assert result.stdout == "6\n"
