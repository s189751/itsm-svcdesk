CREATE KEYSPACE IF NOT EXISTS gh
  WITH replication = {'class': 'NetworkTopologyStrategy', 'datacenter1': 3};

-- buckets: 4
CREATE TABLE IF NOT EXISTS gh.events_by_repo (
  repo text,
  day date,
  bucket int,
  created_at timestamp,
  event_id text,
  PRIMARY KEY ((repo, day, bucket), created_at, event_id)
);

-- buckets: 32
CREATE TABLE IF NOT EXISTS gh.events_by_actor (
  actor text,
  day date,
  bucket int,
  created_at timestamp,
  event_id text,
  PRIMARY KEY ((actor, day, bucket), created_at, event_id)
);

CREATE TABLE IF NOT EXISTS gh.events_by_ticket (
  ticket_id text,
  at timestamp,
  phase text,
  priority text,
  state text,
  day date,
  PRIMARY KEY (ticket_id, at, phase)
);
