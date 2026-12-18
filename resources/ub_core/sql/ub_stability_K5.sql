-- K5: durable intent for two-leg wallet moves (Qbox persistence remains external).
-- No existing balance, ownership, item or journal row is modified.
CREATE TABLE ub_wallet_moves (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 sender VARCHAR(50) NOT NULL, recipient VARCHAR(50) NOT NULL,
 from_account ENUM('cash','bank') NOT NULL, to_account ENUM('cash','bank') NOT NULL,
 amount INT UNSIGNED NOT NULL, fee INT UNSIGNED NOT NULL DEFAULT 0,
 sender_before BIGINT UNSIGNED NOT NULL, recipient_before BIGINT UNSIGNED NOT NULL,
 status ENUM('prepared','debiting','debited','crediting','credited','completed','rejected','review') NOT NULL DEFAULT 'prepared',
 review_stage VARCHAR(20) NULL,
 caller VARCHAR(64) NOT NULL,
 created_at BIGINT UNSIGNED NOT NULL, updated_at BIGINT UNSIGNED NOT NULL,
 INDEX ub_wallet_moves_sender(sender,status,id),
 INDEX ub_wallet_moves_recipient(recipient,status,id),
 CONSTRAINT ub_wallet_moves_rule CHECK(amount BETWEEN 1 AND 1000000 AND fee<=50 AND sender_before>=amount+fee AND updated_at>=created_at
   AND ((sender=recipient AND from_account<>to_account AND fee=0) OR (sender<>recipient AND from_account='bank' AND to_account='bank'))
   AND ((status='review' AND review_stage IS NOT NULL) OR (status<>'review' AND review_stage IS NULL)))
) ENGINE=InnoDB;
