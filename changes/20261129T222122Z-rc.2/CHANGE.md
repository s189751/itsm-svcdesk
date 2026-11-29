---
lab6_change:
  id: CHG-20261129T222122Z
  candidate: "itsmlab.local/lab6-candidate:0eec141d60ea"
  stable: "ghcr.io/swasik/svcdesk-v2-seeded:2.0.0"
  strategy: canary
  change_type: standard
  risk: low
  rollback_plan: "One admin API call sets the weights to 100/0; svcdesk-stable serves every request throughout, and the candidate is left idle at weight 0"
  started: 2026-11-29T22:21:22Z
  finished: 2026-11-29T22:22:55Z
  outcome: promoted
  reason: "every step passed; last step at weight 50: step passed: 346.66666666666663 canary searches, 0 % 5xx, 0 % slower than 0.14s"
  actions:
    - {at: 2026-11-29T22:21:22Z, action: "set weights 100/0: the stable build serves everything while the candidate boots", autonomy: closed-loop}
    - {at: 2026-11-29T22:21:23Z, action: "start svcdesk-canary with the candidate at weight 0", autonomy: closed-loop}
    - {at: 2026-11-29T22:21:33Z, action: "waited until Prometheus had scraped the canary's /kb/search series: 2 samples in 20 s", autonomy: read-only}
    - {at: 2026-11-29T22:21:33Z, action: "read the canary target's up from Prometheus (1)", autonomy: read-only}
    - {at: 2026-11-29T22:21:33Z, action: "set weights 90/10 (step 1 of 2)", autonomy: closed-loop}
    - {at: 2026-11-29T22:21:38Z, action: "look after 5s at weight 10: 0 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 0 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:21:43Z, action: "look after 10s at weight 10: 14.843 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 14.843 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:21:48Z, action: "look after 15s at weight 10: 38.686 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 42.528999999999996 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:21:53Z, action: "look after 20s at weight 10: 63.81 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 60 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:21:58Z, action: "look after 25s at weight 10: 80 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 60 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:04Z, action: "look after 30s at weight 10: 79.97867235403892 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 59.97600959616154 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:09Z, action: "look after 36s at weight 10: 80 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 60 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:14Z, action: "look after 41s at weight 10: 80 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 60.024009603841534 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:19Z, action: "look after 46s at weight 10: 80.02133902373966 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 60 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:24Z, action: "look after 51s at weight 10: 80 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 60 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:29Z, action: "look after 56s at weight 10: 80 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 60 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:34Z, action: "look after 61s at weight 10: 80 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 60 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:34Z, action: "step 1 passed at weight 10: step passed: 229.09090909090907 canary searches, 0 % 5xx, 0 % slower than 0.14s", autonomy: read-only}
    - {at: 2026-11-29T22:22:34Z, action: "set weights 50/50 (step 2 of 2)", autonomy: closed-loop}
    - {at: 2026-11-29T22:22:39Z, action: "look after 5s at weight 50: 80 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 60 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:44Z, action: "look after 10s at weight 50: 133.33333333333331 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 120 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:49Z, action: "look after 15s at weight 50: 240 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 240 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:54Z, action: "look after 20s at weight 50: 346.66666666666663 canary searches, 0 5xx (0 %), 0 slower than 0.14s (0 %), 300 in the last 15s", autonomy: read-only}
    - {at: 2026-11-29T22:22:55Z, action: "step 2 passed at weight 50: step passed: 346.66666666666663 canary searches, 0 % 5xx, 0 % slower than 0.14s", autonomy: read-only}
    - {at: 2026-11-29T22:22:55Z, action: "set weights 0/100 (promote: every step passed)", autonomy: closed-loop}
---
# Change record

## Why this change type

This is a standard change: the procedure is fixed before the run, its risk is bounded by construction, and it is
rehearsed on the same four images before it is trusted. The candidate never sees a user until the gate has put it at
10 % of the traffic, and the worst behaviour the gate can meet costs a bounded number of requests (see below). The
gate's thresholds are my Lab 3 SLO's burn rates, not values chosen for this run, and the plan, the timeout and the
minimum sample are in deploy.config.yaml, so the same procedure runs unattended every time. The evidence that it is
well understood is the practice runs: the honest candidate promoted and each sabotaged one rolled back, every blast
radius under the 150 ceiling. A normal change would be the right class if the candidate were not already covered by
this procedure - a different service, a schema change, or a gate whose thresholds had never seen a bad release - and
then a person would assess and authorise it before the run. I would use an emergency change only to get a fix out
during an incident, when the wait for that assessment costs more than the bounded risk above; I would still run the
same gate.

## Risk and what bounds it

A user can lose a search in three ways while this runs: the candidate answers 5xx, the candidate answers later than
the client's 1 s patience, or the candidate holds the request until the client gives up (the hang). All three are
bounded by the first step's weight. At 10 %, 40 searches a second put about 4 a second on the candidate, and the gate
reacts within one scrape plus one look (about 10-15 s), so a bad candidate costs roughly c + 40 x 0.10 x q x D: for
errors at q = 0.3 about 25-35 requests, for the hang about 50-70, both well under the 150 ceiling. The stable build
serves the other 90 % throughout and takes everything back in a single admin call, so a rollback is not an outage.

What stops it: the gate fails a step only when the bad count has reached 12 searches and the share is above the
burn-rate threshold (10 % for both SLIs on my 99 % objectives), which is far above the 0.1-0.4 % floor my kb-index
shows and far below the 30 % every sabotaged candidate reaches; the minimum of 150 canary searches stops a decision on
a handful; a canary whose searches stop arriving is failed after 20 s rather than passed for lack of data; and the
script's own 170 s deadline rolls back anything it could not verify. What is left unbounded is what the gate cannot
see: a failure mode that leaves the canary's own counters healthy (none is published), and a Prometheus that stops
answering - in that case the deadline rolls the change back rather than promoting it blind.

## The actions and their autonomy

Starting the candidate and changing a weight are closed-loop: the script decides from its own readings and acts, and
nobody can approve anything during a run. Reading Prometheus is read-only. The gate's verdict is closed-loop for the
same reason: it is the pre-authorised procedure that decides, and the record is the evidence behind that
pre-authorisation. Nothing here is suggest or approve-then-act; the approval is the decision to run this standard
procedure at all, which exists before the script starts.
