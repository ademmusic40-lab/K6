-- Apply AFTER E5. Stop ub_vehicles and back up the database first.
CREATE TABLE IF NOT EXISTS ub_fuel_stock (
 station VARCHAR(32) NOT NULL, fuel VARCHAR(16) NOT NULL,
 stock DECIMAL(12,4) UNSIGNED NOT NULL, capacity DECIMAL(12,4) UNSIGNED NOT NULL,
 PRIMARY KEY(station,fuel)
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_fuel_cans (
 citizenid VARCHAR(50) NOT NULL PRIMARY KEY, fuel VARCHAR(16) NULL,
 units DECIMAL(8,4) UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB;
CREATE TABLE IF NOT EXISTS ub_fuel_operations (
 id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
 citizenid VARCHAR(50) NOT NULL, vin CHAR(36) NULL, station VARCHAR(32) NULL,
 fuel VARCHAR(16) NOT NULL, action VARCHAR(16) NOT NULL,
 units DECIMAL(10,4) UNSIGNED NOT NULL, amount INT UNSIGNED NOT NULL,
 status VARCHAR(24) NOT NULL DEFAULT 'pending',
 created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 INDEX(vin,status), INDEX(citizenid,status), INDEX(station,fuel,status)
) ENGINE=InnoDB;
-- INSERT IGNORE intentionally preserves stock after future deployments.
INSERT IGNORE INTO ub_fuel_stock (station,fuel,stock,capacity) VALUES
('route68','petrol',10000,15000),('route68','diesel',10000,15000),('route68','electric',3000,5000),
('davis','petrol',10000,15000),('davis','diesel',10000,15000),('davis','electric',3000,5000),
('little_seoul','petrol',10000,15000),('little_seoul','diesel',10000,15000),('little_seoul','electric',3000,5000),
('el_rancho','petrol',10000,15000),('el_rancho','diesel',10000,15000),
('sandy','petrol',10000,15000),('sandy','diesel',10000,15000),('sandy','electric',3000,5000),
('puerto','petrol',8000,12000),('puerto','diesel',8000,12000),
('alamo','petrol',8000,12000),('alamo','diesel',8000,12000),
('lsia','aviation',20000,30000),('sandy_air','aviation',15000,25000);
