CREATE TABLE players (id TEXT PRIMARY KEY NOT NULL, state TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0);
--> statement-breakpoint
CREATE TABLE events (user_id TEXT NOT NULL, event_id TEXT NOT NULL, action TEXT NOT NULL, contributed INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, PRIMARY KEY(user_id,event_id));
--> statement-breakpoint
CREATE INDEX events_community ON events(contributed);
