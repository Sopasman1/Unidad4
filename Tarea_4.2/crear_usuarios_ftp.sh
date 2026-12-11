#!/bin/bash
# ==============================================================================
# Script: crear_usuarios_ftp.sh
# Crea dos usuarios locales dedicados para pruebas de aislamiento (chroot jail):
#   - ftp_ventas (contraseña: Ventas2026!)
#   - ftp_ti     (contraseña: Sistemas2026!)
# Configura estructura segura de chroot (raíz no escribible + subcarpeta archivos/)
# y los agrega al grupo sftpusers para soporte también por SFTP (OpenSSH).
# ==============================================================================
set -e

# Asegurar que /usr/sbin/nologin esté en /etc/shells para que PAM acepte vsftpd
if ! grep -qxF "/usr/sbin/nologin" /etc/shells; then
    echo "/usr/sbin/nologin" | sudo tee -a /etc/shells > /dev/null
fi

# Grupo para enjaulamiento SFTP vía OpenSSH
sudo groupadd -f sftpusers

crear_usuario_enjaulado() {
    local USUARIO="$1"
    local PASS="$2"

    if ! id "$USUARIO" &>/dev/null; then
        sudo useradd -m -s /usr/sbin/nologin -G sftpusers "$USUARIO"
        echo "${USUARIO}:${PASS}" | sudo chpasswd
        echo "[+] Usuario $USUARIO creado."
    else
        sudo usermod -s /usr/sbin/nologin -aG sftpusers "$USUARIO"
        echo "[*] Usuario $USUARIO ya existía; permisos actualizados."
    fi

    # Estructura de chroot segura para vsftpd (/home/$USER/ftp) y SFTP
    sudo mkdir -p "/home/${USUARIO}/ftp/archivos"

    # La raíz del chroot debe pertenecer a root y NO ser escribible por el usuario
    sudo chown root:root "/home/${USUARIO}"
    sudo chmod 755 "/home/${USUARIO}"
    sudo chown root:root "/home/${USUARIO}/ftp"
    sudo chmod 755 "/home/${USUARIO}/ftp"

    # Subdirectorio de trabajo donde el usuario SÍ puede subir/descargar archivos
    sudo chown "${USUARIO}:${USUARIO}" "/home/${USUARIO}/ftp/archivos"
    sudo chmod 750 "/home/${USUARIO}/ftp/archivos"

    # Archivo de bienvenida para validar aislamiento en pruebas
    echo "Espacio privado del usuario ${USUARIO} en ftp.empresa.local" \
        | sudo tee "/home/${USUARIO}/ftp/archivos/bienvenida_${USUARIO}.txt" > /dev/null
    sudo chown "${USUARIO}:${USUARIO}" "/home/${USUARIO}/ftp/archivos/bienvenida_${USUARIO}.txt"
}

crear_usuario_enjaulado "ftp_ventas" "Ventas2026!"
crear_usuario_enjaulado "ftp_ti" "Sistemas2026!"

echo "[+] Usuarios FTP/SFTP configurados y enjaulados correctamente."
