\set ON_ERROR_STOP off
BEGIN;
-- Account 1 creation test
INSERT INTO accounts (owner_id,currency,balance,account_status,creation_date) VALUES 
    (1,'USD',100.15,'ACTIVE',now()) RETURNING id AS acc1_id \gset
-- Account 2 creation test
INSERT INTO accounts (owner_id,currency,balance,account_status,creation_date) VALUES 
    (2,'USD',6500.63,'ACTIVE',now() + INTERVAL '1 hour') RETURNING id AS acc2_id \gset

-- Transfer transaction creation test
INSERT INTO transactions (a_from,a_to,transaction_type,amount,currency,t_status,creation_date)
    VALUES (
        :acc1_id,
        :acc2_id,
        'transfer',
        100.00,
        'USD',
        'transferred',
        now() + INTERVAL '2 hour'
    ) RETURNING transaction_id AS tr1_id \gset

INSERT INTO transactions (a_from,a_to,transaction_type,amount,currency,t_status,creation_date)
    VALUES (
        NULL,
        :acc1_id,
        'deposit',
        100.00,
        'USD',
        'transferred',
        now() + INTERVAL '3 hour'
    ) RETURNING transaction_id AS tr2_id \gset

INSERT INTO transactions (a_from,a_to,transaction_type,amount,currency,t_status,creation_date)
    VALUES (
        :acc1_id,
        NULL,
        'withdrawal',
        100.00,
        'USD',
        'transferred',
        now() + INTERVAL '4 hour'
    ) RETURNING transaction_id AS tr3_id \gset

SELECT * FROM transactions;

-- ledger entries for transactions
INSERT INTO ledger_entries (transaction_id,account_id,receiver_id,amount,debit,created_at)
    VALUES (
        :tr1_id,
        :acc1_id,
        :acc2_id,
        100.00,
        true,
        now() + INTERVAL '2 hour'
    ),
    (
        :tr1_id,
        :acc2_id,
        :acc1_id,
        100.00,
        false,
        now() + INTERVAL '2 hour'
    ) RETURNING *;

INSERT INTO ledger_entries (transaction_id,account_id,receiver_id,amount,debit,created_at)
    VALUES (
        :tr2_id,
        :acc1_id,
        NULL,
        100.00,
        true,
        now() + INTERVAL '3 hour'
    ) RETURNING *;

INSERT INTO ledger_entries (transaction_id,account_id,receiver_id,amount,debit,created_at)
    VALUES (
        :tr3_id,
        :acc1_id,
        NULL,
        100.00,
        false,
        now() + INTERVAL '4 hour'
    ) RETURNING *;

SAVEPOINT neg_self_transfer;
INSERT INTO transactions (a_from,a_to,transaction_type,amount,currency,t_status,creation_date)
    VALUES (
        :acc2_id,
        :acc2_id,
        'transfer',
        200.00,
        'USD',
        'transferred',
        now()
    ) RETURNING *;
ROLLBACK TO SAVEPOINT neg_self_transfer;

SAVEPOINT neg_null_sender;
INSERT INTO transactions (a_from,a_to,transaction_type,amount,currency,t_status,creation_date)
    VALUES (
        NULL,
        :acc2_id,
        'transfer',
        200.00,
        'USD',
        'transferred',
        now()
    ) RETURNING *;
ROLLBACK TO SAVEPOINT neg_null_sender;

SAVEPOINT neg_transfer;
INSERT INTO transactions (a_from,a_to,transaction_type,amount,currency,t_status,creation_date)
    VALUES (
        :acc1_id,
        :acc2_id,
        'transfer',
        -1.00,
        'USD',
        'transferred',
        now()
    ) RETURNING *;
ROLLBACK TO SAVEPOINT neg_transfer;

SAVEPOINT neg_invalid_state;
INSERT INTO transactions (a_from,a_to,transaction_type,amount,currency,t_status,creation_date)
    VALUES (
        :acc1_id,
        :acc2_id,
        'hacked',
        100.00,
        'USD',
        'transferred',
        now()
    ) RETURNING *;
ROLLBACK TO SAVEPOINT neg_invalid_state;
\set ON_ERROR_STOP on
ROLLBACK;