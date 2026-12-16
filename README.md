# ring-reliability-montecarlo

Shows: reliability reasoning under thin evidence, shown by a simulation. Run it in 60s: `python3 evaluate.py`.

<!-- if-then:begin sha=14c50f97 -->
Plants edits in the reliability model and fails if any edit survives the tests.

| if | then | expect |
|---|---|---|
| you want to see each planted edit killed; no exit 1 demo exists, mutants exits 0 when all die and takes about 23 s | run `python3 mutants.py` | exit 0, last lines below |

```text
RED  seed: draws not reproducible
RED  recovery: an owner-only event counted as recovered
RED  recovery: a heal past 06:00 counted as recovered
RED  recovery: a dropped runner counted as recovered
mutants killed 17/17
```

| caught | limit |
|---|---|
| a RED line for each planted edit; mutants killed 17/17 | Models one cluster over a few nights; the 15 minute budget is a choice. |

Exit 0 means these checks passed on this repo's own cases. It does not grade any other result.
<!-- if-then:end -->

Where this fits: NIST SP 800-53 Rev. 5 families Contingency Planning; System and Information Integrity (family names only, no control text claimed). Sources in SOURCES.md.

The Shows line of this README before it followed the repo README standard, kept as written:

```text
Shows: reliability reasoning under thin evidence. A Monte Carlo model that turns incident-log timings into a probability with an interval, a ranked fix list, and a list of what to measure next. Run it in about 45 s with `./run.sh` (or `make proof`).
```

Nobody could say how likely a two-node local inference cluster is to serve through an unattended night, or which fix to build next.

## Ticket

| Field | Value |
|---|---|
| Ticket | ring-reliability-montecarlo 2026-10-25 |
| Status | LIVE |
| Severity of a false pass | A wrong probability of serving the night, or a wrong ranking of the open fixes, from this simulation is used to choose which reliability fix to build next, because the oracle lines matched. |
| Scope (in) | A simulation: a Monte Carlo model of one unattended night for a two-node local inference cluster, driven by the logged timings in params/observed.tsv, checked by the planted edits in mutants.py. |
| Out of scope | Any run against a real cluster, failure classes that are not in params/observed.tsv, and the three logic classes named in the section on injected failure classes. |
| Owner | Michael Puodziukas, michael@puodziukas.dev |
| Opened | 2026-10-04 |
| Oracle | `python3 evaluate.py`, last line `\| c6_worker_gpu_wedge \| 0/11095 \| 7512/11095 \|`; `python3 mutants.py`, last line `mutants killed 17/17` |
| Dependencies | Runtime: Python 3 standard library only. Test: pytest. |
| Supported platforms | macOS (both oracles measured here); Linux through the workflow in .github/workflows/ci.yml (not measured here). |

## Selftest

`make selftest` runs the planted-bug check: each planted bug must make the tests fail.

## Quick start

```bash
python3 evaluate.py
python3 mutants.py
```

## Normal procedure

1. From the repo root run `python3 evaluate.py`. It prints the scenario table, the budget table, the ranked fixes, the tornado table and the table of injected failure classes. The last line is the last row of the failure class table.
2. Read the tables. The seed and the number of nights are printed in the first line. Compare the printed text with the Results section: the test suite requires the two to be equal.
3. PASS means the output equals the Results section and the end of the output reads as quoted here:

```text
| c5_transport_dead | 0/2647 | 0/2647 |
| c6_worker_gpu_wedge | 0/11095 | 7512/11095 |
```

4. Run `python3 mutants.py`. It copies the repo to a temporary directory, runs the named tests unmodified as a control. Then it applies each planted edit and requires the named tests to go red. PASS ends with `mutants killed 17/17` and no line starts with `LIVE`.

## Abnormal procedure

| Symptom | Cause | Action | Oracle |
|---|---|---|---|
| `evaluate.py` output differs from the Results section | A parameter row, the model or the seed changed | Find the change, then re-embed the new output in the Results section and the exact output block | `python3 evaluate.py` |
| `evaluate.py` rejects the parameter file | A row has no source, or an ESTIMATED row has no range, or a state or probability is invalid | Fix the row in params/observed.tsv | `python3 evaluate.py` |
| `mutants.py` prints a `LIVE` line | A planted edit that the named tests do not detect, which is a gap in those tests | Add or tighten a test until that line prints `RED` | `python3 mutants.py` |
| `mutants.py` prints `control FAIL` or `pattern matched` | The unmodified tests fail in the scratch copy (for example pytest is missing), or the source line a planted edit targets has moved | Install pytest, or update the pattern in `mutants.py` to the new source line | `python3 mutants.py` |

## Emergency procedure

The gate printed PASS but a probability or a fix ranking from this simulation proved wrong. Or it was used to pick a fix on a wrong basis.

1. Freeze: stop using the ranking, and record the repo commit, the seed and the state of params/observed.tsv.
2. Replay: run `python3 evaluate.py` and check the affected class by hand against its row in params/observed.tsv. Reduce the fault to a failing test in `tests/test_model.py`, fix `ringmc/model.py` or the parameter row, and add a planted edit to `mutants.py`. Then run `python3 evaluate.py` and `python3 mutants.py` and expect the same number on both sides of the slash.
3. Tell: the owner (michael@puodziukas.dev) and everyone who used the ranking. Remember that this is a simulation: name the input that was too narrow or missing in the Limitations section.

## Business problem

A two-machine cluster served one local model. Over one evening the incident log showed several different failures. A master process exited every hour, and probes collided and reported false alarms. An unprompted master election dropped a runner, and a self-heal re-placed a healthy cluster. A GPU wedge needed a person, and a node fell off the link. Some healed alone in a few minutes. Some waited for an owner. The owner asked two questions. What is the chance the cluster serves from 01:00 to 06:00 with nobody awake? Which open fix buys the most uptime next?

This repo answers both from the logged timings, with the uncertainty shown instead of hidden.

## Run it

```
python3 -m pip install --require-hashes -r requirements-dev.txt
./run.sh
```

`run.sh` runs three steps and exits 0 only if all pass: `evaluate.py` (scenarios, ranked fixes, tornado), `pytest` (29 tests), and `mutants.py` (17 mutants). Python standard library only, plus pytest. On a laptop it takes about 45 seconds, mostly the 20000-night runs.

## How the model works

1. `params/observed.tsv` holds every input: failure class, parameter, state (before tonight's fixes, current, or one open fix), low, high, a confidence tag, and the source finding. A row with no source, or an ESTIMATED row with no range, is rejected at load. OBSERVED means a number read straight from a timestamped log line. ESTIMATED means a range wide enough to cover the evidence, which is usually one or two events.
2. Each simulated night draws every parameter once from its range (parameter uncertainty). It uses the same uniform numbers in every scenario, so scenarios differ only where their parameters differ.
3. Within a night, failures of each class arrive as a Poisson process. The unprompted election is its own process: each election drops a runner with some probability, and a dropped runner becomes a half-placement outage.
4. Each outage lasts detect time plus heal time, each drawn per event from a gamma distribution with a fixed spread. With probability `p_owner` the event has no self-heal and stays down until 06:00.
5. Overlapping outages merge. A night "serves" when total minutes down are at most 15 and the cluster is up at 06:00. The 15 minute budget is a choice, not a measurement; the budget table below shows how the answer moves.
6. Per scenario: P(serves) with a Wilson 95% interval, mean minutes down, and P95 minutes down. Fix gains use the same nights with and without the fix, so the interval is on the difference.
7. The tornado holds every parameter at its range midpoint and moves one at a time to its low and high end. The widest swings mark what to measure next.

## Reading the result

- Before tonight's fixes a clean night was close to impossible. Current state is far better but still short of a coin flip.
- Ranked by gain in P(serves), deploying the poison-message fix is first. Ranked by minutes saved per night, GPU wedge auto-recover is first. A wedge costs the rest of the night, while a poison exit costs about two minutes. If the goal is "a person is never needed", the wedge fix is the one. If the goal is "no blip inside the budget", it is the poison fix.
- The tornado says the two widest unknowns are the GPU wedge rate and the poison-message rate. One wedge was seen and no poison exit at the hour after the fix landed, so both rates are wide. A week of counted events narrows them more than any new code.

## Results

The "serves" columns depend on the fixed 15 minute budget and on ranges that come from one cluster over a few nights. Output of `python3 evaluate.py`:

Night 01:00 to 06:00 (300 min), 20000 nights per scenario, seed 20261004.
Serves the night = at most 15 min down in total and serving at 06:00. Intervals are Wilson 95%.

| scenario | P(serves the night) | 95% interval | P(no outage at all) | P(down at 06:00) | mean min down | P95 min down |
|---|---|---|---|---|---|---|
| a. before tonight's fixes | 0.3% | 0.3% to 0.4% | 0.0% | 73.7% | 156.8 | 289.5 |
| b. current state | 30.9% | 30.2% to 31.5% | 1.8% | 58.3% | 105.5 | 283.3 |
| c. current + half-placement re-place on first sight | 35.2% | 34.6% to 35.9% | 1.8% | 54.9% | 98.1 | 281.5 |
| c. current + GPU wedge auto-recover | 35.0% | 34.3% to 35.6% | 1.8% | 41.2% | 73.9 | 270.9 |
| c. current + poison-message fix deployed | 42.7% | 42.0% to 43.4% | 19.7% | 54.3% | 95.1 | 281.5 |
| d. current + all three fixes | 58.9% | 58.2% to 59.6% | 19.7% | 30.0% | 51.3 | 257.7 |

How the budget changes the current state (same nights, only the threshold moves).

| minutes down allowed | 5 | 15 | 30 | 60 |
|---|---|---|---|---|
| P(serves the night) | 9.7% | 30.9% | 40.7% | 41.7% |

Open fixes ranked by gain over the current state (same nights in both, so the interval is on the difference).

| rank | fix | P(serves) after | gain | minutes saved per night |
|---|---|---|---|---|
| 1 | poison-message fix deployed | 42.7% | +11.8 pp (+/- 0.5) | 10.4 |
| 2 | half-placement re-place on first sight | 35.2% | +4.4 pp (+/- 0.3) | 7.4 |
| 3 | GPU wedge auto-recover | 35.0% | +4.1 pp (+/- 0.3) | 31.6 |
| all | all three together | 58.9% | +28.1 pp (+/- 0.6) | 54.2 |

Tornado on the current state: every parameter held at its range midpoint (3000 nights per point, midpoint P(serves) 29.7%). One is moved to its low then high end.

| rank | parameter | range | P(serves) at low | P(serves) at high | swing |
|---|---|---|---|---|---|
| 1 | wedge.rate_per_h | 0.02 to 0.2 | 46.9% | 18.7% | 28.2 pp |
| 2 | poison.rate_per_h | 0.2 to 1 | 38.6% | 18.8% | 19.9 pp |
| 3 | election.rate_per_h | 0.05 to 0.5 | 37.0% | 23.1% | 13.9 pp |
| 4 | election.p_drop | 0.2 to 0.8 | 35.2% | 25.0% | 10.2 pp |
| 5 | poison.heal_min | 1.5 to 3 | 33.8% | 25.3% | 8.4 pp |
| 6 | node_unreachable.rate_per_h | 0.002 to 0.05 | 33.1% | 25.6% | 7.5 pp |
| 7 | false_stuck.rate_per_h | 0 to 0.05 | 32.0% | 27.6% | 4.5 pp |
| 8 | half_placement.p_owner | 0.05 to 0.3 | 31.8% | 28.0% | 3.8 pp |

Ring failure classes injected at random (20000 nights, parameters drawn per night). Recovered = back before 06:00 with no owner step; each cell is recovered/injected.

| class | current state | current + all three fixes |
|---|---|---|
| c1_master_death_on_malformed_gossip | 57832/59799 | 2366/2437 |
| c2_probe_collision | 2404/2473 | 2404/2473 |
| c3_heavy_job_reelection | 25181/27693 | 26902/27693 |
| c4_placement_thrash | 2465/2587 | 2465/2587 |
| c5_transport_dead | 0/2647 | 0/2647 |
| c6_worker_gpu_wedge | 0/11095 | 7512/11095 |

## Exact output of `./run.sh`

The pytest line also prints a run time, which differs per machine and is left out here.

```
Night 01:00 to 06:00 (300 min), 20000 nights per scenario, seed 20261004.
Serves the night = at most 15 min down in total and serving at 06:00. Intervals are Wilson 95%.

| scenario | P(serves the night) | 95% interval | P(no outage at all) | P(down at 06:00) | mean min down | P95 min down |
|---|---|---|---|---|---|---|
| a. before tonight's fixes | 0.3% | 0.3% to 0.4% | 0.0% | 73.7% | 156.8 | 289.5 |
| b. current state | 30.9% | 30.2% to 31.5% | 1.8% | 58.3% | 105.5 | 283.3 |
| c. current + half-placement re-place on first sight | 35.2% | 34.6% to 35.9% | 1.8% | 54.9% | 98.1 | 281.5 |
| c. current + GPU wedge auto-recover | 35.0% | 34.3% to 35.6% | 1.8% | 41.2% | 73.9 | 270.9 |
| c. current + poison-message fix deployed | 42.7% | 42.0% to 43.4% | 19.7% | 54.3% | 95.1 | 281.5 |
| d. current + all three fixes | 58.9% | 58.2% to 59.6% | 19.7% | 30.0% | 51.3 | 257.7 |

How the budget changes the current state (same nights, only the threshold moves).

| minutes down allowed | 5 | 15 | 30 | 60 |
|---|---|---|---|---|
| P(serves the night) | 9.7% | 30.9% | 40.7% | 41.7% |

Open fixes ranked by gain over the current state (same nights in both, so the interval is on the difference).

| rank | fix | P(serves) after | gain | minutes saved per night |
|---|---|---|---|---|
| 1 | poison-message fix deployed | 42.7% | +11.8 pp (+/- 0.5) | 10.4 |
| 2 | half-placement re-place on first sight | 35.2% | +4.4 pp (+/- 0.3) | 7.4 |
| 3 | GPU wedge auto-recover | 35.0% | +4.1 pp (+/- 0.3) | 31.6 |
| all | all three together | 58.9% | +28.1 pp (+/- 0.6) | 54.2 |

Tornado on the current state: every parameter held at its range midpoint (3000 nights per point, midpoint P(serves) 29.7%), one moved to its low then high end.

| rank | parameter | range | P(serves) at low | P(serves) at high | swing |
|---|---|---|---|---|---|
| 1 | wedge.rate_per_h | 0.02 to 0.2 | 46.9% | 18.7% | 28.2 pp |
| 2 | poison.rate_per_h | 0.2 to 1 | 38.6% | 18.8% | 19.9 pp |
| 3 | election.rate_per_h | 0.05 to 0.5 | 37.0% | 23.1% | 13.9 pp |
| 4 | election.p_drop | 0.2 to 0.8 | 35.2% | 25.0% | 10.2 pp |
| 5 | poison.heal_min | 1.5 to 3 | 33.8% | 25.3% | 8.4 pp |
| 6 | node_unreachable.rate_per_h | 0.002 to 0.05 | 33.1% | 25.6% | 7.5 pp |
| 7 | false_stuck.rate_per_h | 0 to 0.05 | 32.0% | 27.6% | 4.5 pp |
| 8 | half_placement.p_owner | 0.05 to 0.3 | 31.8% | 28.0% | 3.8 pp |

Ring failure classes injected at random (20000 nights, parameters drawn per night). Recovered = back before 06:00 with no owner step; each cell is recovered/injected.

| class | current state | current + all three fixes |
|---|---|---|
| c1_master_death_on_malformed_gossip | 57832/59799 | 2366/2437 |
| c2_probe_collision | 2404/2473 | 2404/2473 |
| c3_heavy_job_reelection | 25181/27693 | 26902/27693 |
| c4_placement_thrash | 2465/2587 | 2465/2587 |
| c5_transport_dead | 0/2647 | 0/2647 |
| c6_worker_gpu_wedge | 0/11095 | 7512/11095 |

29 passed

control 17/17 test groups pass unmodified
RED  poisson: rate not converted to per minute
RED  poisson: arrivals run past the night
RED  heal: heal time never applied
RED  heal: detect time never applied
RED  owner: owner-only class heals anyway
RED  union: overlapping outages double counted
RED  election: drop probability ignored
RED  wilson: wrong interval
RED  p95: off by one rank
RED  scenario: fix toggles ignored
RED  scenario: before state ignored
RED  scenario: fix applied before current
RED  params: source not required
RED  seed: draws not reproducible
RED  recovery: an owner-only event counted as recovered
RED  recovery: a heal past 06:00 counted as recovered
RED  recovery: a dropped runner counted as recovered
mutants killed 17/17
```

## Ring failure classes injected at random

The last table in Results maps six of the nine failure classes seen on the real ring onto the existing parameter rows. They are master death on a malformed message (poison), probe collision, and heavy-job re-election (election, then a dropped runner). They also include placement thrash (false_stuck), transport dead (node_unreachable) and worker GPU wedge (wedge). Each night injects every class by its own rate and counts an event as recovered when the outage ends before 06:00 with no owner step. The cell is recovered/injected over all 20000 nights. A class with `p_owner` of 1 recovers 0 times by construction, which is what the table shows for transport dead. The three logic classes (interpreter split-brain, busy filed as red, red without cause) have no rate or timing evidence in `params/observed.tsv`. So they are not injected here. Their oracles are in the companion repo `self-healing-inference-ring`.

## Mutants

Each mutant breaks one piece of the model in a scratch copy. The pieces are Poisson sampling, the recovery count, heal-time or detect-time application, the owner-only path, and outage merging. They also include the election drop probability, the interval and percentile maths, the scenario fix toggles and layer order, the source requirement, and seeding. The named tests must go RED. A control run of the same tests on an untouched copy must pass first, so a RED means the code mattered. `mutants.py` fails if any mutant stays alive or any pattern stops matching exactly once.

## Tests that carry the claims

- Same seed gives the same nights; a different seed does not.
- Zero failure rate gives P(serves) of exactly 1.0 and zero minutes down.
- A class that is always down and owner-only gives P(serves) of exactly 0.
- One Poisson class with instant heal: the share of nights with no event sits inside the Wilson interval of exp(-rate x T).
- Mean outage length equals detect plus heal; an owner-only event ends at 06:00.
- The parameter file rejects a row with no source, an ESTIMATED row with no range, and a path as a source. It also rejects a bad state, a probability above 1, and a missing required parameter.
- Every single fix leaves P(serves) no lower, all three together raise it, and the before state is worse than the current state.
- The tornado ranks the parameter that moves the answer and skips fixed values.
- Recovery counting: an owner-only class never recovers and an instant heal always does. A heal past 06:00 does not, and an election with no dropped runner needs no heal.
- The README tables equal the program output, and no private path or address is in the repo.

## Honesty Statement

The rates come from one private two-node cluster over a few evenings. Most classes were seen once or twice, so most ranges are wide guesses around that evidence. Every guess is tagged ESTIMATED with a low and high. Three values are OBSERVED: the hourly poison rate before the fix, and two owner-needed facts. The model is only as good as these inputs. Nothing here was run against the real cluster; the model reads a table and simulates. The numbers say what the logged evidence allows, not what the cluster will do tonight. Sources are cited as the private incident log and the private wave handoff, by finding or state; those files are not published.

## Limitations

1. One cluster, a few nights. A class seen once has a rate range that spans an order of magnitude. The result moves with those ranges, which is what the tornado shows.
2. The 15 minute budget that defines "serves" is a choice. The budget table shows the effect; the owner's own tolerance should replace it.
3. Poisson arrivals are an approximation. The poison exit looked hourly, not random, and real failures cluster under load.
4. Failures are independent in the model. In the logs a heavy job on the master preceded an election, so load can link several classes. The election rate is where that link sits, and the link itself is a hypothesis.
5. Detect and heal times use one fixed spread (gamma with shape 4). Only a few real recovery times exist: about 2 minutes, 61 seconds, 3 min 59 s, about 10 minutes.
6. The "current" poison rate (0.2 to 1 per hour) is the weakest range. The fix is in code but not deployed, and one expected exit did not happen for a reason not known.
7. The open fixes are modelled by replacing parameter ranges, for example the wedge owner probability falls to 0.1 to 0.5. Those replacement ranges are guesses, because none of the three fixes has run live.
8. Nodes, the network and the model itself are not modelled beyond the seven classes listed in `params/observed.tsv`. Unlisted failure classes make every P(serves) here too high.
- This is a simulation. Every figure comes from a model that reads a parameter table, and none of it was measured on a live cluster.
- The pytest suite was not run directly in this pass. `evaluate.py` and `mutants.py` were run, and `mutants.py` ran the named tests inside its own scratch copies.

## Files

```
params/observed.tsv    every input, with range, confidence tag and source finding
ringmc/params.py       parse, validate, resolve a scenario (base state plus fixes)
ringmc/model.py        Poisson arrivals, outages, merging, summary, Wilson, tornado
evaluate.py            scenario table, ranked fixes, budget table, tornado
mutants.py             the mutation check
tests/                 29 tests
evidence/red-run.txt   the first test run, RED, before the model existed
run.sh, Makefile       the one command
```

## Architecture

| Path | Role | Lines |
|---|---|---|
| `evaluate.py` | The oracle: runs every scenario, ranks the open fixes, builds the tables | 98 |
| `ringmc/model.py` | Poisson arrivals, outages, merging, summary, Wilson interval, tornado | 176 |
| `ringmc/params.py` | Parse and validate the parameter file, resolve a scenario | 68 |
| `params/observed.tsv` | Every input with range, confidence tag and source finding | 34 |
| `mutants.py` | Mutation check: edits copies of the model and requires the named tests to go red | 67 |
| `tests/test_model.py` | Tests of the model | 147 |
| `tests/test_params.py` | Tests of the parameter file | 61 |
| `tests/test_proof.py` | Tests that the README equals the program output and lists every mutant | 34 |
| `run.sh` | Runs evaluate.py, pytest and mutants.py in order | 10 |
| `evidence/red-run.txt` | The first test run, RED, before the model existed | 270 |
| `.github/workflows/ci.yml` | CI workflow | 10 |

Data flow:

1. `params/observed.tsv` is parsed and validated by `ringmc/params.py`.
2. `ringmc/model.py` draws parameters per night, simulates outages and summarizes each scenario.
3. `evaluate.py` prints the tables, and the last line is the last row of the failure class table.
4. `mutants.py` edits copies of the model and requires the named tests to go red.

## Test and mutation evidence

Measured on 2026-10-25 on macOS by running both oracles from the repo root. `python3 mutants.py` exited with code zero (rc=0). Last line of `python3 evaluate.py`:

```text
| c6_worker_gpu_wedge | 0/11095 | 7512/11095 |
```

Last line of `python3 mutants.py`:

```text
mutants killed 17/17
```

## Change log

| Date | Change | Oracle after |
|---|---|---|
| 2026-10-25 | Additive restructuring to the README standard: sections added, no old line dropped or reworded | `python3 evaluate.py` last line `\| c6_worker_gpu_wedge \| 0/11095 \| 7512/11095 \|`; `python3 mutants.py` last line `mutants killed 17/17` |
| 2026-10-04 | First commit (date from the repo git log) | none: no oracle output was recorded for that commit |

## License

MIT, see [LICENSE](LICENSE).
