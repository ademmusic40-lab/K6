-- E7.1: preserve older public storage for collection only; no new public storage.
ALTER TABLE ub_garages ADD COLUMN IF NOT EXISTS ub_locked TINYINT UNSIGNED NOT NULL DEFAULT 1,
 ADD COLUMN IF NOT EXISTS ub_rent_price INT UNSIGNED NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS ub_asset_operations (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,asset_kind VARCHAR(12) NOT NULL,asset_id INT NOT NULL,
 operation VARCHAR(16) NOT NULL,buyer VARCHAR(50) NOT NULL DEFAULT '',seller VARCHAR(50) NOT NULL DEFAULT '',
 amount INT UNSIGNED NOT NULL,tax INT UNSIGNED NOT NULL DEFAULT 0,status VARCHAR(24) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,INDEX(asset_kind,asset_id,status),INDEX(buyer,status),INDEX(seller,status)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_asset_leases (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,asset_kind VARCHAR(12) NOT NULL,asset_id INT NOT NULL,
 landlord VARCHAR(50) NOT NULL,tenant VARCHAR(50) NOT NULL,price INT UNSIGNED NOT NULL,
 status VARCHAR(16) NOT NULL DEFAULT 'active',created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX(asset_kind,asset_id,status),INDEX(tenant,status),INDEX(landlord,status)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_asset_rent_payments (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,lease_id BIGINT UNSIGNED NOT NULL,hour_id BIGINT NOT NULL,
 landlord VARCHAR(50) NOT NULL,tenant VARCHAR(50) NOT NULL,amount INT UNSIGNED NOT NULL,
 status VARCHAR(24) NOT NULL DEFAULT 'pending',created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY lease_hour(lease_id,hour_id),INDEX(landlord,status),INDEX(tenant,status)
) ENGINE=InnoDB;
-- Rental earnings remain claimable by their recorded landlord, even while offline.
CREATE TABLE IF NOT EXISTS ub_asset_rent_credits (
 citizenid VARCHAR(50) PRIMARY KEY,balance BIGINT UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB;
-- Existing legacy tenants are retained; explicitly migrate active valid residential leases before switching paydays.
INSERT INTO ub_asset_leases(asset_kind,asset_id,landlord,tenant,price,status)
 SELECT 'property',p.id,p.owner,m.citizenid,p.rent_price,'active'
 FROM ub_players_meta m JOIN ub_properties p ON p.id=m.rented_prop_id
 WHERE p.owner IS NOT NULL AND p.owner<>m.citizenid AND p.rent_price>=10
 AND NOT EXISTS(SELECT 1 FROM ub_asset_leases l WHERE l.asset_kind='property' AND l.asset_id=p.id AND l.tenant=m.citizenid);
-- Old public garages are deliberately not deleted; historical stored vehicles may be retrieved.
