#!/bin/bash
# ==============================================================================
# Script: probar_correo_tls.sh
# Realiza una prueba automatizada de envío SMTP autenticado con STARTTLS (587)
# de juan@empresa.local -> maria@empresa.local usando swaks y verifica la
# llegada del archivo en el buzón Maildir de maria.
# ==============================================================================
set -e

echo "[*] Enviando correo de prueba por SMTP STARTTLS (puerto 587) con SASL..."
swaks \
  --to maria@empresa.local \
  --from juan@empresa.local \
  --server mail.empresa.local \
  --port 587 \
  --tls \
  --auth-user juan \
  --auth-password 'Juan2026!' \
  --header "Subject: Prueba corporativa SMTP/IMAP TLS - Unidad 4" \
  --body "Hola Maria, este es un correo de prueba enviado con Postfix (STARTTLS 587) y entregado en Maildir para Dovecot (IMAPS 993)."

echo ""
echo "[*] Esperando 2 segundos para entrega local en Maildir..."
sleep 2

echo "[*] Contenido actual en /home/maria/Maildir/new/:"
sudo ls -la /home/maria/Maildir/new/
