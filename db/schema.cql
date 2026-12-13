-- ai-generated: 10% - an assistant suggested the bucket counts and fixed my CQL syntax; the keys, buckets and arithmetic are mine
-- Lab 7 model (DATA-SPEC.md D-03, D-06 to D-11). Keyspace of db/model.yaml; tablets by default.
CREATE KEYSPACE IF NOT EXISTS gh
  WITH replication = {'class': 'NetworkTopologyStrategy', 'replication_factor': 3};

-- Query repo_events: the events of one repository in a window of at most 15 minutes.
-- The window is a clustering range, so the query needs no ALLOW FILTERING.
-- buckets: 4
CREATE TABLE IF NOT EXISTS gh.events_by_repo (
  repo text,
  day date,
  bucket int,
  created_at timestamp,
  event_id text,
  type text,
  actor text,
  PRIMARY KEY ((repo, day, bucket), created_at, event_id)
) WITH CLUSTERING ORDER BY (created_at DESC, event_id ASC);

-- Query actor_events: the events of one actor in such a window.
-- buckets: 32
CREATE TABLE IF NOT EXISTS gh.events_by_actor (
  actor text,
  day date,
  bucket int,
  created_at timestamp,
  event_id text,
  type text,
  repo text,
  PRIMARY KEY ((actor, day, bucket), created_at, event_id)
) WITH CLUSTERING ORDER BY (created_at DESC, event_id ASC);

-- Query ticket_events: every event of one ticket, from Lab 2's GET /dora/ticket-events.
-- No bucket: a ticket has at most four events (D-06).
CREATE TABLE IF NOT EXISTS gh.events_by_ticket (
  ticket_id text,
  at timestamp,
  phase text,
  priority text,
  state text,
  day date,
  PRIMARY KEY (ticket_id, at, phase)
) WITH CLUSTERING ORDER BY (at ASC, phase ASC);
