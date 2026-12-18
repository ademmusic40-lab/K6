-- Optional smoke test on a BACKUP/TEST DB only, after all 68 migrations.
-- No Qbox balances are accessed; rollback leaves no wallet journal row.
START TRANSACTION;
INSERT INTO ub_wallet_moves(sender,recipient,from_account,to_account,amount,fee,sender_before,recipient_before,caller,created_at,updated_at)
 VALUES ('K5_TEST_DUMMY_A','K5_TEST_DUMMY_B','bank','bank',200,5,1000,500,'k5_sql_smoke',UNIX_TIMESTAMP(),UNIX_TIMESTAMP());
SET @k5_test_move=LAST_INSERT_ID();
UPDATE ub_wallet_moves SET status='debiting' WHERE id=@k5_test_move AND status='prepared';
SELECT ROW_COUNT() AS expect_one;
UPDATE ub_wallet_moves SET status='debiting' WHERE id=@k5_test_move AND status='prepared';
SELECT ROW_COUNT() AS expect_zero;
UPDATE ub_wallet_moves SET status='review',review_stage='debiting' WHERE id=@k5_test_move AND status='debiting';
SELECT status,review_stage FROM ub_wallet_moves WHERE id=@k5_test_move;
ROLLBACK;
SELECT COUNT(*) AS expect_zero FROM ub_wallet_moves WHERE id=@k5_test_move;
