# SPEC

What this repo shows and the command that checks each claim.

| Claim | Command |
|---|---|
| The model, parameter loader and statistics helpers pass their unit tests | `make test` |
| The README results equal the output of the simulation at the fixed seed | `python3 -m pytest -q tests/test_proof.py::test_readme_results_match_evaluate_output` |
| Each of the 17 planted edits to the model is caught by the named tests | `make mutants` |
| The committed output file is rebuilt from the simulation with no diff | `make regen` |
| The whole proof runs in one command | `make proof` |
