# Suites switched off: no match engine

The dice that played a match were removed (director, 2026-12-10: "remove the dice from the game now so we never
have to do this again / i dont care if it breaks the game / do it"). Every suite here needs a match to be played,
so its runner sits in this folder, where suite discovery (`tools/list_suites.sh`, `tests/run_*_tests.gd`) does not
see it. Its test files stay in `tests/`.

Director, 2026-12-10: "just skip the tests, who gives a fuck, theyre testing a game that doesnt currently exist,
and will need to be replaced when the brain is built fully".

When the brain plays every match (docs/TODO.md row 233), each suite is replaced or moved back to `tests/`.
