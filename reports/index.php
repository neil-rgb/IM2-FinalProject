<?php
declare(strict_types=1);

require_once dirname(__DIR__) . '/includes/auth.php';
require_auth('../login.php');
$status = query_value('status');
$suffix = in_array($status, ['Pending', 'Completed'], true) ? '?' . http_build_query(['status' => $status]) : '';
redirect('../documents/index.php' . $suffix);
