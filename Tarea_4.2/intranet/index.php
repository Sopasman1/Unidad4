<?php
// =============================================================================
// Archivo: /var/www/intranet.empresa.local/public_html/index.php
// Página dinámica de prueba: valida PHP + conexión a MariaDB + estado HTTPS
// =============================================================================
$db_host = 'localhost';
$db_user = 'web_user';
$db_pass = 'Empresa2026!';
$db_name = 'empresa_db';

$conn = @new mysqli($db_host, $db_user, $db_pass, $db_name);
$db_ok = !$conn->connect_error;
$rows = [];
if ($db_ok) {
    $conn->set_charset('utf8mb4');
    $result = $conn->query("SELECT id, servicio, hostname, puerto, estado FROM servicios_corporativos ORDER BY id ASC");
    if ($result) {
        while ($row = $result->fetch_assoc()) {
            $rows[] = $row;
        }
    }
}
$es_https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off');
$tls_proto = $_SERVER['SSL_PROTOCOL'] ?? 'No TLS';
$tls_cipher = $_SERVER['SSL_CIPHER'] ?? 'N/A';
?>
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Intranet Corporativa - intranet.empresa.local</title>
  <style>
    body { font-family: 'Segoe UI', Arial, sans-serif; background: #111827; color: #f3f4f6; margin: 0; padding: 36px; }
    .container { max-width: 860px; margin: 0 auto; background: #1f2937; border-radius: 12px; padding: 28px; box-shadow: 0 10px 30px rgba(0,0,0,0.4); }
    h1 { color: #a78bfa; margin-top: 0; }
    .meta { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 12px; margin: 20px 0; }
    .box { background: #111827; padding: 14px; border-radius: 8px; border-left: 4px solid #8b5cf6; }
    .ok { color: #34d399; font-weight: bold; }
    .err { color: #f87171; font-weight: bold; }
    table { width: 100%; border-collapse: collapse; margin-top: 16px; }
    th, td { padding: 10px 12px; border-bottom: 1px solid #374151; text-align: left; }
    th { background: #111827; color: #c4b5fd; }
  </style>
</head>
<body>
  <div class="container">
    <h1>Intranet Corporativa (PHP + MariaDB)</h1>
    <p><strong>Virtual Host 2:</strong> <code>intranet.empresa.local</code> — Entorno dinámico sobre LAMP + HTTPS.</p>

    <div class="meta">
      <div class="box"><strong>Versión PHP:</strong><br><?= htmlspecialchars(phpversion()) ?></div>
      <div class="box"><strong>Conexión HTTPS:</strong><br><span class="<?= $es_https ? 'ok' : 'err' ?>"><?= $es_https ? 'Segura (' . htmlspecialchars($tls_proto) . ')' : 'Insegura (HTTP)' ?></span></div>
      <div class="box"><strong>Cifrado TLS:</strong><br><?= htmlspecialchars($tls_cipher) ?></div>
      <div class="box"><strong>Base de Datos MariaDB:</strong><br><span class="<?= $db_ok ? 'ok' : 'err' ?>"><?= $db_ok ? 'Conectada (' . htmlspecialchars($conn->server_info) . ')' : 'Error: ' . htmlspecialchars($conn->connect_error) ?></span></div>
    </div>

    <h2>Catálogo de Servicios Consultados desde MariaDB (<code>empresa_db</code>)</h2>
    <?php if ($db_ok && count($rows) > 0): ?>
      <table>
        <thead>
          <tr><th>ID</th><th>Servicio</th><th>Hostname DNS</th><th>Puerto</th><th>Estado</th></tr>
        </thead>
        <tbody>
          <?php foreach ($rows as $r): ?>
            <tr>
              <td><?= htmlspecialchars($r['id']) ?></td>
              <td><?= htmlspecialchars($r['servicio']) ?></td>
              <td><code><?= htmlspecialchars($r['hostname']) ?></code></td>
              <td><?= htmlspecialchars($r['puerto']) ?></td>
              <td><?= htmlspecialchars($r['estado']) ?></td>
            </tr>
          <?php endforeach; ?>
        </tbody>
      </table>
    <?php else: ?>
      <p class="err">No se pudieron cargar los registros de la base de datos.</p>
    <?php endif; ?>
  </div>
</body>
</html>
<?php if ($db_ok) { $conn->close(); } ?>
