# Memoria Técnica – Tarea 4.1: Servicios de Infraestructura Base (DHCP y DNS)

- **Unidad:** Unidad 4 – Servidores DNS, Web, FTP, DHCP, Correos
- **Sistema Operativo del Servidor:** Ubuntu Server 24.04 LTS (VMware)
- **Servicios Implementados:** `isc-dhcp-server` (DHCP) y `bind9` (DNS)
- **Dominio Corporativo:** `empresa.local`
- **Red Corporativa Interna:** `192.168.50.0/24` (Máscara `255.255.255.0`)

---

## 1. Arquitectura de Red

El servidor Ubuntu Server 24.04 se desplegó en VMware utilizando una topología de **doble interfaz de red**:
1. **Interfaz externa (`ens33` – VMware NAT):** Proporciona conectividad hacia Internet para instalación de paquetes y resolución externa mediante *forwarders* DNS (`8.8.8.8` y `1.1.1.1`).
2. **Interfaz interna (`ens37` – VMware Host-Only `VMnet1`):** Red corporativa aislada `192.168.50.0/24` con el DHCP interno de VMware deshabilitado, donde `srv-ubuntu.empresa.local` (`192.168.50.10`) opera como servidor DHCP autoritativo y servidor DNS maestro.

```mermaid
flowchart TB
    Internet(("Internet\n(DNS: 8.8.8.8 / 1.1.1.1)"))
    NAT["VMware NAT (VMnet8)\nens33 (DHCP NAT)"]
    SRV["srv-ubuntu.empresa.local\nUbuntu Server 24.04 LTS\nIP fija: 192.168.50.10/24\nServicios: ISC-DHCP + BIND9"]
    SW["Red Corporativa Interna\nVMware Host-Only (VMnet1)\n192.168.50.0/24"]
    WIN["pc-admin.empresa.local\nCliente Windows Host\nIP: 192.168.50.50\n(Reserva estática MAC)"]
    POOL["Estaciones de Trabajo\nPool Dinámico DHCP\n192.168.50.100 – .200"]

    Internet --- NAT --- SRV --- SW
    SW --- WIN
    SW --- POOL
```

---

## 2. Plan de Direccionamiento IP Corporativo (`192.168.50.0/24`)

| Rango de Direcciones | Hosts | Función / Segmento | Tipo de Asignación |
| :--- | :---: | :--- | :--- |
| `192.168.50.0` | 1 | Identificador de red | Reservada |
| `192.168.50.1` | 1 | Puerta de enlace (Gateway corporativo) | Exclusión DHCP |
| `192.168.50.2 – 192.168.50.9` | 8 | Infraestructura de red (switches, puntos de acceso) | Exclusión DHCP |
| `192.168.50.10` | 1 | Servidor Principal (`srv-ubuntu`, `ns1`, `www`, `ftp`, `mail`) | IP Estática (Exclusión) |
| `192.168.50.11 – 192.168.50.49` | 39 | Servidores corporativos futuros | Exclusión DHCP |
| `192.168.50.50` | 1 | Estación de Administración (`pc-admin.empresa.local`) | **Reserva Estática MAC** |
| `192.168.50.51` | 1 | Impresora Departamental (`impresora-ti.empresa.local`) | **Reserva Estática MAC** |
| `192.168.50.52 – 192.168.50.99` | 48 | Crecimiento de reservas estáticas por MAC | Exclusión DHCP |
| `192.168.50.100 – 192.168.50.200` | 101 | Estaciones de trabajo de usuarios | **Pool Dinámico DHCP** |
| `192.168.50.201 – 192.168.50.254` | 54 | Invitados / expansión futura | Exclusión DHCP |
| `192.168.50.255` | 1 | Dirección de Broadcast | Reservada |

**Parámetros de concesión DHCP (Leases):**
- `default-lease-time`: **28,800 segundos** (8 horas – jornada laboral estándar).
- `max-lease-time`: **86,400 segundos** (24 horas).

---

## 3. Configuración del Servidor DHCP (`isc-dhcp-server`)

### 3.1 Interfaz de Escucha (`/etc/default/isc-dhcp-server`)
Se restringe el servicio DHCP exclusivamente a la interfaz interna Host-Only para evitar conflictos con la red NAT:

```bash
INTERFACESv4="ens37"
INTERFACESv6=""
```

### 3.2 Archivo de Configuración (`/etc/dhcp/dhcpd.conf`)
Archivo completo en [`dhcpd.conf`](./dhcpd.conf). Define el servidor como autoritativo, establece el pool dinámico (`192.168.50.100` – `192.168.50.200`), aplica las exclusiones manteniendo los demás rangos fuera del bloque `range`, configura los tiempos de concesión y declara las reservas estáticas por dirección MAC (`pc-admin` e `impresora-ti`).

---

## 4. Configuración del Servidor DNS (`bind9`)

### 4.1 Archivo Principal (`/etc/bind/named.conf`)
Archivo completo en [`named.conf`](./named.conf). Incluye las directivas de opciones globales, zonas autoritativas locales y zonas por defecto.

### 4.2 Opciones Globales y Forwarders (`/etc/bind/named.conf.options`)
Archivo completo en [`named.conf.options`](./named.conf.options).
- Crea una ACL `red-corporativa` (`127.0.0.0/8` y `192.168.50.0/24`) para limitar consultas y recursión únicamente a clientes internos.
- Configura `forwarders { 8.8.8.8; 1.1.1.1; };` para reenviar consultas de dominios externos a Internet.
- Desactiva `allow-transfer { none; };` por seguridad.

### 4.3 Declaración de Zonas (`/etc/bind/named.conf.local`)
Archivo completo en [`named.conf.local`](./named.conf.local). Declara las dos zonas maestras:
- **Zona Directa:** `empresa.local` → `/etc/bind/zones/db.empresa.local`
- **Zona Inversa:** `50.168.192.in-addr.arpa` → `/etc/bind/zones/db.rev`

### 4.4 Registros Implementados
- **Zona Directa ([`db.empresa.local`](./db.empresa.local)):**
  - `SOA` y `NS`: `ns1.empresa.local.`
  - `MX`: Prioridad `10` apuntando a `mail.empresa.local.`
  - `A`: `ns1`, `srv-ubuntu`, `mail` (`192.168.50.10`), `pc-admin` (`192.168.50.50`), `impresora-ti` (`192.168.50.51`).
  - `CNAME`: `www`, `intranet`, `ftp` → `srv-ubuntu.empresa.local.`; `smtp`, `imap` → `mail.empresa.local.`.
- **Zona Inversa ([`db.rev`](./db.rev)):**
  - `PTR`: `10` → `srv-ubuntu.empresa.local.`, `50` → `pc-admin.empresa.local.`, `51` → `impresora-ti.empresa.local.`.

---

## 5. Evidencias y Pruebas de Funcionamiento

> Guarda tus capturas de pantalla dentro de la carpeta `Tarea_4.1/evidencias/` con los nombres sugeridos abajo para que se visualicen automáticamente en GitHub y en el visor Markdown.

### 5.1 Estado de Servicios y Validación de Sintaxis (Ubuntu Server)
Comandos ejecutados:
```bash
sudo named-checkconf
sudo named-checkzone empresa.local /etc/bind/zones/db.empresa.local
sudo named-checkzone 50.168.192.in-addr.arpa /etc/bind/zones/db.rev
sudo dhcpd -t -cf /etc/dhcp/dhcpd.conf
sudo systemctl status named isc-dhcp-server --no-pager
```
![Estado de servicios DHCP y DNS](./evidencias/01_servicios_activos.png)

### 5.2 Renovación de Leases DHCP y Reserva Estática por MAC (Cliente Windows)
Comandos ejecutados en Windows PowerShell / CMD:
```powershell
ipconfig /release "VMware Network Adapter VMnet1"
ipconfig /renew "VMware Network Adapter VMnet1"
ipconfig /all
```
Se valida la asignación de IP (`192.168.50.50` por reserva MAC o dirección del rango `.100–.200`), máscara `255.255.255.0`, servidor DHCP `192.168.50.10`, servidor DNS `192.168.50.10`, sufijo `empresa.local` y vigencia del lease (8 horas).

![Renovación de lease DHCP en Windows](./evidencias/02_dhcp_renew_windows.png)

Verificación de logs DHCP en Ubuntu Server:
```bash
sudo journalctl -u isc-dhcp-server -n 20 --no-pager
cat /var/lib/dhcp/dhcpd.leases
```
![Logs de concesión DHCP en Ubuntu](./evidencias/03_dhcp_logs_ubuntu.png)

### 5.3 Resolución DNS con `dig` (Ubuntu Server)
Comandos ejecutados:
```bash
dig @192.168.50.10 srv-ubuntu.empresa.local A +short
dig @192.168.50.10 www.empresa.local CNAME
dig @192.168.50.10 empresa.local MX +short
dig @192.168.50.10 -x 192.168.50.10 +short
dig @192.168.50.10 google.com +short
```
![Resolución directa, inversa, MX y forwarders con dig](./evidencias/04_dns_dig_ubuntu.png)

### 5.4 Resolución DNS con `nslookup` (Cliente Windows)
Comandos ejecutados en Windows:
```powershell
nslookup srv-ubuntu.empresa.local 192.168.50.10
nslookup www.empresa.local 192.168.50.10
nslookup -type=MX empresa.local 192.168.50.10
nslookup 192.168.50.10 192.168.50.10
nslookup google.com 192.168.50.10
```
![Resolución DNS con nslookup desde Windows](./evidencias/05_dns_nslookup_windows.png)

---

## 6. Conclusiones

La implementación conjunta de **ISC-DHCP-Server** y **BIND9** sobre Ubuntu Server 24.04 permitió centralizar la administración de direccionamiento IP y resolución de nombres de la red corporativa `empresa.local`. Se validó correctamente la entrega dinámica y por reserva MAC de direcciones IP, el respeto a los rangos de exclusión y tiempos de concesión, así como la resolución directa (`A`, `CNAME`, `MX`), inversa (`PTR`) y externa mediante *forwarders*.
