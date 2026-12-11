-- =============================================================================
-- Archivo: init_db.sql
-- Inicializa la base de datos MariaDB 'empresa_db', crea una tabla de servicios
-- corporativos con datos de ejemplo y un usuario dedicado 'web_user'.
-- Ejecutar con: sudo mysql < init_db.sql
-- =============================================================================

CREATE DATABASE IF NOT EXISTS empresa_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE empresa_db;

CREATE TABLE IF NOT EXISTS servicios_corporativos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    servicio VARCHAR(50) NOT NULL,
    hostname VARCHAR(100) NOT NULL,
    puerto VARCHAR(25) NOT NULL,
    estado VARCHAR(20) NOT NULL DEFAULT 'Activo'
);

TRUNCATE TABLE servicios_corporativos;

INSERT INTO servicios_corporativos (servicio, hostname, puerto, estado) VALUES
('Servidor DNS (BIND9)',       'ns1.empresa.local',      '53 TCP/UDP',   'Activo'),
('Servidor DHCP (ISC-DHCP)',   'srv-ubuntu.empresa.local','67 UDP',      'Activo'),
('Portal Público (HTTPS)',     'www.empresa.local',      '443 TCP',      'Activo'),
('Intranet LAMP (HTTPS/PHP)',  'intranet.empresa.local', '443 TCP',      'Activo'),
('Transferencia (FTPS/SFTP)',  'ftp.empresa.local',      '21 / 22 TCP',  'Activo'),
('Correo (SMTP/IMAP TLS)',     'mail.empresa.local',     '587 / 993 TCP','Planificado');

-- Usuario dedicado con privilegios mínimos sobre empresa_db (sin usar root en PHP)
CREATE USER IF NOT EXISTS 'web_user'@'localhost' IDENTIFIED BY 'Empresa2026!';
GRANT SELECT, INSERT, UPDATE ON empresa_db.* TO 'web_user'@'localhost';
FLUSH PRIVILEGES;
