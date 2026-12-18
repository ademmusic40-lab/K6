-- E9: evidence of the last attempted payday phase; existing unresolved claims stay unresolved.
ALTER TABLE ub_payday_runs
 ADD COLUMN IF NOT EXISTS stage VARCHAR(32) NOT NULL DEFAULT 'legacy_unknown',
 ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP;
