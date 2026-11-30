<?php
declare(strict_types=1);

const LOGIN_FAILURE_LIMIT = 5;
const LOGIN_FAILURE_WINDOW = 900;

function login_throttle_path(string $username, string $ip): string
{
    return rtrim(sys_get_temp_dir(), DIRECTORY_SEPARATOR) . DIRECTORY_SEPARATOR
        . 'btrack-login-' . hash('sha256', strtolower($username) . "\0" . $ip) . '.json';
}

function login_throttle_read(string $username, string $ip): array
{
    $path = login_throttle_path($username, $ip);
    $handle = @fopen($path, 'c+');
    if ($handle === false) return [];
    try {
        if (!flock($handle, LOCK_EX)) return [];
        $raw = stream_get_contents($handle);
        $data = is_string($raw) ? json_decode($raw, true) : null;
        $attempts = is_array($data) && isset($data['attempts']) && is_array($data['attempts']) ? $data['attempts'] : [];
        $cutoff = time() - LOGIN_FAILURE_WINDOW;
        return array_values(array_filter($attempts, static fn ($time) => is_int($time) && $time > $cutoff));
    } finally {
        flock($handle, LOCK_UN);
        fclose($handle);
    }
}

function login_is_throttled(string $username, string $ip): bool
{
    return count(login_throttle_read($username, $ip)) >= LOGIN_FAILURE_LIMIT;
}

function login_record_failure(string $username, string $ip): void
{
    $path = login_throttle_path($username, $ip);
    $handle = @fopen($path, 'c+');
    if ($handle === false || !flock($handle, LOCK_EX)) return;
    try {
        rewind($handle);
        $raw = stream_get_contents($handle);
        $data = is_string($raw) ? json_decode($raw, true) : null;
        $attempts = is_array($data) && isset($data['attempts']) && is_array($data['attempts']) ? $data['attempts'] : [];
        $cutoff = time() - LOGIN_FAILURE_WINDOW;
        $attempts = array_values(array_filter($attempts, static fn ($time) => is_int($time) && $time > $cutoff));
        $attempts[] = time();
        ftruncate($handle, 0);
        rewind($handle);
        fwrite($handle, json_encode(['attempts' => $attempts], JSON_THROW_ON_ERROR));
    } finally {
        flock($handle, LOCK_UN);
        fclose($handle);
    }
}

function login_clear_failures(string $username, string $ip): void
{
    @unlink(login_throttle_path($username, $ip));
}
