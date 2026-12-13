---
lab7_ai_draft:
  source: ai
  tool: "DeepSeek V4.1 Flash, an OpenCode general subagent in a fresh conversation, 2026-12-13"
  verdict: confirmed
  slice: practice
  slice_sha256: fd55ad9aaebfb382484d237f4bd49165ab0fcc35b466052f3db4cd7bb586c901
  scylla_yaml_sha256: 5806b13274cf2500f400e389d3280996e4797d7a83131a08925d5a6522f92766
  buckets: {events_by_repo: 4, events_by_actor: 32}
  reason: "nothing recorded for any table on n1, n2, n3 after the flush: 0 records for gh.events_by_repo, gh.events_by_actor, gh.events_by_ticket"
lab7_stress:
  image: scylladb/cassandra-stress:3.21.1
  command: "write n=60000 cl=QUORUM -schema replication(strategy=NetworkTopologyStrategy,replication_factor=3) -rate threads=32 fixed=2000/s -node 172.28.70.11 -mode native cql3"
  op_rate: 1987
  p99_ms: 0.3
  p999_ms: 0.3
  max_ms: 1.3
---
<!-- ai-generated: 25% - the prose is mine from the transcripts below; an assistant proofread it and wrote the first draft of the CAP and Stress paragraphs -->

# Lab 7 evidence

Ring: `ring/compose.yml` from the package (ScyllaDB 2026.4.1 by digest), `scylla/scylla.yaml` byte for byte
(SHA-256 `5806b132...`), three `UN` on 172.28.70.11-13. Model: `db/schema.cql`, `db/model.yaml`. Draft:
`db/ai-model-proposal.cql`, the assistant's first answer to `ai/PROMPT.md`, unedited.

## AI draft

The draft answers the package's prompt: keyspace `gh` with `NetworkTopologyStrategy` and `{'datacenter1': 3}`, and
three tables. `gh.events_by_repo` is keyed `((repo, day, bucket), created_at, event_id)` with `-- buckets: 4`;
`gh.events_by_actor` is keyed `((actor, day, bucket), created_at, event_id)` with `-- buckets: 32`;
`gh.events_by_ticket` is keyed `(ticket_id, at, phase)` with no bucket. The assistant bucketed both event tables,
which is what my own model does too, so the ring had nothing to object to: the keyspace was accepted (with the
harmless "not RF-rack-valid" warning), both event tables loaded the whole practice slice, 66,249 rows each, and after
flushing all three nodes the large-data tables held nothing for any of the three tables. The verdict is therefore
**confirmed** - not because I like the draft, but because the database recorded no conviction for it.

```
$ docker compose -f ring/compose.yml exec -T n1 cqlsh < db/ai-model-proposal.cql
Warnings :
Keyspace 'gh' is not RF-rack-valid: the replication factor doesn't match the rack count in at least one datacenter.
A rack failure may reduce availability. ...

$ ./itsmlab.sh load 7 --keyspace-from db/ai-model-proposal.cql
itsmlab: loading the tables of ai-model-proposal.cql at 172.28.70.11:9042, 172.28.70.12:9042, 172.28.70.13:9042 with the practice slice (66249 events); B for a bucket column from comments
gh.events_by_repo: 66249 rows in 4.7 s (repo, day, bucket, created_at, event_id; bucket = event_id mod 4)
gh.events_by_actor: 66249 rows in 4.4 s (actor, day, bucket, created_at, event_id; bucket = event_id mod 32)
gh.events_by_ticket: skipped: gh.events_by_ticket: its key (ticket_id, at, phase) is made of ticket columns; the slice has no tickets (D-16)
next: `itsmlab guardrails 7 --keyspace <keyspace>` flushes every node and shows what the database recorded

$ ./itsmlab.sh guardrails 7 --keyspace gh
guardrails 7: 3 nodes flushed (gh) and read in 4 s
n1 (172.28.70.11): 0 record(s)
n2 (172.28.70.12): 0 record(s)
n3 (172.28.70.13): 0 record(s)
convicted:     none
not convicted: gh.events_by_actor, gh.events_by_repo, gh.events_by_ticket
```

Would D-05's bounds have changed it? No, and the arithmetic says why: the draft's B = 4 puts 1,500 events of one
repository at about 375 rows per partition and its B = 32 puts 12,000 events of one actor at about 375, both far
under 1,000, with a binomial spread of about 17 and 19 rows. The draft would have been refuted only by a table with
no bucket at all - which is exactly the instructor's schema, and the reason `## Guardrails` below exists. What I kept
for my own model is the same shape: the same two bucket counts, `(repo, day, bucket)` and `(actor, day, bucket)` as
partition keys, `(created_at, event_id)` as clustering columns, and `(ticket_id, at, phase)` for the tickets. What I
changed is small: I added the payload columns the draft left out (`type` in both event tables, `actor` in
`events_by_repo`, `repo` in `events_by_actor`) so that a row is readable without a second lookup, and I wrote the
tables in `db/schema.cql` myself with the same keys.

## Guardrails

The instructor's schema (`db/instructor-hot-partition.cql`: one partition per actor) loaded with the practice slice,
every node flushed, then `system.large_partitions` read on n1 by hand. The first `SELECT` is before the flush and
answers `(0 rows)`; the second is after it:

```
$ docker compose -f ring/compose.yml exec -T n1 cqlsh < db/instructor-hot-partition.cql
Warnings :
Keyspace 'instructor' is not RF-rack-valid: the replication factor doesn't match the rack count in at least one datacenter. ...

$ ./itsmlab.sh load 7 --keyspace-from db/instructor-hot-partition.cql
itsmlab: loading the tables of instructor-hot-partition.cql at 172.28.70.11:9042, 172.28.70.12:9042, 172.28.70.13:9042 with the practice slice (66249 events); B for a bucket column from nowhere: 1
instructor.events_by_repo: 66249 rows in 4.0 s (repo, created_at, event_id, actor, type)
instructor.events_by_actor: 66249 rows in 4.0 s (actor, created_at, event_id, repo, type)

$ docker compose -f ring/compose.yml exec n1 cqlsh -e "SELECT keyspace_name, table_name, partition_key, rows, partition_size FROM system.large_partitions WHERE keyspace_name = 'instructor' AND table_name = 'events_by_actor';"

 keyspace_name | table_name | partition_key | rows | partition_size
---------------+------------+---------------+------+----------------


(0 rows)

$ docker compose -f ring/compose.yml exec n1 nodetool flush instructor
$ docker compose -f ring/compose.yml exec n2 nodetool flush instructor
$ docker compose -f ring/compose.yml exec n3 nodetool flush instructor

$ docker compose -f ring/compose.yml exec n1 cqlsh -e "SELECT keyspace_name, table_name, partition_key, rows, partition_size FROM system.large_partitions WHERE keyspace_name = 'instructor' AND table_name = 'events_by_actor';"

 keyspace_name | table_name      | partition_key       | rows  | partition_size
---------------+-----------------+---------------------+-------+----------------
    instructor | events_by_actor | github-actions[bot] | 10792 |         711924

(1 rows)

$ ./itsmlab.sh guardrails 7 --keyspace instructor
guardrails 7: 3 nodes flushed (instructor) and read in 2 s
n1 (172.28.70.11): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 711924 bytes
n2 (172.28.70.12): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 711924 bytes
n3 (172.28.70.13): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 711924 bytes
convicted:     instructor.events_by_actor
not convicted: instructor.events_by_repo
```

Before the flush the answer is `(0 rows)` because nothing has been written to an SSTable yet: the records are
metadata inside SSTables, so an in-memory memtable has none to report. The flush writes the memtables out and the
record appears - on all three nodes, because with replication factor 3 every node holds and writes every partition,
and each node only judges its own SSTables. The row count is exact: 10,792 is `github-actions[bot]`'s events in this
15-minute window, 16 % of the 66,249 in the slice, and the table is one partition per actor, so those 10,792 rows are
one partition. `partition_size` is a property of the encoding rather than of the crime and moves slightly from ring
to ring (711,924 bytes here; the handout quotes 712,900 and 713,133 on other machines) - the row count is what D-17
fixes. `events_by_repo` is not convicted on this slice only because its largest repository has 521 events; D-05
allows a graded window 1,500, which is why my own `events_by_repo` is bucketed too.

## Model

The three queries, as `db/model.yaml` prepares them:

```
repo_events:   SELECT event_id FROM gh.events_by_repo   WHERE repo   = :repo   AND day = :day AND bucket IN :buckets AND created_at >= :from_ts AND created_at < :to_ts
actor_events:  SELECT event_id FROM gh.events_by_actor  WHERE actor  = :actor  AND day = :day AND bucket IN :buckets AND created_at >= :from_ts AND created_at < :to_ts
ticket_events: SELECT at, phase FROM gh.events_by_ticket WHERE ticket_id = :ticket_id
```

| table | partition key | clustering columns | B | rows per partition at D-05's bound | against 1,000 |
|---|---|---|---|---|---|
| `events_by_repo` | `(repo, day, bucket)` | `(created_at, event_id)` | 4 | 1,500 / 4 = 375, spread about 17 | the largest of four buckets about 440: 2.3x under |
| `events_by_actor` | `(actor, day, bucket)` | `(created_at, event_id)` | 32 | 12,000 / 32 = 375, spread about 19 | the largest of 32 buckets about 450: 2.2x under |
| `events_by_ticket` | `(ticket_id)` | `(at, phase)` | none | at most 4 | 250x under |

Each key answers its query without `ALLOW FILTERING` because the query names every column of the partition key
equality-wise - `repo`, `day` and the whole `bucket IN [0..B-1]` list, or `actor` in place of `repo` - and only then
restricts `created_at`, which is a clustering column, to the half-open range `[:from_ts, :to_ts)`. The bucket list is
not decoration: it is part of the partition key, so the coordinator has to be told every partition the window's rows
can live in, which is why the query asks all B of them and why the list has to be exact. No two events share a row:
`(created_at, event_id)` is unique because `event_id` is GitHub's own id, and two events of the same second differ in
it; without `event_id` in the key they would merge. The measured practice slice agrees with the arithmetic:
`github-actions[bot]`'s 10,792 events at B = 32 spread over 32 buckets of 294 to 367 rows, and at B = 16 over 646 to
707 - which is why 16 is the smallest value I would defend and I chose 32 for room. B = 12 would put the average at
exactly 1,000, so about half the buckets would be over and the table convicted on a window near the bound.

What the day bucket does and does not do. Inside one slice it divides nothing: every event of a 15-minute window has
the same UTC date, so `day` is a constant in the partition key and the 12,000 rows are split by `bucket` alone. What
it bounds is growth over months - a table that keeps every day would otherwise hand one bot one ever-growing
partition per identity. It is not a substitute for a bucket, and a model that stopped at `(actor, day)` would be
convicted on every slice.

What a bucket costs. `bucket IN :buckets` reads B partitions per query - 32 for one actor's window, 4 for one
repository's - so the price of the safety margin is 32 partition reads instead of one. The arithmetic, not the
practice slice, chose the numbers: 375 average with a spread of about 19 leaves more than two standard deviations of
slack at four times the average before anything reaches 1,000.

`events_by_ticket` needs no bucket because a ticket has at most four events, one per lifecycle phase
(`created`, `acknowledged`, `resolved`, `closed`), so `ticket_id` alone bounds the partition at 4 rows; the query
names it in full and needs no clustering range. `(at, phase)` is in the key because a ticket can reach two phases in
the same instant - the checker's own case, a ticket acknowledged at the instant it was created - and `at` alone would
then let one event overwrite the other. The stream loaded from `GET /dora/ticket-events` of my svcdesk (two tickets,
four events: one driven created → acknowledged → resolved, one left at created) came back with three rows for the
first ticket in `at` order and one for the second.

## CAP

Two of the three nodes stopped, then the four answers, in the order the handout runs them:

```
$ docker compose -f ring/compose.yml stop n2 n3
 Container itsm-lab7-n2-1 Stopping
 Container itsm-lab7-n3-1 Stopping
 Container itsm-lab7-n3-1 Stopped
 Container itsm-lab7-n2-1 Stopped

$ docker compose -f ring/compose.yml exec n1 nodetool status
Datacenter: datacenter1
=======================
Status=Up/Down/eXcluded
|/ State=Normal/Leaving/Joining/Moving
-- Address      Load      Tokens Owns Host ID                              Rack
UN 172.28.70.11 6.78 MiB  256    ?    91099fe6-b1c4-4767-86ae-b364b41e05cc rack1
DN 172.28.70.12 15.08 MiB 256    ?    6ad0e8b0-8be8-4b70-81f5-0e71f02eef23 rack1
DN 172.28.70.13 7.11 MiB  256    ?    68ee3f9a-4080-4f14-a15d-3b9c02baf099 rack1

$ docker compose -f ring/compose.yml exec n1 cqlsh -e "CONSISTENCY ONE; SELECT event_id FROM gh.events_by_actor WHERE actor = 'github-actions[bot]' AND day = '2025-01-15' AND bucket IN (0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31) AND created_at >= '2025-01-15 15:00:00+0000' AND created_at < '2025-01-15 15:00:02+0000';"
Consistency level set to ONE.

 event_id
-------------
 45588038818
 45588039013
 45588038824
 45588038153
 45588039114
 45588038539
 45588038155
 45588038220
 45588038284
 45588038670
 45588038096
 45588038448
 45588038097
 45588038325
 45588038902
 45588038776
 45588038808
 45588039128
 45588039065
 45588038682
 45588038655

(21 rows)

$ docker compose -f ring/compose.yml exec n1 cqlsh -e "CONSISTENCY QUORUM; SELECT event_id FROM gh.events_by_actor WHERE actor = 'github-actions[bot]' AND day = '2025-01-15' AND bucket IN (0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31) AND created_at >= '2025-01-15 15:00:00+0000' AND created_at < '2025-01-15 15:00:02+0000';"
<stdin>:1:NoHostAvailable: ('Unable to complete the operation against any hosts', {<Host: 172.28.70.11:9042 datacenter1>: Unavailable('Error from server: code=1000 [Unavailable exception] message="Cannot achieve consistency level for cl QUORUM. Requires 2, alive 1" info={'consistency': 'QUORUM', 'required_replicas': 2, 'alive_replicas': 1}')})
Consistency level set to QUORUM.

$ docker compose -f ring/compose.yml exec n1 cqlsh --request-timeout=90 -e "CREATE TABLE gh.cap_probe (pk int PRIMARY KEY);"
<stdin>:1:NoHostAvailable: ('Unable to complete the operation against any hosts', {<Host: 172.28.70.11:9042 datacenter1>: <Error from server: code=0000 [Server error] message="group [f6cc6ec0-f73b-11f1-9896-0f619b252add] raft operation [read_barrier] timed out, there is no raft quorum, total voters count 3, alive voters count 1, dead voters [6ad0e8b0-8be8-4b70-81f5-0e71f02eef23,68ee3f9a-4080-4f14-a15d-3b9c02baf099]">})
real    1m0,434s

$ docker compose -f ring/compose.yml start n2 n3
 Container itsm-lab7-n1-1 Waiting
 Container itsm-lab7-n3-1 Starting
 Container itsm-lab7-n2-1 Starting
 Container itsm-lab7-n3-1 Started
 Container itsm-lab7-n2-1 Started

$ docker compose -f ring/compose.yml exec n1 nodetool status
Datacenter: datacenter1
=======================
Status=Up/Down/eXcluded
|/ State=Normal/Leaving/Joining/Moving
-- Address      Load      Tokens Owns Host ID                              Rack
UN 172.28.70.11 15.12 MiB 256    ?    91099fe6-b1c4-4767-86ae-b364b41e05cc rack1
UN 172.28.70.12 15.19 MiB 256    ?    6ad0e8b0-8be8-4b70-81f5-0e71f02eef23 rack1
UN 172.28.70.13 15.24 MiB 256    ?    68ee3f9a-4080-4f14-a15d-3b9c02baf099 rack1
```

The four answers, and what each is. At `ONE` the read needs one replica of the row's three, n1 is alive and it is a
replica of every partition (RF 3 on three nodes), so it answers from its own data: 21 rows, the events of those two
seconds. At `QUORUM` the same read needs two of the three replicas, the coordinator counts one alive replica before
it sends anything, and it refuses at once - this is the data plane, and the refusal is the honest answer rather than
a stale one. The `CREATE TABLE` is the control plane: a schema change is a Raft operation on group 0, whose
three-voter majority needs two live voters, and n1 has one. It does not refuse at once because Raft waits for the
quorum to come back; after 60 seconds (`group0_raft_op_timeout_in_ms`) it gives up and says `there is no raft quorum`,
and the table is not created - `DESCRIBE TABLE gh.cap_probe` afterwards answered `Table 'cap_probe' not found`. The
60 s is why `--request-timeout=90`: cqlsh's own default of 10 s would have printed an `OperationTimedOut`, which is
the client giving up and not the database's answer. The ring then came back with three `UN` and any schema change
would go through again: the data plane kept serving at `ONE` through the whole outage, the control plane stopped.

## Stress

```
$ docker run --rm --network itsm-lab7_ring scylladb/cassandra-stress:3.21.1 \
    write n=60000 cl=QUORUM -schema "replication(strategy=NetworkTopologyStrategy,replication_factor=3)" \
    -rate threads=32 fixed=2000/s -node 172.28.70.11 -mode native cql3

Results:
Op rate                   :    1,987 op/s  [WRITE: 1,987 op/s]
Partition rate            :    1,987 pk/s  [WRITE: 1,987 pk/s]
Row rate                  :    1,987 row/s [WRITE: 1,987 row/s]
Latency mean              :    0.2 ms [WRITE: 0.2 ms]
Latency median            :    0.2 ms [WRITE: 0.2 ms]
Latency 95th percentile   :    0.2 ms [WRITE: 0.2 ms]
Latency 99th percentile   :    0.3 ms [WRITE: 0.3 ms]
Latency 99.9th percentile :    0.3 ms [WRITE: 0.3 ms]
Latency max               :    1.3 ms [WRITE: 1.3 ms]
Total partitions          :     60,000 [WRITE: 60,000]
Total errors              :          0 [WRITE: 0]
Total operation time      : 00:00:30
```

The op rate is 1,987 against a fixed 2,000/s, 0.7 % low, so the ring kept the rate the run asked for: 60,000 writes
plus 15,000 of warmup in 30 seconds, and no error. p99 and p99.9 are both 0.3 ms because on this ring the body of the
distribution is one millisecond wide: 99.9 % of the writes finished inside 0.3 ms, which is the fastest bin the tool
prints at this resolution, so the two percentiles landed in the same bin. The maximum, 1.3 ms, is a different
question: it is the single slowest write of the 60,000, and it waited for something the p99 does not see - a memtable
flush or compaction on one of the three replicas, a scheduling delay on a 1-shard node running beside five other
containers, a GC pause in the client, or simply the reordering of a batch of acks at `cl=QUORUM`, where a write
returns only when two replicas have it. Those are the only writes that can be an order of magnitude slower than the
rest, and a single maximum cannot tell which; what it does tell is that the tail is one in 60,000, not systematic.
`-rate fixed=2000/s` is what makes those numbers mean anything. The tool's default, and `throttle=`, measure service
time from the moment an operation actually started, so a stall that delays the 2,000 operations behind it is
invisible: the queue waits, the slow period is never sampled, and the percentiles report the good period as if it
were the whole run (coordinated omission, Lecture 3's wrk2 argument). `fixed=` measures each operation from the
moment it should have started, so the stall is charged to the operations that suffered it. And `cl=QUORUM` on RF 3,
`NetworkTopologyStrategy`, means each of the 60,000 writes was acknowledged by two of the three replicas before the
tool counted it - the ring's default of `LOCAL_ONE` and RF 1 would have measured one replica answering itself.
