-- Base de datos aislada para las pruebas automáticas (Japa).
CREATE DATABASE IF NOT EXISTS prism_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
GRANT ALL PRIVILEGES ON prism_test.* TO 'prism'@'%';
FLUSH PRIVILEGES;
