-- Server-side AI request guardrails.
-- One row per account/user and UTC day or minute. No client can alter counters.
CREATE TABLE IF NOT EXISTS ai_usage_counters (
  scope_key TEXT NOT NULL,
  period_key TEXT NOT NULL,
  request_count INTEGER NOT NULL DEFAULT 0 CHECK (request_count >= 0),
  PRIMARY KEY (scope_key, period_key)
);

CREATE INDEX IF NOT EXISTS ai_usage_period_idx
  ON ai_usage_counters(period_key);
