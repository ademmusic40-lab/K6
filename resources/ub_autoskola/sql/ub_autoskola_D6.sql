CREATE TABLE IF NOT EXISTS ub_license_penalties (
 citizenid VARCHAR(64) NOT NULL, category VARCHAR(12) NOT NULL,
 points INT UNSIGNED NOT NULL DEFAULT 0, anchor_paydays BIGINT NOT NULL,
 suspended_until BIGINT NULL, PRIMARY KEY(citizenid,category)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_license_offences (
 reference VARCHAR(100) PRIMARY KEY, citizenid VARCHAR(64) NOT NULL,
 category VARCHAR(12) NOT NULL, offence VARCHAR(40) NOT NULL,
 points INT NOT NULL, issuer VARCHAR(100) NOT NULL,
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;
