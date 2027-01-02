-- Accounts details
CREATE TABLE accounts (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    owner_id BIGINT NOT NULL,
    currency VARCHAR(3) NOT NULL DEFAULT 'USD',
    balance NUMERIC(15, 2) NOT NULL DEFAULT 0 CHECK (balance >= 0),
    account_status VARCHAR(20) NOT NULL CHECK (account_status IN ('ACTIVE', 'SUSPENDED', 'LOCKED', 'DISABLED', 'DELETED')), -- ACTIVE, SUSPENDED, LOCKED, DISABLED, DELETED...
    creation_date TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Transaction table
CREATE TABLE transactions (
    transaction_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    a_from BIGINT, -- FROM ACCOUNT 1
    a_to BIGINT, -- TO ACCOUNT 2
    transaction_type VARCHAR(15) NOT NULL DEFAULT 'TRANSFER' CHECK (transaction_type IN ('DEPOSIT', 'WITHDRAWAL', 'TRANSFER')), -- DEPOSIT, WITHDRAWAL, TRANSFER
    amount NUMERIC(15, 2) NOT NULL CHECK (amount > 0), -- 1000.92
    currency VARCHAR(3) NOT NULL DEFAULT 'USD',
    t_status VARCHAR(15) NOT NULL DEFAULT 'PENDING' CHECK (t_status IN ('TRANSFERRED', 'PENDING', 'DECLINED')), -- TRANSFERRED, PENDING, DECLINED
    creation_date TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT fk_a_from FOREIGN KEY (a_from) REFERENCES accounts(id),
    CONSTRAINT fk_a_to FOREIGN KEY (a_to) REFERENCES accounts(id),
    CONSTRAINT t_restrictions CHECK (
        (transaction_type = 'TRANSFER' AND a_from <> a_to AND a_from IS NOT NULL AND a_to IS NOT NULL) OR
        (transaction_type = 'DEPOSIT' AND a_to IS NOT NULL AND a_from IS NULL) OR
        (transaction_type = 'WITHDRAWAL' AND a_from IS NOT NULL AND a_to IS NULL)
    )
);

-- All transactions history
CREATE TABLE ledger_entries (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    transaction_id BIGINT NOT NULL,
    account_id BIGINT NOT NULL,
    amount NUMERIC(15, 2) NOT NULL,
    direction VARCHAR(3) NOT NULL DEFAULT 'IN' CONSTRAINT debit_validation CHECK (debit IN ('IN','OUT')), -- IN, OUT
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT fk_a FOREIGN KEY (account_id) REFERENCES accounts(id),
    CONSTRAINT fk_t FOREIGN KEY (transaction_id) REFERENCES transactions(transaction_id),
    CONSTRAINT amount_check CHECK (amount > 0)
);

-- Idempotency keys table
-- GET, HEAD, PUT, DELETE, OPTIONS - already idenpotent methods
-- POST, PATCH - not already idempotent
CREATE TABLE idempotency_keys (
    idempotency_key TEXT NOT NULL, -- Unique identifier
    scope TEXT NOT NULL, -- Any other identifier like transaction id or account id to not collide
    request_hash TEXT NOT NULL, -- sha256 - hash fingerprint to prevent using previous idenpotent key
    k_status VARCHAR(20) NOT NULL DEFAULT 'IN_PROGRESS' CHECK (k_status IN ('IN_PROGRESS','COMPLETED','REJECTED')), -- Status of operation
    response_code INT, -- HTTP response like 404, 200, 201
    response_body jsonb, -- Json string of that response with answer for client
    locked_until TIMESTAMPTZ, -- Prevent any actions until worker is done
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(), -- Creation date
    expires_at TIMESTAMPTZ NOT NULL, -- Cleanup timestamp
    PRIMARY KEY ( idempotency_key, scope )
);
