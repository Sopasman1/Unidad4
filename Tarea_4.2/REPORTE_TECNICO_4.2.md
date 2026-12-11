# Reporte Técnico – Tarea 4.2: Stack de Servicios Web (HTTPS) y Transferencia de Archivos (FTP/SFTP)

- **Unidad:** Unidad 4 – Servidores DNS, Web, FTP, DHCP, Correos
- **Sistema Operativo:** Ubuntu Server 24.04 LTS (`srv-ubuntu.empresa.local` – `192.168.50.10`)
- **Stack Web:** Apache2 + PHP 8.3 + MariaDB + OpenSSL (HTTPS / TLS 1.2–1.3)
- **Transferencia de Archivos:** `vsftpd` (FTPS con chroot jail) + OpenSSH (SFTP con chroot jail)

---

## 1. Topología de Servicios

Todos los servicios se resuelven a través del servidor DNS corporativo (`192.168.50.10`) configurado en la Tarea 4.1 mediante los alias `www.empresa.local`, `intranet.empresa.local` y `ftp.empresa.local`.

```mermaid
flowchart LR
    CLI["Cliente Windows\npc-admin.empresa.local\n192.168.50.50"]

    subgraph SRV["srv-ubuntu.empresa.local (192.168.50.10)"]
        direction TB
        APACHE["Apache2 HTTPS (:80 -> :443)\nSSL/TLS SAN Certificate"]
        VH1["Virtual Host 1\nwww.empresa.local\n(Portal HTML Estático)"]
        VH2["Virtual Host 2\nintranet.empresa.local\n(Entorno Dinámico PHP)"]
        DB[("MariaDB\nBD: empresa_db\nUsuario: web_user")]
        VSFTPD["vsftpd (FTPS :21 + :40000-40100)\nSin anónimos | Lista blanca\nChroot: /home/$USER/ftp"]
        SFTP["OpenSSH SFTP (:22)\nGrupo: sftpusers\nChroot: /home/%u/ftp"]

        APACHE --> VH1
        APACHE --> VH2
        VH2 --> DB
    end

    CLI -- "HTTPS (443)" --> APACHE
    CLI -- "FTPS (21/TLS)" --> VSFTPD
    CLI -- "SFTP (22/SSH)" --> SFTP
```

---

## 2. Despliegue del Stack Web (Apache2 + PHP + MariaDB + HTTPS)

### 2.1 Certificado SSL/TLS Multifunción (SAN)
Se generó un certificado RSA de 2048 bits con validez de 365 días mediante [`generar_certificado_ssl.sh`](./generar_certificado_ssl.sh), incluyendo *Subject Alternative Names* (`SAN`) para:
- `empresa.local`, `www.empresa.local`, `intranet.empresa.local`, `ftp.empresa.local`, `mail.empresa.local` e IP `192.168.50.10`.
- Ubicación: `/etc/ssl/certs/empresa.local.crt` (permisos `644`) y `/etc/ssl/private/empresa.local.key` (permisos `600`).

### 2.2 Endurecimiento SSL/TLS ([`ssl-params.conf`](./ssl-params.conf))
- Habilita únicamente **TLS 1.2 y TLS 1.3** (`SSLProtocol all -SSLv3 -TLSv1 -TLSv1.1`).
- Configura suites de cifrado modernas (`ECDHE` con `AES-GCM` / `CHACHA20-POLY1305`).
- Inyecta cabeceras HTTP de seguridad (`Strict-Transport-Security`, `X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`).

### 2.3 Virtual Hosts Configurados
1. **Portal Público ([`www.empresa.local.conf`](./www.empresa.local.conf)):**
   - Redirige todo tráfico HTTP (`:80`) a HTTPS (`:443`) con código `301`.
   - Sirve la página corporativa [`www/index.html`](./www/index.html) desde `/var/www/www.empresa.local/public_html`.
2. **Intranet Dinámica ([`intranet.empresa.local.conf`](./intranet.empresa.local.conf)):**
   - Redirige HTTP (`:80`) a HTTPS (`:443`).
   - Ejecuta [`intranet/index.php`](./intranet/index.php) que muestra la versión de PHP, el protocolo/cifrado TLS negociado y consulta en tiempo real la tabla `servicios_corporativos` en **MariaDB** (`empresa_db`, inicializada con [`init_db.sql`](./init_db.sql)) autenticándose con el usuario restringido `web_user`.

---

## 3. Servidor de Transferencia de Archivos Securizado (`vsftpd` / SFTP)

### 3.1 Medidas de Seguridad en [`vsftpd.conf`](./vsftpd.conf)
- **Desactivación de acceso anónimo:** `anonymous_enable=NO`.
- **Autenticación por lista blanca:** `local_enable=YES`, `userlist_enable=YES`, `userlist_deny=NO`, permitiendo únicamente los usuarios listados en [`vsftpd.userlist`](./vsftpd.userlist) (`ftp_ventas` y `ftp_ti`).
- **Enjaulamiento (Chroot Jail):** `chroot_local_user=YES` y `local_root=/home/$USER/ftp`. El directorio raíz `/home/$USER/ftp` pertenece a `root:root` con permisos `755` (no escribible), mientras que las operaciones de subida/descarga ocurren dentro de `/home/$USER/ftp/archivos` (`750`, propiedad del usuario).
- **Cifrado de credenciales y datos (FTPS):** `ssl_enable=YES`, `force_local_logins_ssl=YES`, `force_local_data_ssl=YES`, utilizando el certificado corporativo y puertos pasivos controlados (`40000–40100`).
- **Sin shell de sistema:** Ambos usuarios tienen `/usr/sbin/nologin`, creados automáticamente por [`crear_usuarios_ftp.sh`](./crear_usuarios_ftp.sh).

### 3.2 Soporte SFTP Enjaulado ([`99-sftp-chroot.conf`](./99-sftp-chroot.conf))
Como alternativa cifrada sobre SSH (puerto 22), se configuró un bloque `Match Group sftpusers` con `ForceCommand internal-sftp` y `ChrootDirectory /home/%u/ftp`, impidiendo acceso por terminal o navegación fuera de la jaula.

---

## 4. Evidencias y Pruebas de Funcionamiento

> Guarda las capturas de pantalla en `Tarea_4.2/evidencias/` con los nombres indicados.

### 4.1 Estado de Servicios Web, MariaDB y FTP (Ubuntu Server)
```bash
sudo apache2ctl configtest
sudo systemctl status apache2 mariadb vsftpd --no-pager
```
![Estado de servicios Apache2, MariaDB y vsftpd](./evidencias/01_servicios_web_ftp.png)

### 4.2 Pruebas de Conexión Web bajo HTTPS y Redirección HTTP → HTTPS
Comandos de verificación (`curl`) y acceso desde navegador en Windows:
```bash
curl -I http://www.empresa.local
curl -kI https://www.empresa.local
curl -kI https://intranet.empresa.local
openssl s_client -connect www.empresa.local:443 -servername www.empresa.local </dev/null 2>/dev/null | openssl x509 -noout -subject -ext subjectAltName
```
- Navegador en Windows: `https://www.empresa.local` y `https://intranet.empresa.local` (mostrando el certificado SSL y la tabla cargada desde MariaDB).

![Portal público www.empresa.local bajo HTTPS](./evidencias/02_https_www.png)
![Intranet dinámica PHP + MariaDB bajo HTTPS](./evidencias/03_https_intranet_php_mariadb.png)

### 4.3 Validación de Aislamiento FTP/SFTP (Chroot Jail y Rechazo de Anónimo)
1. **Rechazo de usuario anónimo (FTPS):**
   ```bash
   curl -k --ssl-reqd ftp://anonymous:test@ftp.empresa.local/
   ```
   *(Debe devolver error `530 Permission denied` / rechazo de acceso).*

2. **Transferencia de archivos y validación de jaula chroot por SFTP (desde Windows PowerShell o Ubuntu):**
   ```powershell
   sftp ftp_ventas@ftp.empresa.local
   ```
   Dentro de `sftp>`:
   ```text
   pwd                  # Muestra "/" (jaula chroot)
   ls                   # Muestra solo "archivos"
   cd /etc              # Falla: No such file or directory (aislamiento comprobado)
   cd ..                # Sigue en "/" (no puede salir de la jaula)
   cd archivos
   ls                   # Muestra bienvenida_ftp_ventas.txt
   put prueba.txt       # Subida exitosa dentro de /archivos
   get bienvenida_ftp_ventas.txt
   bye
   ```

3. **Transferencia por FTPS explícito (`curl` o FileZilla):**
   ```bash
   echo "Archivo de prueba FTPS" > prueba_ftps.txt
   curl -k --ssl-reqd -T prueba_ftps.txt -u ftp_ventas:Ventas2026! ftp://ftp.empresa.local/archivos/
   curl -k --ssl-reqd -u ftp_ventas:Ventas2026! ftp://ftp.empresa.local/archivos/
   ```

![Prueba de rechazo anónimo y transferencia FTPS](./evidencias/04_ftps_aislamiento.png)
![Validación de enjaulamiento chroot por SFTP (cd /etc bloqueado)](./evidencias/05_sftp_chroot_jail.png)

---

## 5. Conclusiones

Se desplegó y validó un stack LAMP completo con dos Virtual Hosts (`www.empresa.local` e `intranet.empresa.local`) operando exclusivamente bajo HTTPS con redirección forzada, TLS 1.2/1.3 y conexión dinámica segura a MariaDB. Adicionalmente, se implementó la transferencia segura de archivos mediante **vsftpd (FTPS)** y **OpenSSH (SFTP)** garantizando el bloqueo del acceso anónimo, control por lista blanca y aislamiento estricto de los usuarios dentro de sus respectivas jaulas `chroot`.
