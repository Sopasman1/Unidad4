# Documento Técnico – Tarea 4.3: Servidor de Correo Electrónico (SMTP/IMAP con TLS)

- **Unidad:** Unidad 4 – Servidores DNS, Web, FTP, DHCP, Correos
- **Sistema Operativo:** Ubuntu Server 24.04 LTS (`mail.empresa.local` / `192.168.50.10`)
- **MTA (Agente de Transferencia de Correo):** Postfix (`SMTP :25`, `Submission STARTTLS :587`, `SMTPS :465`)
- **MDA / IMAP (Agente de Entrega y Acceso):** Dovecot (`IMAP STARTTLS :143`, `IMAPS :993`)
- **Formato de Buzones:** `Maildir/` (`~/Maildir/{cur,new,tmp}`)
- **Dominio de Correo:** `@empresa.local`

---

## 1. Diagrama de Flujo de Mensajería

El siguiente diagrama muestra el ciclo completo desde que un remitente (`juan@empresa.local`) redacta y envía un correo autenticado bajo TLS hasta que el destinatario (`maria@empresa.local`) lo consulta de forma cifrada vía IMAPS:

```mermaid
sequenceDiagram
    autonumber
    participant MUA1 as Cliente MUA Remitente<br/>(juan@empresa.local)
    participant DNS as Servidor DNS BIND9<br/>(192.168.50.10)
    participant MTA as Postfix MTA<br/>(mail.empresa.local)
    participant AUTH as Dovecot Auth SASL<br/>(private/auth)
    participant MAILDIR as Buzón Maildir<br/>(/home/maria/Maildir)
    participant MDA as Dovecot IMAP/TLS<br/>(Puerto 993)
    participant MUA2 as Cliente MUA Destinatario<br/>(maria@empresa.local)

    MUA1->>DNS: Consulta registro A / MX de mail.empresa.local
    DNS-->>MUA1: 192.168.50.10 (MX 10 mail.empresa.local + SPF TXT)
    MUA1->>MTA: Conexión SMTP puerto 587 + STARTTLS (TLS 1.2/1.3)
    MTA->>AUTH: Validar credenciales SASL (usuario: juan)
    AUTH-->>MTA: Autenticación exitosa (PAM)
    MUA1->>MTA: MAIL FROM / RCPT TO maria@empresa.local / DATA
    MTA->>MAILDIR: Entrega local en /home/maria/Maildir/new/
    MTA-->>MUA1: 250 2.0.0 Ok: queued (registrado en /var/log/mail.log)
    MUA2->>MDA: Conexión IMAPS puerto 993 (SSL/TLS obligatorio)
    MDA->>AUTH: Validar credenciales (usuario: maria)
    AUTH-->>MDA: Acceso concedido
    MDA->>MAILDIR: Leer mensajes de INBOX (Maildir)
    MDA-->>MUA2: Entrega cifrada del correo recibido
```

---

## 2. Registros DNS de Correo (`db.empresa.local`)

Se actualizó la zona directa [`db.empresa.local`](./db.empresa.local) (incrementando el número de serie a `2026121001`) para garantizar la resolución y protección básica contra suplantación de remitentes (*spoofing*):

| Tipo | Nombre | Valor | Propósito |
| :---: | :--- | :--- | :--- |
| **`MX`** | `@` (`empresa.local`) | `10 mail.empresa.local.` | Indica el servidor encargado de recibir el correo del dominio |
| **`A`** | `mail` | `192.168.50.10` | Resuelve el FQDN del servidor de correo a su IPv4 |
| **`TXT` (SPF)** | `@` (`empresa.local`) | `"v=spf1 mx a ip4:192.168.50.10 -all"` | Autoriza únicamente al servidor MX/IP `.10` a enviar correos del dominio |
| **`TXT` (SPF)** | `mail` | `"v=spf1 a -all"` | Política SPF específica para el hostname `mail.empresa.local` |
| **`CNAME`** | `smtp`, `imap` | `mail.empresa.local.` | Alias de conveniencia para configuración de clientes MUA |

---

## 3. Configuración de Postfix (MTA) y Dovecot (MDA)

### 3.1 Postfix ([`main.cf`](./main.cf) y [`master.cf`](./master.cf))
- **Identidad y buzón:** `myhostname = mail.empresa.local`, `mydomain = empresa.local`, `home_mailbox = Maildir/`.
- **Cifrado TLS obligatorio en envío:** Reutiliza el certificado SAN `/etc/ssl/certs/empresa.local.crt` y su llave privada `/etc/ssl/private/empresa.local.key`, restringiendo protocolos a **TLS 1.2 / TLS 1.3** (`!SSLv2, !SSLv3, !TLSv1, !TLSv1.1`) y exigiendo `smtpd_tls_auth_only = yes`.
- **Puertos seguros en `master.cf`:** Habilita `submission` (puerto **587** con `STARTTLS` forzado y `SASL` obligatorio) y `submissions` (puerto **465** con TLS implícito).
- **SASL integrado con Dovecot:** `smtpd_sasl_type = dovecot` y `smtpd_sasl_path = private/auth` para evitar *open relays*.

### 3.2 Dovecot ([`dovecot.conf`](./dovecot.conf))
- **Protocolo y almacenamiento:** `protocols = imap` y `mail_location = maildir:~/Maildir`, con suscripción automática a carpetas `Drafts`, `Sent`, `Trash` y `Junk`.
- **Seguridad TLS estricta:** `ssl = required`, `ssl_min_protocol = TLSv1.2`, `disable_plaintext_auth = yes`.
- **Puertos activos:** `143` (IMAP con STARTTLS obligatorio) y `993` (IMAPS con SSL/TLS).
- **Socket SASL para Postfix:** `/var/spool/postfix/private/auth` (`0660`, propiedad `postfix:postfix`).

### 3.3 Creación de Buzones ([`crear_buzones.sh`](./crear_buzones.sh))
Automatiza el alta de cuentas corporativas sin acceso de shell interactivo (`/usr/sbin/nologin`) e inicializa su estructura `Maildir/{cur,new,tmp}` con permisos `700`:
- `juan@empresa.local`
- `maria@empresa.local`
- `soporte@empresa.local`

---

## 4. Evidencias y Pruebas de Funcionamiento

> Guarda las capturas de pantalla en `Tarea_4.3/evidencias/` con los nombres sugeridos.

### 4.1 Validación de Registros DNS (MX, A y SPF)
```bash
dig @192.168.50.10 empresa.local MX +short
dig @192.168.50.10 mail.empresa.local A +short
dig @192.168.50.10 empresa.local TXT +short
```
![Registros DNS MX, A y SPF verificados con dig](./evidencias/01_dns_mx_spf.png)

### 4.2 Estado de Servicios y Puertos Seguros (Postfix + Dovecot)
```bash
sudo postfix check
sudo doveconf -n
sudo systemctl status postfix dovecot --no-pager
sudo ss -tulpn | grep -E ':25|:465|:587|:143|:993'
```
![Servicios Postfix y Dovecot activos escuchando en 25, 465, 587, 143 y 993](./evidencias/02_servicios_puertos_correo.png)

### 4.3 Envío Autenticado por SMTP + STARTTLS (Puerto 587)
Ejecución del script [`probar_correo_tls.sh`](./probar_correo_tls.sh) (o envío desde Thunderbird) de `juan@empresa.local` a `maria@empresa.local`:
```bash
./probar_correo_tls.sh
```
![Prueba de envío SMTP STARTTLS 587 con autenticación SASL](./evidencias/03_envio_smtp_tls.png)

### 4.4 Lectura de Mensajes Recibidos por IMAPS (Puerto 993 / OpenSSL o Thunderbird)
Prueba directa con `openssl s_client` al puerto **993 (IMAPS)**:
```bash
openssl s_client -connect mail.empresa.local:993 -crlf
```
Comandos IMAP dentro de la sesión cifrada:
```text
a1 LOGIN maria Maria2026!
a2 SELECT INBOX
a3 FETCH 1 BODY[]
a4 LOGOUT
```
*(Alternativamente, captura de la bandeja de entrada en Mozilla Thunderbird conectado a `mail.empresa.local` por IMAPS 993 y SMTP STARTTLS 587).*

![Lectura de correo recibido mediante IMAPS TLS 993](./evidencias/04_recepcion_imap_tls.png)

### 4.5 Logs de Entrega Exitosa (`/var/log/mail.log`)
```bash
sudo tail -n 40 /var/log/mail.log
```
En los registros se evidencia:
1. Negociación `Anonymous TLS connection established ... TLSv1.3` en `postfix/submission`.
2. Autenticación `sasl_method=LOGIN/PLAIN, sasl_username=juan`.
3. Entrega exitosa `postfix/local ... to=<maria@empresa.local>, relay=local, status=sent (delivered to maildir)`.
4. Inicio de sesión cifrado `dovecot: imap-login: Login: user=<maria>, ... TLS`.

![Extracto de /var/log/mail.log demostrando entrega exitosa bajo TLS](./evidencias/05_mail_log_entrega.png)

---

## 5. Conclusiones

Se implementó y aseguró un servidor de correo corporativo funcional sobre **Postfix** y **Dovecot** integrado con el servidor **DNS BIND9** mediante registros `MX`, `A` y `SPF`. Las pruebas confirmaron el envío autenticado (SASL) y cifrado por **SMTP STARTTLS (puerto 587)**, el almacenamiento en formato `Maildir`, la consulta segura mediante **IMAPS (puerto 993)** y la trazabilidad completa de entrega en `/var/log/mail.log`.
