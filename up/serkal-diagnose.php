<?php
declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');

function respond(int $status, string $code): void {
    http_response_code($status);
    echo json_encode(['ok' => $status === 202, 'code' => $code]);
    exit;
}

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    header('Allow: POST');
    respond(405, 'method');
}
if (strtolower(trim(explode(';', $_SERVER['CONTENT_TYPE'] ?? '')[0])) !== 'application/json') {
    respond(415, 'content_type');
}
$input = file_get_contents('php://input', false, null, 0, 360001);
if ($input === false || strlen($input) > 360000) respond(413, 'size');
$data = json_decode($input, true, 8);
if (!is_array($data)) respond(400, 'json');

$report = $data['report'] ?? null;
$platform = $data['platform'] ?? null;
$comment = $data['comment'] ?? '';
$reply = $data['reply'] ?? '';
$format = $data['format'] ?? 'auto';
if (!is_string($report) || trim($report) === '' || strlen($report) > 263000 ||
    preg_match('/[\x00-\x08\x0B\x0C\x0E-\x1F]/', $report) ||
    !in_array($platform, ['Desktop', 'Android'], true) ||
    !is_string($comment) || strlen($comment) > 8000 ||
    !is_string($reply) || strlen($reply) > 254 ||
    ($reply !== '' && !filter_var($reply, FILTER_VALIDATE_EMAIL)) ||
    !in_array($format, ['auto', 'attachment'], true)) respond(400, 'fields');

// The destination and mail headers are controlled by the server.
$recipient = 'support@serkal.de';
$report = str_replace(["\r\n", "\r"], "\n", $report);
$attach = $format === 'attachment' || substr_count(rtrim($report, "\n"), "\n") >= 150 || strlen($report) > 12000;
$body = "SerKal $platform\n";
if ($reply !== '') $body .= "Kontakt: $reply\n";
if (trim($comment) !== '') $body .= "\nKommentar:\n$comment\n";
$body .= $attach ? "\nDer Diagnosebericht liegt als Textdatei bei.\n" : "\n$report";
$encode = static function (string $text): string { return chunk_split(base64_encode($text), 76, "\r\n"); };
$senderName = $reply === '' ? 'SerKal Diagnose' : '"' . addcslashes($reply, "\\\"") . '"';
$headers = "From: $senderName <support@serkal.de>\r\nMIME-Version: 1.0\r\n";
if ($reply !== '') $headers .= "Reply-To: $reply\r\n";
if ($attach) {
    $boundary = 'serkal-' . bin2hex(random_bytes(16));
    $headers .= "Content-Type: multipart/mixed; boundary=\"$boundary\"";
    $mailBody = "--$boundary\r\nContent-Type: text/plain; charset=UTF-8\r\nContent-Transfer-Encoding: base64\r\n\r\n"
        . $encode($body) . "--$boundary\r\nContent-Type: text/plain; charset=UTF-8\r\n"
        . "Content-Disposition: attachment; filename=\"SerKal-Diagnose.txt\"\r\nContent-Transfer-Encoding: base64\r\n\r\n"
        . $encode($report) . "--$boundary--\r\n";
} else {
    $headers .= "Content-Type: text/plain; charset=UTF-8\r\nContent-Transfer-Encoding: base64";
    $mailBody = $encode($body);
}

// Store only short-lived counters and fingerprints, outside the document root.
$dir = sys_get_temp_dir() . '/serkal-diagnose-' . hash('sha256', __DIR__);
if (!is_dir($dir) && !@mkdir($dir, 0700) && !is_dir($dir)) respond(503, 'unavailable');
$lock = @fopen($dir . '/lock', 'c+');
if (!$lock || !flock($lock, LOCK_EX)) respond(503, 'unavailable');
$now = time();
$stateFile = $dir . '/state.json';
$state = is_file($stateFile) ? json_decode((string) file_get_contents($stateFile), true) : [];
if (!is_array($state)) respond(503, 'unavailable');
$sent = array_filter($state['sent'] ?? [], static function ($time) use ($now) { return $time > $now - 86400; });
$attempts = array_filter($state['attempts'] ?? [], static function ($row) use ($now) { return $row[0] > $now - 3600; });
$id = hash('sha256', json_encode([$platform, $reply, $comment, $report]));
if (isset($sent[$id])) respond(202, 'accepted');
$ip = hash('sha256', $_SERVER['REMOTE_ADDR'] ?? '');
$perIp = count(array_filter($attempts, static function ($row) use ($ip) { return $row[1] === $ip; }));
if ($perIp >= 5 || count($attempts) >= 60 || count($sent) >= 240) respond(429, 'rate');
$attempts[] = [$now, $ip];
$save = static function (array $sent) use ($stateFile, $attempts): bool {
    $temp = $stateFile . '.tmp';
    return @file_put_contents($temp, json_encode(['sent' => $sent, 'attempts' => array_values($attempts)])) !== false
        && @rename($temp, $stateFile);
};
if (!$save($sent)) respond(503, 'unavailable');
if (!@mail($recipient, "SerKal $platform - Diagnosebericht", $mailBody, $headers)) respond(503, 'mail_unavailable');
$sent[$id] = $now;
$save($sent);
respond(202, 'accepted');
