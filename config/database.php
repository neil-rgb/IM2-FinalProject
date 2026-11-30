<?php
declare(strict_types=1);

if (!defined('DB_HOST')) {
    $localConfig = __DIR__ . '/database.local.php';
    if (is_file($localConfig)) {
        require_once $localConfig;
    }
    define('DB_HOST', getenv('BTRACK_DB_HOST') ?: '127.0.0.1');
    define('DB_PORT', getenv('BTRACK_DB_PORT') ?: '3306');
    define('DB_NAME', getenv('BTRACK_DB_NAME') ?: 'btrack');
    if (!defined('DB_USER')) define('DB_USER', getenv('BTRACK_DB_USER') ?: 'btrack_app');
    if (!defined('DB_PASSWORD')) define('DB_PASSWORD', getenv('BTRACK_DB_PASSWORD') ?: '');
}

function db(): PDO
{
    static $connection = null;

    if ($connection instanceof PDO) {
        return $connection;
    }

    $dsn = sprintf('mysql:host=%s;port=%s;dbname=%s;charset=utf8mb4', DB_HOST, DB_PORT, DB_NAME);
    $connection = new PDO($dsn, DB_USER, DB_PASSWORD, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);

    return $connection;
}
