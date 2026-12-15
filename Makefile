# prevents: a green claim without the tests, the planted-edit check and the regenerated results behind it
.PHONY: proof test mutants regen

proof:
	./run.sh

test:
	python3 -m pytest -q -p no:cacheprovider

mutants:
	python3 mutants.py

# Rewrites the committed copy of the evaluate.py output, then requires the README results to match it.
regen:
	python3 evaluate.py > evidence/evaluate-output.txt
	python3 -m pytest -q -p no:cacheprovider tests/test_proof.py::test_readme_results_match_evaluate_output

.PHONY: selftest
selftest: mutants  ## planted-bug run: every planted bug must be caught
