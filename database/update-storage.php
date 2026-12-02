<?php
declare(strict_types=1);

// Apply the storage update from Git Bash without importing the full sample database.
if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

require_once dirname(__DIR__) . '/config/database.php';

$options = getopt('', ['host:', 'port:', 'database:', 'user:', 'password', 'help']);
if (isset($options['help'])) {
    echo "Usage: php database/update-storage.php [--user=root] [--password] [--host=127.0.0.1] [--port=3306] [--database=btrack]\n";
    echo "Uses the website's database configuration by default. --password asks for the selected MySQL user's password.\n";
    exit(0);
}

$host = (string) ($options['host'] ?? DB_HOST);
$port = (string) ($options['port'] ?? DB_PORT);
$name = (string) ($options['database'] ?? DB_NAME);
$user = (string) ($options['user'] ?? DB_USER);
$password = isset($options['user']) ? '' : (string) DB_PASSWORD;
if (array_key_exists('password', $options)) {
    fwrite(STDOUT, "MySQL password: ");
    $password = rtrim((string) fgets(STDIN), "\r\n");
}

if (!preg_match('/^[a-zA-Z0-9_.-]+$/', $host) || !ctype_digit($port)
    || !preg_match('/^[a-zA-Z0-9_]+$/', $name)) {
    fwrite(STDERR, "Invalid database host, port, or name.\n");
    exit(1);
}

/** Split this migration's statements, including its DELIMITER blocks. */
function storage_migration_statements(string $path): array
{
    $lines = file($path, FILE_IGNORE_NEW_LINES);
    if ($lines === false) {
        throw new RuntimeException('The storage migration file is missing. Pull the latest project files first.');
    }
    $statements = [];
    $delimiter = ';';
    $buffer = '';
    foreach ($lines as $line) {
        $trimmed = trim($line);
        if ($trimmed === '' || str_starts_with($trimmed, '--')) {
            continue;
        }
        if (preg_match('/^DELIMITER\s+(\S+)$/i', $trimmed, $match)) {
            if (trim($buffer) !== '') {
                throw new RuntimeException('Incomplete SQL statement before DELIMITER.');
            }
            $delimiter = $match[1];
            continue;
        }
        $buffer .= $line . "\n";
        if (str_ends_with($trimmed, $delimiter)) {
            $statements[] = substr(rtrim($buffer), 0, -strlen($delimiter));
            $buffer = '';
        }
    }
    if (trim($buffer) !== '') {
        throw new RuntimeException('Incomplete SQL statement at end of migration.');
    }
    return $statements;
}

try {
    $connection = new PDO("mysql:host=$host;port=$port;dbname=$name;charset=utf8mb4", $user, $password, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);
    $lockName = 'btrack-storage-update-' . $name;
    $lock = $connection->prepare('SELECT GET_LOCK(?, 10)');
    $lock->execute([$lockName]);
    if ((int) $lock->fetchColumn() !== 1) {
        throw new RuntimeException('Another storage update is running. Try again after it finishes.');
    }
    try {
        echo "Checking and updating $name on $host:$port...\n";
        foreach (storage_migration_statements(__DIR__ . '/migrations/20261202_storage_limits.sql') as $sql) {
            $statement = $connection->prepare($sql);
            $statement->execute();
            $statement->closeCursor();
        }
        $counts = $connection->query('SELECT (SELECT COUNT(*) FROM Documents) AS documents,
            (SELECT COUNT(*) FROM Storage_Locations) AS folders')->fetch();
        echo "Storage update completed. Existing documents and accounts were kept.\n";
        echo "Rules: 3 drawers per cabinet, up to 10 folders per drawer, up to 10 documents per folder; committees may share a folder.\n";
        echo "Current records: {$counts['documents']} documents, {$counts['folders']} folders.\n";
    } finally {
        $release = $connection->prepare('SELECT RELEASE_LOCK(?)');
        $release->execute([$lockName]);
    }
} catch (Throwable $exception) {
    fwrite(STDERR, "Storage update failed: " . $exception->getMessage() . "\n");
    fwrite(STDERR, "The update does not delete documents or reset accounts. Fix the reported issue and rerun this command.\n");
    exit(1);
}
