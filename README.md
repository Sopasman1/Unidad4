# Unidad 4: Servidores DNS, Web, FTP, DHCP y Correos

Implementación integral de servicios de red corporativos bajo el esquema cliente/servidor en **Ubuntu Server 24.04 LTS** (VMware) para el dominio **`empresa.local`** (`192.168.50.0/24`).

## Estructura del Repositorio

| Carpeta | Servicios Implementados | Documentación Técnica |
| :--- | :--- | :--- |
| [`Tarea_4.1/`](./Tarea_4.1/) | **DHCP** (`isc-dhcp-server`) y **DNS** (`bind9` – zona directa, inversa, MX, forwarders) | [`MEMORIA_TECNICA_4.1.md`](./Tarea_4.1/MEMORIA_TECNICA_4.1.md) |
| [`Tarea_4.2/`](./Tarea_4.2/) | **Web LAMP + HTTPS** (`apache2`, `php`, `mariadb`, Virtual Hosts, TLS) y **FTP/SFTP** (`vsftpd` + `chroot jail`) | [`REPORTE_TECNICO_4.2.md`](./Tarea_4.2/REPORTE_TECNICO_4.2.md) |
| [`Tarea_4.3/`](./Tarea_4.3/) | **Correo Electrónico** (`postfix` SMTP/STARTTLS + `dovecot` IMAPS TLS + DNS MX/A/SPF) | [`DOCUMENTO_TECNICO_4.3.md`](./Tarea_4.3/DOCUMENTO_TECNICO_4.3.md) |

## Arquitectura General (`empresa.local`)

- **Servidor Principal:** `srv-ubuntu.empresa.local` (`192.168.50.10/24` – Host-Only `VMnet1` + NAT para Internet)
- **Cliente de Pruebas:** `pc-admin.empresa.local` (`192.168.50.50` – Reserva estática DHCP por MAC en Windows)
- **Servicios DNS publicados:** `ns1`, `www`, `intranet`, `ftp`, `mail`, `smtp`, `imap` (`.empresa.local`)
