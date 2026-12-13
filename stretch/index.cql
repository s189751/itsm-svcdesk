-- ai-generated: 10% - an assistant suggested the index column; the choice and the write-up are mine
-- Stretch 3 (DATA-SPEC.md D-23): a secondary index is a materialized view. The keyspace of db/schema.cql is a
-- tablets keyspace with RF 3 on a one-rack ring and refuses an index, so the copy lives in a vnode keyspace.
CREATE KEYSPACE IF NOT EXISTS gh_vnodes
  WITH replication = {'class': 'NetworkTopologyStrategy', 'replication_factor': 3}
  AND tablets = {'enabled': false};

-- A copy of gh.events_by_actor: the same columns, types and primary key.
-- buckets: 32
CREATE TABLE IF NOT EXISTS gh_vnodes.events_by_actor (
  actor text,
  day date,
  bucket int,
  created_at timestamp,
  event_id text,
  type text,
  repo text,
  PRIMARY KEY ((actor, day, bucket), created_at, event_id)
) WITH CLUSTERING ORDER BY (created_at DESC, event_id ASC);

-- The index: on `actor`, the column the hot actor is hottest in - the view is partitioned by actor alone.
CREATE INDEX IF NOT EXISTS events_by_actor_actor_idx ON gh_vnodes.events_by_actor (actor);
