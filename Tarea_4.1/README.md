# Tarea 4.1: Servicios de Infraestructura Base – Servidor DHCP y DNS

**Sistema Operativo:** Ubuntu Server 24.04 LTS (VMware)  
**Servicios:** `isc-dhcp-server` (DHCP) y `bind9` (DNS)  
**Dominio Corporativo:** `empresa.local`  
**Subred Corporativa:** `192.168.50.0/24` (Máscara `255.255.255.0`)

---

## 1. Arquitectura de Red (VMware)

El servidor Ubuntu Server 24.04 cuenta con **dos interfaces de red**:
1. **`ens33` (NAT / VMnet8):** Proporciona acceso a Internet al servidor para instalar paquetes y resolver consultas externas mediante *forwarders* DNS (`8.8.8.8`, `1.1.1.1`).
2. **`ens37` (Host-Only / VMnet1):** Red corporativa aislada `192.168.50.0/24` donde el servidor actúa como **DHCP autoritativo** y **DNS maestro** (con el servicio DHCP interno de VMware deshabilitado en `VMnet1`).

```text
                       [ Internet ]
                            │
                      (VMware NAT)
                            │ ens33 (DHCP NAT)
               ┌────────────┴────────────┐
               │   srv-ubuntu.empresa.local
               │   Ubuntu Server 24.04   │
               │   IP: 192.168.50.10/24  │
               │   Servicios: DHCP + DNS │
               └────────────┬────────────┘
                            │ ens37 (Host-Only VMnet1)
         ───────────────────┴─────────────────── 192.168.50.0/24
                            │
               ┌────────────┴────────────┐
               │   pc-admin.empresa.local│
               │   Cliente Windows Host  │
               │   IP: 192.168.50.50     │
               │   (Reserva estática MAC)│
               └─────────────────────────┘
```

---

## 2. Plan de Direccionamiento IP Corporativo (`192.168.50.0/24`)

| Rango IP | Cantidad | Uso / Función | Asignación |
| :--- | :---: | :--- | :--- |
| `192.168.50.0` | 1 | Dirección de red | Reservada |
| `192.168.50.1` | 1 | Puerta de enlace (Gateway corporativo) | Exclusión DHCP |
| `192.168.50.2 – 192.168.50.9` | 8 | Infraestructura de red (switches, APs) | Exclusión DHCP |
| `192.168.50.10` | 1 | Servidor Principal (`srv-ubuntu`, `ns1`, `www`, `ftp`, `mail`) | Estática (Exclusión) |
| `192.168.50.11 – 192.168.50.49` | 39 | Crecimiento para servidores estáticos | Exclusión DHCP |
| `192.168.50.50` | 1 | Estación de administración (`pc-admin.empresa.local`) | Reserva estática MAC |
| `192.168.50.51` | 1 | Impresora departamental (`impresora-ti.empresa.local`) | Reserva estática MAC |
| `192.168.50.52 – 192.168.50.99` | 48 | Futuras reservas estáticas por MAC | Exclusión DHCP |
| `192.168.50.100 – 192.168.50.200` | 101 | Estaciones de trabajo corporativas | **Pool Dinámico DHCP** |
| `192.168.50.201 – 192.168.50.254` | 54 | Dispositivos invitados / expansión futura | Exclusión DHCP |
| `192.168.50.255` | 1 | Dirección de Broadcast | Reservada |

- **Default Lease Time:** `28800` segundos (8 horas).
- **Max Lease Time:** `86400` segundos (24 horas).

---

## 3. Archivos Incluidos en esta Carpeta

- `01-netcfg.yaml` — Configuración Netplan (interfaz NAT + Host-Only con IP fija).
- `dhcpd.conf` — Configuración de subred, pool dinámico, exclusiones, leases y reservas MAC.
- `isc-dhcp-server` — Definición de interfaz de escucha IPv4 para DHCP.
- `named.conf` — Archivo principal de BIND9.
- `named.conf.options` — ACL corporativa, recursión y *forwarders* (`8.8.8.8`, `1.1.1.1`).
- `named.conf.local` — Definición de zona directa e inversa.
- `db.empresa.local` — Registros `SOA`, `NS`, `MX`, `A` y `CNAME`.
- `db.rev` — Registros `PTR` para resolución inversa.
