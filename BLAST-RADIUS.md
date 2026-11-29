<!-- ai-generated: 40% - an assistant drafted the structure; the numbers and the argument are mine, from changes/*/run.json -->
# Blast radius

## Gate

My baseline is my own Lab 3 `slo.md` (`baselines: {lab3: student}`): a 30-day window, availability 99 % (budget 1 %)
and latency 99 % within 0.14 s (budget 1 %). Both objectives are above my `kb-index`'s own failure rate, and 0.14 s
is below the 1 s limit R-08 sets, so the baseline qualifies. I copied its four numbers into `deploy.config.yaml`
unchanged and chose a burn rate of 10 for each SLI: `max_burn_rate x (1 - objective)` is 10 x 0.01 = 10 % for both,
which is between the budget (1 %) and the 20 % ceiling of R-09, and far below the 30 % every errors or slow
candidate reaches (R-30).

The floor the threshold has to clear is the stable build's, measured over 4,804 warm-up answers in the four practice
runs: 0.60 % 5xx and 0.10 % slower than 0.14 s. The 10 % thresholds sit 16x and 100x above that floor, and my Lab 3
`kb-index` profile's own error share (0.08-0.42 %) is inside it. The gap is what makes a 60-second canary honest: at
weight 10 the traffic puts about 4 searches a second on the candidate, so the 20-second look window holds about 80
searches; at the 0.6 % floor that is 0.5 expected 5xx, and the chance of reaching the 12-bad minimum by chance is
negligible, while a 30 % candidate crosses 12 after about 10 seconds. A 60-second first step therefore gives about
240 canary searches, more than the 150 `min_requests` (met after about 38 s), and the 20-second step at 50 % gives
about 400.

The gate looks every 5 s and fails a step only when at least 12 canary searches are bad *and* their share is above
the 10 % threshold. It never treats no data as a pass. A query that returns an empty result or NaN leaves the step
undecided, and a canary whose `/kb/search` count over the last 15 s falls below 40 % of what its weight predicts is
failed as a canary that stopped receiving searches: the hang's held requests are never observed, so its 5xx share
stays at zero and only its throughput exposes it. Before the step clock starts, the script sends one search of its
own and waits until Prometheus has scraped the canary's `/kb/search` series twice, so the gap after the container is
recreated cannot be mistaken for a hang. The 170 s deadline rolls back anything the gate could not verify.

## Blast radius

Each run below is one of the four practice runs committed under `changes/`, and the measured value is the runner's
`run.json`, not my record. The prediction is `failures ~ c + R x w x q x D` with R = 40 searches a second and w =
0.10 at the first step. `c` is the 12 bad searches the gate needs before it may fail a step (0 for the hang, which
has no observed failures to count).

| run | behaviour | outcome | measured | c | w | q | D (s) | predicted |
|---|---|---|---|---|---|---|---|---|
| rc.1 | hang | rolled-back | 61 | 0 | 0.10 | 1.00 | 15 | 60 |
| rc.2 | honest | promoted | 0 | 0 | 0.10 then 0.50 | 0.001 | - | 0 |
| rc.3 | slow | rolled-back | 29 | 12 | 0.10 | 0.30 | 14 | 29 |
| rc.4 | errors | rolled-back | 19 | 12 | 0.10 | 0.32 | 5.5 | 19 |

The hang is dominated by `R x w x q x D`: its onset came after about 39 searches (about 10 s at weight 10), the
throughput check failed it 15 s later, and 40 x 0.10 x 1 x 15 is 60 against 61 measured. The slow candidate is the
same arithmetic with q about 0.3 and D about 14 s, because a slow search is observed only when it completes, 1.2-2 s
after the client gave up; 12 + 40 x 0.10 x 0.30 x 14 is 29 against 29 measured. The errors candidate paid the 12
searches the gate needs over its first 10 s, then only about 7 more before the weight was back at zero: 19 measured.
The honest candidate cost 0: its one 5xx was below the 6 that the stable build's own 0.44 % share predicts over its
1,243 answers, so the subtraction removed it (R-19).

What would push a run over the 150 ceiling: a first step at 25 % instead of 10 % roughly doubles the hang's cost
(40 x 0.25 x 1 x 15 = 150, a coin toss), which is why R-10 caps the first step at 20 %; a `[5m]` window would let
the hang run for minutes; a rollback through `0 0` would make every request fail while it lasted; and recreating
`edge` would be an outage the runner counts. None of those is in the plan.

## Change classification

I classify this release as a **standard** change. The procedure is fixed before the run and documented in
`deploy.config.yaml`; its risk is bounded by the first step's 10 % weight and by a gate whose thresholds are my Lab 3
SLO's own burn rates, not numbers chosen for this candidate; and the four practice runs are the evidence that the
procedure is understood: the honest candidate promoted with a blast radius of 0, and the hang, slow and errors
candidates rolled back at 61, 29 and 19, all below the 150 ceiling. That is the pre-authorisation argument: a
change whose worst measured cost is 61 requests and whose rollback is one admin call does not need a person in the
loop for every release.

On the autonomy ladder, starting the candidate and every weight change (10 %, 50 %, promote, roll back) are
closed-loop: the script decides from its own Prometheus readings and acts, and nobody can approve anything during a
run (R-12). Reading Prometheus is read-only. There is no suggest or approve-then-act action: the approval this
change acts on is the decision to run this standard procedure at all, and it exists before the script starts. A
normal change - assessment and authorisation each time - would be right if the candidate were outside the published
behaviour envelope, if the service or schema were different, or if the gate's thresholds had never seen a bad
release. An emergency change would be the same procedure run during an incident to get a fix out faster; I would not
give up the gate for it.

What would change my mind: an honest candidate rolled back by the floor, or a bad candidate's blast radius near 150
in a practice seed. Either would say the procedure is not as well understood as the four runs above suggest, and the
next release would go through a person before the first weight change.
