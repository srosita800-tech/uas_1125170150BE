-- ============================================================
--  DATABASE: catalog1125170150
--  Dibuat berdasarkan struktur project mycatalog-be-service
--  Engine  : MySQL 8.x
--  Charset : utf8mb4
--  Collation: utf8mb4_unicode_ci
-- ============================================================

CREATE DATABASE IF NOT EXISTS `catalog1125170150`
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE `catalog1125170150`;

-- ============================================================
-- 1. TABEL: users
--    Mapping ke model: models.User
--    Fitur: Firebase Auth, soft delete (deleted_at), role-based
-- ============================================================
CREATE TABLE IF NOT EXISTS `users` (
  `id`             BIGINT UNSIGNED    NOT NULL AUTO_INCREMENT,
  `created_at`     DATETIME(3)        NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at`     DATETIME(3)        NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  `deleted_at`     DATETIME(3)        NULL,                           -- soft delete (GORM)
  `firebase_uid`   VARCHAR(128)       NOT NULL,
  `email`          VARCHAR(255)       NOT NULL,
  `name`           VARCHAR(100)       NULL,
  `role`           VARCHAR(20)        NOT NULL DEFAULT 'user',        -- 'user' | 'admin'
  `email_verified` TINYINT(1)         NOT NULL DEFAULT 0,
  `last_login_at`  BIGINT             NULL,                           -- Unix timestamp (ms)

  PRIMARY KEY (`id`),
  UNIQUE KEY `udx_users_firebase_uid` (`firebase_uid`),
  UNIQUE KEY `udx_users_email`        (`email`),
  KEY        `idx_users_last_login_at` (`last_login_at`),
  KEY        `idx_users_deleted_at`   (`deleted_at`)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci
  COMMENT='Tabel user aplikasi — terintegrasi dengan Firebase Auth';


-- ============================================================
-- 2. TABEL: products
--    Mapping ke model: models.Product
--    Fitur: soft delete, is_active flag, category index
-- ============================================================
CREATE TABLE IF NOT EXISTS `products` (
  `id`          BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
  `created_at`  DATETIME(3)       NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at`  DATETIME(3)       NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  `deleted_at`  DATETIME(3)       NULL,
  `name`        VARCHAR(200)      NOT NULL,
  `description` TEXT              NULL,
  `price`       DOUBLE            NOT NULL,
  `stock`       INT               NOT NULL DEFAULT 0,
  `category`    VARCHAR(100)      NULL,
  `image_url`   VARCHAR(500)      NULL,
  `is_active`   TINYINT(1)        NOT NULL DEFAULT 1,

  PRIMARY KEY (`id`),
  KEY `idx_products_name`       (`name`),
  KEY `idx_products_category`   (`category`),
  KEY `idx_products_is_active`  (`is_active`),
  KEY `idx_products_deleted_at` (`deleted_at`)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci
  COMMENT='Katalog produk';


-- ============================================================
-- 3. TABEL: cart_items
--    Mapping ke model: models.CartItem
--    Relasi: cart_items.user_id    -> users.id
--            cart_items.product_id -> products.id
-- ============================================================
CREATE TABLE IF NOT EXISTS `cart_items` (
  `id`          BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
  `created_at`  DATETIME(3)       NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at`  DATETIME(3)       NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  `deleted_at`  DATETIME(3)       NULL,
  `user_id`     BIGINT UNSIGNED   NOT NULL,
  `product_id`  BIGINT UNSIGNED   NOT NULL,
  `quantity`    INT               NOT NULL DEFAULT 1,

  PRIMARY KEY (`id`),
  KEY `idx_cart_items_user_id`    (`user_id`),
  KEY `idx_cart_items_product_id` (`product_id`),
  KEY `idx_cart_items_deleted_at` (`deleted_at`),

  CONSTRAINT `fk_cart_items_user`    FOREIGN KEY (`user_id`)    REFERENCES `users`    (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_cart_items_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci
  COMMENT='Item keranjang belanja per user';


-- ============================================================
-- 4. TABEL: orders
--    Mapping ke model: models.Order
--    Status: pending | processing | shipped | delivered | cancelled
--    Relasi: orders.user_id -> users.id
-- ============================================================
CREATE TABLE IF NOT EXISTS `orders` (
  `id`               BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
  `created_at`       DATETIME(3)       NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at`       DATETIME(3)       NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  `deleted_at`       DATETIME(3)       NULL,
  `user_id`          BIGINT UNSIGNED   NOT NULL,
  `status`           VARCHAR(20)       NOT NULL DEFAULT 'pending',
  `total_amount`     DOUBLE            NOT NULL,
  `shipping_address` TEXT              NULL,
  `notes`            TEXT              NULL,

  PRIMARY KEY (`id`),
  KEY `idx_orders_user_id`    (`user_id`),
  KEY `idx_orders_deleted_at` (`deleted_at`),

  CONSTRAINT `fk_orders_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  CONSTRAINT `chk_orders_status` CHECK (
    `status` IN ('pending','processing','shipped','delivered','cancelled')
  )
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci
  COMMENT='Header transaksi pembelian';


-- ============================================================
-- 5. TABEL: order_items
--    Mapping ke model: models.OrderItem
--    Snapshot harga & nama produk saat checkout
--    Relasi: order_items.order_id -> orders.id
-- ============================================================
CREATE TABLE IF NOT EXISTS `order_items` (
  `id`           BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
  `created_at`   DATETIME(3)       NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  `updated_at`   DATETIME(3)       NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  `deleted_at`   DATETIME(3)       NULL,
  `order_id`     BIGINT UNSIGNED   NOT NULL,
  `product_id`   BIGINT UNSIGNED   NOT NULL,
  `product_name` VARCHAR(200)      NOT NULL,
  `price`        DOUBLE            NOT NULL,
  `quantity`     INT               NOT NULL,
  `subtotal`     DOUBLE            NOT NULL,

  PRIMARY KEY (`id`),
  KEY `idx_order_items_order_id`   (`order_id`),
  KEY `idx_order_items_deleted_at` (`deleted_at`),

  CONSTRAINT `fk_order_items_order` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci
  COMMENT='Detail item per transaksi (snapshot produk saat checkout)';


-- ============================================================
-- SEED DATA — sama seperti seed/seed.go
-- ============================================================

-- Admin user contoh (Firebase UID diisi manual setelah register)
INSERT INTO `users` (`firebase_uid`, `email`, `name`, `role`, `email_verified`)
VALUES
  ('FIREBASE_UID_ADMIN_HERE', 'admin@mycatalog.com', 'Administrator', 'admin', 1);

-- Produk awal (dari seed/seed.go)
INSERT INTO `products` (`name`, `description`, `price`, `stock`, `category`, `image_url`, `is_active`)
VALUES
  ('Nasi Goreng Spesial',  'Nasi goreng dengan telur dan ayam', 25000, 50,  'Makanan', 'https://picsum.photos/400', 1),
  ('Sate Ayam 10 Tusuk',  'Sate ayam dengan bumbu kacang',     20000, 100, 'Makanan', 'https://picsum.photos/401', 1),
  ('Es Teh Manis',         'Es teh manis segar',               8000,  200, 'Minuman', 'https://picsum.photos/402', 1),
  ('Kopi Susu',            'Kopi susu kekinian',               15000, 150, 'Minuman', 'https://picsum.photos/403', 1),
  ('Ayam Bakar',           'Ayam bakar dengan sambal',         30000, 30,  'Makanan', 'https://picsum.photos/404', 1);

-- ============================================================
-- VIEWS (opsional — untuk kemudahan query)
-- ============================================================

-- View: ringkasan cart per user
CREATE OR REPLACE VIEW `v_cart_summary` AS
SELECT
  ci.user_id,
  COUNT(ci.id)           AS total_items,
  SUM(p.price * ci.quantity) AS total_price
FROM cart_items ci
JOIN products p ON p.id = ci.product_id
WHERE ci.deleted_at IS NULL
  AND p.deleted_at  IS NULL
GROUP BY ci.user_id;

-- View: ringkasan order per user
CREATE OR REPLACE VIEW `v_order_summary` AS
SELECT
  o.id           AS order_id,
  o.user_id,
  u.name         AS user_name,
  u.email,
  o.status,
  o.total_amount,
  o.created_at   AS order_date
FROM orders o
JOIN users u ON u.id = o.user_id
WHERE o.deleted_at IS NULL;
