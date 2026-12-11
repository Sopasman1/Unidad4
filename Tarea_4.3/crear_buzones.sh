#!/bin/bash
# ==============================================================================
# Script: crear_buzones.sh
# Crea cuentas de correo corporativas en Ubuntu Server 24.04 e inicializa sus
# buzones en formato Maildir (cur, new, tmp) compatibles con Postfix y Dovecot.
#
# Cuentas creadas:
#   - juan@empresa.local    (contraseña: Juan2026!)
#   - maria@empresa.local   (contraseña: Maria2026!)
#   - soporte@empresa.local (contraseña: Soporte2026!)
# ==============================================================================
set -e

# Preparar plantilla /etc/skel/Maildir para futuros usuarios
sudo mkdir -p /etc/skel/Maildir/{cur,new,tmp}
sudo chmod -R 700 /etc/skel/Maildir

crear_buzon() {
    local USUARIO="$1"
    local NOMBRE="$2"
    local PASS="$3"

    if ! id "$USUARIO" &>/dev/null; then
        sudo useradd -m -c "$NOMBRE" -s /usr/sbin/nologin "$USUARIO"
        echo "${USUARIO}:${PASS}" | sudo chpasswd
        echo "[+] Cuenta ${USUARIO}@empresa.local creada."
    else
        echo "[*] Cuenta ${USUARIO}@empresa.local ya existía; verificando Maildir..."
    fi

    sudo mkdir -p "/home/${USUARIO}/Maildir"/{cur,new,tmp}
    sudo chown -R "${USUARIO}:${USUARIO}" "/home/${USUARIO}/Maildir"
    sudo chmod -R 700 "/home/${USUARIO}/Maildir"
}

crear_buzon "juan"    "Juan Perez"      "Juan2026!"
crear_buzon "maria"   "Maria Lopez"     "Maria2026!"
crear_buzon "soporte" "Soporte Tecnico" "Soporte2026!"

echo "[+] Buzones Maildir inicializados correctamente."
