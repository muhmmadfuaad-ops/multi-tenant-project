-- 1) table creation queries
-- Tenants table
CREATE TABLE tenants (
                         id SERIAL PRIMARY KEY,
                         name VARCHAR(255) NOT NULL,
                         subdomain VARCHAR(100) UNIQUE NOT NULL,
                         created_at TIMESTAMPTZ DEFAULT NOW(),
                         config JSONB DEFAULT '{}'
);

-- Users table (tenant users - customers and admins)
CREATE TABLE users (
                       id SERIAL PRIMARY KEY,
                       tenant_id INTEGER references tenants(id) ON DELETE cascade,
                       email VARCHAR(255) NOT NULL UNIQUE,
                       name VARCHAR(255) NOT NULL,
                       username VARCHAR(100) UNIQUE,
                       phone_number VARCHAR(30),
                       password_hash VARCHAR(255) NOT null,
                       role VARCHAR(20) DEFAULT 'customer' CHECK (role IN ('admin', 'customer')),
                       created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Categories table
CREATE TABLE categories (
                            id SERIAL PRIMARY KEY,
                            tenant_id INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
                            name VARCHAR(255) NOT NULL,
                            parent_id INTEGER REFERENCES categories(id),
                            created_at TIMESTAMPTZ DEFAULT NOW(),
                            UNIQUE(tenant_id, name)
);

-- Products table
CREATE TABLE products (
                          id SERIAL PRIMARY KEY,
                          tenant_id INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
                          category_id INTEGER REFERENCES categories(id),
                          name VARCHAR(255) NOT NULL,
                          description TEXT,
                          price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
                          sku VARCHAR(100) NOT NULL,
                          created_at TIMESTAMPTZ DEFAULT NOW(),
                          UNIQUE(tenant_id, sku)
);

-- Carts table
CREATE TABLE carts (
                       id SERIAL PRIMARY KEY,
                       tenant_id INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
                       user_id INTEGER NOT NULL REFERENCES users(id),
                       status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'abandoned', 'converted')),
                       created_at TIMESTAMPTZ DEFAULT NOW(),
                       updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Cart items table
CREATE TABLE cart_items (
                            id SERIAL PRIMARY KEY,
                            tenant_id INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
                            cart_id INTEGER NOT NULL REFERENCES carts(id),
                            product_id INTEGER NOT NULL REFERENCES products(id),
                            quantity INTEGER NOT NULL CHECK (quantity > 0),
                            price_at_time DECIMAL(10,2) NOT NULL CHECK (price_at_time >= 0),
                            created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Orders table
CREATE TABLE orders (
                        id SERIAL PRIMARY KEY,
                        tenant_id INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
                        user_id INTEGER NOT NULL REFERENCES users(id),
                        order_status VARCHAR(20) DEFAULT 'pending' CHECK (order_status IN (
                                                                                           'pending', 'paid', 'processing', 'shipped', 'delivered', 'cancelled', 'refunded'
                            )),
                        total_amount DECIMAL(10,2) NOT NULL CHECK (total_amount >= 0),
                        shipping_address JSONB NOT NULL,
                        billing_address JSONB NOT NULL,
                        created_at TIMESTAMPTZ DEFAULT NOW(),
                        updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Order items table
CREATE TABLE order_items (
                             id SERIAL PRIMARY KEY,
                             tenant_id INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
                             order_id INTEGER NOT NULL REFERENCES orders(id),
                             product_id INTEGER NOT NULL REFERENCES products(id),
                             quantity INTEGER NOT NULL CHECK (quantity > 0),
                             unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
                             created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE reviews (
                         id SERIAL PRIMARY KEY,
                         tenant_id INTEGER REFERENCES tenants(id) ON DELETE CASCADE,
                         product_id INTEGER REFERENCES products(id) ON DELETE CASCADE,
                         user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
                         rating INTEGER NOT NULL CHECK (rating IN (1, 2, 3)),
                         comment TEXT,
                         created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2) data insertion queries
-- ============= TENANTS (7 rows) =============
INSERT INTO tenants (name, subdomain, config)
VALUES
    ('Tenant One', 't1', '{}'),
    ('Tenant Two', 't2', '{}'),
    ('Tenant Three', 't3', '{}'),
    ('Tenant Four', 't4', '{}'),
    ('Tenant Five', 't5', '{}'),
    ('Tenant Six', 't6', '{}'),
    ('Tenant Seven', 't7', '{}');

-- Users (7 rows)
INSERT INTO users (tenant_id, email, name, username, phone_number, password_hash, role)
VALUES
    (1, 'john.doe@example.com', 'John Doe', 'johndoe', '+1234567890', 'hashed_pw_1', 'admin'),
    (1, 'sarah.khan@example.com', 'Sarah Khan', 'sarahk', '+923001234567', 'hashed_pw_2', 'customer'),
    (2, 'ali.ahmed@example.com', 'Ali Ahmed', 'aliahmed', '+923111234567', 'hashed_pw_3', 'admin'),
    (2, 'fatima.z@example.com', 'Fatima Zahra', 'fatimaz', '+923221234567', 'hashed_pw_4', 'customer'),
    (3, 'michael.smith@example.com', 'Michael Smith', 'mikesmith', '+19876543210', 'hashed_pw_5', 'customer'),
    (3, 'emma.watson@example.com', 'Emma Watson', 'emmaw', '+447700900123', 'hashed_pw_6', 'customer'),
    (1, 'hassan.raza@example.com', 'Hassan Raza', 'hassanr', '+923451234567', 'hashed_pw_7', 'customer');

-- ============= CATEGORIES (7 rows) =============
INSERT INTO categories (tenant_id, name, parent_id)
VALUES
    (1, 'Electronics', NULL),
    (1, 'Mobiles', 1),
    (2, 'Fashion', NULL),
    (2, 'Men Clothing', 3),
    (3, 'Home Appliances', NULL),
    (4, 'Books', NULL),
    (5, 'Groceries', NULL),
    (6, 'Beauty', NULL);

-- ============= PRODUCTS (7 rows) =============
INSERT INTO products (tenant_id, category_id, name, description, price, sku)
VALUES
    (1, 1, 'Laptop', 'Gaming laptop', 1200.00, 'SKU-LAP-01'),
    (1, 2, 'iPhone', 'Latest iPhone', 999.00, 'SKU-IPH-01'),
    (2, 3, 'T-Shirt', 'Cotton t-shirt', 20.00, 'SKU-TSH-01'),
    (2, 4, 'Jeans', 'Blue denim jeans', 40.00, 'SKU-JNS-01'),
    (3, 5, 'Microwave', '800W microwave', 150.00, 'SKU-MIC-01'),
    (4, 6, 'Novel', 'Fiction novel', 15.00, 'SKU-BOK-01'),
    (5, 7, 'Rice', '5kg rice bag', 8.00, 'SKU-RCE-01');

-- ============= CARTS (7 rows) =============
INSERT INTO carts (tenant_id, user_id, status)
VALUES
    (1, 2, 'active'),
    (1, 1, 'active'),
    (2, 4, 'active'),
    (2, 3, 'active'),
    (3, 5, 'active'),
    (4, 6, 'active'),
    (5, 7, 'active');

-- ============= CART_ITEMS (7 rows) =============
INSERT INTO cart_items (tenant_id, cart_id, product_id, quantity, price_at_time)
VALUES
    (1, 1, 1, 1, 1200.00),
    (1, 2, 2, 1, 999.00),
    (2, 3, 3, 2, 20.00),
    (2, 4, 4, 1, 40.00),
    (3, 5, 5, 1, 150.00),
    (4, 6, 6, 1, 15.00),
    (5, 7, 7, 3, 8.00);

-- ============= ORDERS (7 rows) =============
INSERT INTO orders (tenant_id, user_id, order_status, total_amount, shipping_address, billing_address)
VALUES
    (1, 2, 'paid', 1200.00, '{"street":"A St"}', '{"street":"A St"}'),
    (1, 1, 'processing', 999.00, '{"street":"B St"}', '{"street":"B St"}'),
    (2, 4, 'pending', 40.00, '{"street":"C St"}', '{"street":"C St"}'),
    (2, 3, 'shipped', 20.00, '{"street":"D St"}', '{"street":"D St"}'),
    (3, 5, 'delivered', 150.00, '{"street":"E St"}', '{"street":"E St"}'),
    (4, 6, 'cancelled', 15.00, '{"street":"F St"}', '{"street":"F St"}'),
    (5, 7, 'refunded', 24.00, '{"street":"G St"}', '{"street":"G St"}');

-- ============= ORDER_ITEMS (7 rows) =============
INSERT INTO order_items (tenant_id, order_id, product_id, quantity, unit_price)
VALUES
    (1, 1, 1, 1, 1200.00),
    (1, 2, 2, 1, 999.00),
    (2, 3, 4, 1, 40.00),
    (2, 4, 3, 1, 20.00),
    (3, 5, 5, 1, 150.00),
    (4, 6, 6, 1, 15.00),
    (5, 7, 7, 3, 8.00);

INSERT INTO reviews (tenant_id, product_id, user_id, rating, comment)
VALUES
    (1, 1, 1, 1, 'Not recommended'),
    (1, 1, 2, 2, 'Not recommended'),
    (1, 1, 3, 3, 'Not recommended');
