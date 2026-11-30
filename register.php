<?php
declare(strict_types=1);

require_once __DIR__ . '/includes/auth.php';

require_guest();
redirect('login.php?notice=registration-closed', 303);
