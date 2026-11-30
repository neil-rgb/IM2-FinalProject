<?php
declare(strict_types=1);

require_once __DIR__ . '/../includes/auth.php';
require_auth('../login.php');
http_response_code(410);
header('Content-Type: text/plain; charset=UTF-8');
exit('Soft-copy access is no longer available.');
