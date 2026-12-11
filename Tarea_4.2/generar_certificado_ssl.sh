#!/bin/bash
# ==============================================================================
# Script: generar_certificado_ssl.sh
# Genera un certificado SSL/TLS autofirmado (RSA 2048, SHA-256, 365 días)
# con Subject Alternative Names (SAN) válido para Web (HTTPS), FTP (FTPS)
# y Correo (SMTP/IMAP TLS en la Tarea 4.3).
# ==============================================================================
set -e

CERT_FILE="/etc/ssl/certs/empresa.local.crt"
KEY_FILE="/etc/ssl/private/empresa.local.key"

echo "[*] Generando certificado SSL/TLS autofirmado con SANs para empresa.local..."

sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout "$KEY_FILE" \
  -out "$CERT_FILE" \
  -subj "/C=MX/ST=Estado/L=Ciudad/O=Empresa Corporativa/OU=TI/CN=empresa.local" \
  -addext "subjectAltName=DNS:empresa.local,DNS:www.empresa.local,DNS:intranet.empresa.local,DNS:ftp.empresa.local,DNS:mail.empresa.local,IP:192.168.50.10"

sudo chmod 600 "$KEY_FILE"
sudo chmod 644 "$CERT_FILE"

echo "[+] Certificado generado:"
sudo openssl x509 -in "$CERT_FILE" -noout -subject -dates -ext subjectAltName
