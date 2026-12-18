CREATE TABLE IF NOT EXISTS ub_payday_runs (
 citizenid VARCHAR(50) NOT NULL,
 hour_id BIGINT NOT NULL,
 status ENUM('pending','completed') NOT NULL DEFAULT 'pending',
 job_key VARCHAR(64) NULL,
 base_pay INT UNSIGNED NULL,
 task_pay INT UNSIGNED NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY (citizenid,hour_id), KEY pending_lookup (citizenid,status)
) ENGINE=InnoDB;
