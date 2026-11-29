<?php
declare(strict_types=1);

require_once __DIR__ . '/../includes/auth.php';
require_auth('../login.php');

if (is_post_request()) {
    http_response_code(410);
    header('Content-Type: application/json; charset=UTF-8');
    echo json_encode(['message' => 'This action is no longer available.']);
    exit;
}

// Keep bookmarks to the retired page working.
redirect('../dashboard.php');
