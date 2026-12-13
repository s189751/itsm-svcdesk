<!-- ai-generated: 15% - an assistant suggested the index column and helped format the prose; the transcript is the ring's -->
# Stretch 3 - a secondary index is a materialized view (D-23)

`stretch/index.cql` creates `gh_vnodes`, a keyspace with `tablets = {'enabled': false}` and RF 3, a copy of
`gh.events_by_actor` with the same columns, types and key, and one index on its `actor` column. The keyspace of
`db/schema.cql` (`gh`, tablets, RF 3 on a one-rack ring) refuses an index - a view needs an RF-rack-valid keyspace,
and RF 3 against one rack is not - so the copy lives in a vnode keyspace.

The two `system_schema.views` reads below were taken before and after applying the file, and the last two were taken
after loading the practice slice into the copy and flushing every node:

```
$ docker compose -f ring/compose.yml exec n1 cqlsh -e "SELECT keyspace_name, view_name, base_table_name FROM system_schema.views;"

 keyspace_name | view_name | base_table_name
---------------+-----------+-----------------


(0 rows)

$ docker compose -f ring/compose.yml exec -T n1 cqlsh < stretch/index.cql

$ docker compose -f ring/compose.yml exec n1 cqlsh -e "SELECT keyspace_name, view_name, base_table_name FROM system_schema.views;"

 keyspace_name | view_name                       | base_table_name
---------------+---------------------------------+-----------------
     gh_vnodes | events_by_actor_actor_idx_index | events_by_actor

(1 rows)

$ docker compose -f ring/compose.yml exec n1 cqlsh -e "SELECT column_name, kind, position, type FROM system_schema.columns WHERE keyspace_name = 'gh_vnodes' AND table_name = 'events_by_actor_actor_idx_index';"

 column_name | kind          | position | type
-------------+---------------+----------+-----------
       actor | partition_key |        0 |      text
      bucket |    clustering |        2 |       int
  created_at |    clustering |        3 | timestamp
         day |    clustering |        1 |      date
    event_id |    clustering |        4 |      text
   idx_token |    clustering |        0 |    bigint

(6 rows)

$ ./itsmlab.sh load 7 --keyspace-from stretch/index.cql
gh_vnodes.events_by_actor: 66249 rows in 4.7 s (actor, day, bucket, created_at, event_id, repo, type; bucket = event_id mod 32)

$ ./itsmlab.sh guardrails 7 --keyspace gh_vnodes
guardrails 7: 3 nodes flushed (gh_vnodes) and read in 2 s; views read with their tables: gh_vnodes.events_by_actor_actor_idx_index
n1 (172.28.70.11): 3 record(s)
  gh_vnodes.events_by_actor_actor_idx_index large_partitions  partition 'github-actions[bot]' 6215 rows 289428 bytes
  gh_vnodes.events_by_actor_actor_idx_index large_partitions  partition 'github-actions[bot]' 3569 rows 164179 bytes
  gh_vnodes.events_by_actor_actor_idx_index large_partitions  partition 'github-actions[bot]' 1008 rows 46359 bytes
n2 (172.28.70.12): 2 record(s)
  gh_vnodes.events_by_actor_actor_idx_index large_partitions  partition 'github-actions[bot]' 7094 rows 330741 bytes
  gh_vnodes.events_by_actor_actor_idx_index large_partitions  partition 'github-actions[bot]' 2839 rows 130601 bytes
n3 (172.28.70.13): 2 record(s)
  gh_vnodes.events_by_actor_actor_idx_index large_partitions  partition 'github-actions[bot]' 7148 rows 333279 bytes
  gh_vnodes.events_by_actor_actor_idx_index large_partitions  partition 'github-actions[bot]' 2922 rows 134392 bytes
convicted:     gh_vnodes.events_by_actor_actor_idx_index (a view of events_by_actor)
not convicted: gh_vnodes.events_by_actor
```

What it means. The index is not an accelerator bolted onto the table: `system_schema.views` names it as a view, and
`system_schema.columns` shows its key - the indexed column, `actor`, is its **partition key**, and the base table's
key (`day`, `bucket`, `created_at`, `event_id`) follows as clustering columns (with `idx_token` in front of them for
the lookup). A view is a table: it stores its own copy of every row, it is written on the same path as the base write,
and the database judges it under its own name.

That is exactly what the conviction shows. The base table `gh_vnodes.events_by_actor` is not convicted - it is the
same bucketed key as `gh.events_by_actor`, 32 buckets for `github-actions[bot]`'s 10,792 events - but the view is,
on every node: the view is partitioned by `actor` alone, so the bucket that kept the base table's partitions at about
337 rows does nothing for it, and `github-actions[bot]` lands in one view partition of thousands of rows per SSTable.
The rows differ per node because each node wrote its own share of the index updates: the count on one node is not the
table's row count, it is one SSTable's. Adding a secondary index on a hot column reintroduces the hot partition the
bucket was there to avoid - and, as D-12 says, a view built on a table is judged the same way.
