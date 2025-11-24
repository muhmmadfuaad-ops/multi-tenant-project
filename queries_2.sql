-- 1) table definition queries

-- ENUMS

CREATE TYPE role AS ENUM ('ADMIN', 'USER');
CREATE TYPE product_status AS ENUM ('DRAFT', 'PUBLISHED', 'OUT_OF_STOCK', 'ARCHIVED');
CREATE TYPE order_status AS ENUM ('PENDING', 'CONFIRMED', 'SHIPPED', 'DELIVERED', 'CANCELLED');
CREATE TYPE payment_status AS ENUM ('PENDING', 'COMPLETED', 'FAILED', 'REFUNDED');
CREATE TYPE session_status AS ENUM ('ACTIVE', 'LOGGED_OUT', 'REVOKED', 'EXPIRED');
CREATE TYPE otp_type AS ENUM ('PHONE', 'EMAIL');


-- TENANTS

CREATE TABLE tenants (
                         id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
                         name TEXT NOT NULL,
                         domain TEXT UNIQUE,
                         created_at TIMESTAMPTZ DEFAULT NOW(),
                         updated_at TIMESTAMPTZ DEFAULT NOW(),
                         deleted_at TIMESTAMPTZ
);


-- USERS

CREATE TABLE users (
                       id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
                       email TEXT,
                       phone TEXT,
                       name TEXT,
                       password_hash TEXT,
                       role role NOT NULL DEFAULT 'USER',
                       tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
                       created_at TIMESTAMPTZ DEFAULT NOW(),
                       updated_at TIMESTAMPTZ DEFAULT NOW(),
                       deleted_at TIMESTAMPTZ,
                       UNIQUE (email, tenant_id),
                       UNIQUE (phone, tenant_id)
);


-- OTP

CREATE TABLE otps (
                      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
                      code TEXT NOT NULL,
                      type otp_type NOT NULL,
                      verified BOOLEAN DEFAULT FALSE,
                      expires_at TIMESTAMPTZ NOT NULL,
                      user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                      created_at TIMESTAMPTZ DEFAULT NOW(),
                      used_at TIMESTAMPTZ
);


-- SESSIONS

CREATE TABLE sessions (
                          id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
                          user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                          refresh_token TEXT NOT NULL,
                          status session_status DEFAULT 'ACTIVE',
                          expires_at TIMESTAMPTZ NOT NULL,
                          user_agent TEXT,
                          ip_address TEXT,
                          ip_meta JSONB,
                          created_at TIMESTAMPTZ DEFAULT NOW(),
                          updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_sessions_user_id ON sessions(user_id);


-- PRODUCTS

CREATE TABLE products (
                          id TEXT PRIMARY KEY DEFAULT gen_random_uuid(),
                          name TEXT NOT NULL,
                          description TEXT,
                          price FLOAT NOT NULL,
                          status product_status DEFAULT 'DRAFT',
                          stock INT DEFAULT 0,
                          tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
                          seller_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                          created_at TIMESTAMPTZ DEFAULT NOW(),
                          updated_at TIMESTAMPTZ DEFAULT NOW(),
                          deleted_at TIMESTAMPTZ,
                          UNIQUE(name, tenant_id)
);


-- CATEGORIES

CREATE TABLE categories (
                            id TEXT PRIMARY KEY DEFAULT gen_random_uuid(),
                            name TEXT NOT NULL,
                            created_at TIMESTAMPTZ DEFAULT NOW(),
                            updated_at TIMESTAMPTZ DEFAULT NOW(),
                            deleted_at TIMESTAMPTZ
);


-- PRODUCT <-> CATEGORY MANY-TO-MANY

CREATE TABLE product_categories (
                                    product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
                                    category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
                                    PRIMARY KEY (product_id, category_id)
);


-- ORDERS

CREATE TABLE orders (
                        id TEXT PRIMARY KEY DEFAULT gen_random_uuid(),
                        total_amount FLOAT NOT NULL,
                        status order_status DEFAULT 'PENDING',
                        payment_status payment_status DEFAULT 'PENDING',
                        buyer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                        tenant_id UUID NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
                        created_at TIMESTAMPTZ DEFAULT NOW(),
                        updated_at TIMESTAMPTZ DEFAULT NOW(),
                        deleted_at TIMESTAMPTZ
);


-- ORDER ITEMS

CREATE TABLE order_items (
                             id TEXT PRIMARY KEY DEFAULT gen_random_uuid(),
                             order_id TEXT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
                             product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
                             quantity INT NOT NULL,
                             price FLOAT NOT NULL,
                             created_at TIMESTAMPTZ DEFAULT NOW(),
                             updated_at TIMESTAMPTZ DEFAULT NOW()
);


-- ADDRESSES

CREATE TABLE addresses (
                           id TEXT PRIMARY KEY DEFAULT gen_random_uuid(),
                           user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
                           line1 TEXT NOT NULL,
                           line2 TEXT,
                           city TEXT NOT NULL,
                           state TEXT NOT NULL,
                           postal TEXT NOT NULL,
                           country TEXT NOT NULL,
                           created_at TIMESTAMPTZ DEFAULT NOW(),
                           updated_at TIMESTAMPTZ DEFAULT NOW(),
                           deleted_at TIMESTAMPTZ
);


-- TRIGGERS FOR updated_at

CREATE OR REPLACE FUNCTION update_updated_at_column()
    RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add trigger to all tables with updated_at
DO $$
    DECLARE
        tbl text;
    BEGIN
        FOR tbl IN SELECT table_name FROM information_schema.tables WHERE table_schema='public'
            LOOP
                EXECUTE format('
      CREATE TRIGGER %I_updated_at
      BEFORE UPDATE ON %I
      FOR EACH ROW
      EXECUTE FUNCTION update_updated_at_column();',
                               tbl, tbl);
            END LOOP;
    END$$;

-- 2) data insertion queries

-- TENANTS

INSERT INTO tenants (id, name, domain)
VALUES
    ('11111111-1111-1111-1111-111111111111', 'Acme Corp', 'acme.com'),
    ('22222222-2222-2222-2222-222222222222', 'Beta LLC', 'beta.com');


-- USERS

INSERT INTO users (id, email, phone, name, password_hash, role, tenant_id)
VALUES
    ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'alice@acme.com', '1234567890', 'Alice', 'hash1', 'ADMIN', '11111111-1111-1111-1111-111111111111'),
    ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'bob@acme.com', '1234567891', 'Bob', 'hash2', 'USER', '11111111-1111-1111-1111-111111111111'),
    ('cccccccc-cccc-cccc-cccc-cccccccccccc', 'carol@beta.com', '9876543210', 'Carol', 'hash3', 'ADMIN', '22222222-2222-2222-2222-222222222222'),
    ('dddddddd-dddd-dddd-dddd-dddddddddddd', 'dave@beta.com', '9876543211', 'Dave', 'hash4', 'USER', '22222222-2222-2222-2222-222222222222');


-- CATEGORIES

INSERT INTO categories (id, name)
VALUES
    ('cat-1111', 'Electronics'),
    ('cat-2222', 'Books'),
    ('cat-3333', 'Clothing');


-- PRODUCTS

INSERT INTO products (id, name, description, price, status, stock, tenant_id, seller_id)
VALUES
    ('prod-aaaa', 'Laptop', 'High-end gaming laptop', 1500.00, 'PUBLISHED', 10, '11111111-1111-1111-1111-111111111111', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'),
    ('prod-bbbb', 'Smartphone', 'Latest smartphone', 800.00, 'PUBLISHED', 20, '11111111-1111-1111-1111-111111111111', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'),
    ('prod-cccc', 'Novel Book', 'Interesting novel', 20.00, 'PUBLISHED', 50, '22222222-2222-2222-2222-222222222222', 'cccccccc-cccc-cccc-cccc-cccccccccccc');


-- PRODUCT CATEGORIES (many-to-many)

INSERT INTO product_categories (product_id, category_id)
VALUES
    ('prod-aaaa', 'cat-1111'),
    ('prod-bbbb', 'cat-1111'),
    ('prod-cccc', 'cat-2222');


-- ORDERS

INSERT INTO orders (id, total_amount, status, payment_status, buyer_id, tenant_id)
VALUES
    ('order-1111', 2300.00, 'PENDING', 'PENDING', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '11111111-1111-1111-1111-111111111111'),
    ('order-2222', 40.00, 'CONFIRMED', 'COMPLETED', 'dddddddd-dddd-dddd-dddd-dddddddddddd', '22222222-2222-2222-2222-222222222222');


-- ORDER ITEMS

INSERT INTO order_items (id, order_id, product_id, quantity, price)
VALUES
    ('oi-1111', 'order-1111', 'prod-aaaa', 1, 1500.00),
    ('oi-1112', 'order-1111', 'prod-bbbb', 1, 800.00),
    ('oi-2221', 'order-2222', 'prod-cccc', 2, 20.00);


-- ADDRESSES

INSERT INTO addresses (id, user_id, line1, line2, city, state, postal, country)
VALUES
    ('addr-1111', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '123 Main St', 'Apt 1', 'New York', 'NY', '10001', 'USA'),
    ('addr-2222', 'dddddddd-dddd-dddd-dddd-dddddddddddd', '456 Market St', NULL, 'San Francisco', 'CA', '94105', 'USA');


-- SESSIONS

INSERT INTO sessions (id, user_id, refresh_token, status, expires_at, user_agent, ip_address, ip_meta)
VALUES
    ('sess-1111', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'rtoken1', 'ACTIVE', NOW() + interval '7 days', 'Chrome', '192.168.1.10', '{"os":"Windows"}'),
    ('sess-2222', 'dddddddd-dddd-dddd-dddd-dddddddddddd', 'rtoken2', 'ACTIVE', NOW() + interval '7 days', 'Firefox', '192.168.1.11', '{"os":"MacOS"}');


-- OTPs

INSERT INTO otps (id, code, type, verified, expires_at, user_id)
VALUES
    ('otp-1111', '123456', 'EMAIL', FALSE, NOW() + interval '10 minutes', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'),
    ('otp-2222', '654321', 'PHONE', TRUE, NOW() + interval '10 minutes', 'dddddddd-dddd-dddd-dddd-dddddddddddd');
