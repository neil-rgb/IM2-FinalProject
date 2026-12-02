<?php
declare(strict_types=1);

/** Escape a value before displaying it in HTML. */
function e($value): string
{
    return htmlspecialchars((string) $value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

/** Redirect to another local page and stop the current request. */
function redirect(string $location, int $status = 302): void
{
    if (($_SERVER['HTTP_X_BTRACK_REACT'] ?? '') === '1') {
        $notice = pull_flash();
        $draft = $_SESSION['_document_edit_draft'] ?? $_SESSION['_document_status_draft'] ?? null;
        unset($_SESSION['_document_edit_draft'], $_SESSION['_document_status_draft']);
        header('Content-Type: application/json; charset=UTF-8');
        header('Cache-Control: no-store');
        echo json_encode([
            'ok' => ($notice['type'] ?? '') !== 'error' && $draft === null,
            'redirect' => $location,
            'notice' => $notice,
            'errors' => $draft['errors'] ?? (isset($draft['message']) ? ['_form' => $draft['message']] : [])
        ]);
        exit;
    }
    if (preg_match('/[\r\n]/', $location) === 1) {
        throw new InvalidArgumentException('Invalid redirect location.');
    }

    header('Location: ' . $location, true, $status);
    exit;
}

function is_post_request(): bool
{
    return strtoupper((string) ($_SERVER['REQUEST_METHOD'] ?? 'GET')) === 'POST';
}

function post_value(string $key, string $default = ''): string
{
    $value = $_POST[$key] ?? $default;

    return is_string($value) ? trim($value) : $default;
}

function query_value(string $key, string $default = ''): string
{
    $value = $_GET[$key] ?? $default;

    return is_string($value) ? trim($value) : $default;
}

function document_type_label(string $name): string
{
    return $name === 'Finance' ? 'Financial Records' : $name;
}

function committee_label(string $name): string
{
    return $name === 'Finance' ? 'Finance Committee' : $name;
}

function find_or_create_committee(PDO $connection, string $name): ?int
{
    $name = trim($name);
    if ($name === '') return null;
    if (strcasecmp($name, 'Finance Committee') === 0) $name = 'Finance';
    $statement = $connection->prepare('INSERT INTO Committees (committee_name) VALUES (?) ON DUPLICATE KEY UPDATE committee_id = LAST_INSERT_ID(committee_id)');
    $statement->execute([$name]);
    return (int) $connection->lastInsertId();
}

/** Display storage cabinet numbers without padding while preserving stored values. */
function cabinet_label(string $cabinet): string
{
    if (preg_match('/^\s*Cabinet\s+0*(\d+)\s*$/i', $cabinet, $matches) === 1) {
        return 'Cabinet ' . (int) $matches[1];
    }

    return $cabinet;
}

/** Format cabinet names embedded in a full paper-location label. */
function storage_location_label(string $location): string
{
    return preg_replace_callback(
        '/\bCabinet\s+0*(\d+)\b/i',
        static fn (array $matches): string => 'Cabinet ' . (int) $matches[1],
        $location
    ) ?? $location;
}

/** One catalog row represents one physical folder, regardless of document count. */
function storage_folder_catalog(string $search = '', string $year = '', string $status = '', string $category = ''): array
{
    [$conditions, $params] = document_filter_conditions($search, $year, $status, $category);
    $matches = $conditions ? implode(' AND ', $conditions) : '1=1';
    $statement = db()->prepare(
        "SELECT l.location_id, l.cabinet, l.drawer, l.folder,
                COUNT(d.document_id) AS document_count,
                SUM(CASE WHEN d.document_id IS NOT NULL AND ($matches) THEN 1 ELSE 0 END) AS matching_count,
                COUNT(DISTINCT d.committee_id) AS committee_count,
                COUNT(d.committee_id) AS assigned_count,
                MIN(d.committee_id) AS committee_id,
                GROUP_CONCAT(DISTINCT CASE WHEN c.committee_name = 'Finance' THEN :finance_label
                    ELSE c.committee_name END ORDER BY c.committee_name SEPARATOR ', ') AS committee_name,
                SUM(CASE WHEN d.document_id IS NOT NULL AND d.committee_id IS NULL THEN 1 ELSE 0 END) AS unassigned_count
         FROM Storage_Locations l
         LEFT JOIN Documents d ON d.location_id = l.location_id
         LEFT JOIN Document_Types t ON t.type_id = d.type_id
         LEFT JOIN Committees c ON c.committee_id = d.committee_id
         GROUP BY l.location_id, l.cabinet, l.drawer, l.folder
         ORDER BY l.cabinet, l.drawer, l.folder"
    );
    $statement->execute($params + ['finance_label' => committee_label('Finance')]);
    return $statement->fetchAll();
}

/** Call inside the save transaction. Locking the folder serializes concurrent assignments. */
function validate_folder_committee(PDO $connection, int $locationId, int $committeeId, int $documentId = 0): void
{
    $folder = $connection->prepare('SELECT location_id FROM Storage_Locations WHERE location_id = ? FOR UPDATE');
    $folder->execute([$locationId]);
    if ($folder->fetchColumn() === false) {
        throw new UnexpectedValueException('Choose an existing paper folder.');
    }
    $committee = $connection->prepare('SELECT committee_id FROM Committees WHERE committee_id = ?');
    $committee->execute([$committeeId]);
    if ($committee->fetchColumn() === false) {
        throw new UnexpectedValueException('Choose an existing committee.');
    }
    $conflict = $connection->prepare(
        'SELECT c.committee_name FROM Documents d JOIN Committees c ON c.committee_id = d.committee_id
         WHERE d.location_id = ? AND d.document_id <> ? AND d.committee_id <> ? LIMIT 1'
    );
    $conflict->execute([$locationId, $documentId, $committeeId]);
    $otherCommittee = $conflict->fetchColumn();
    if ($otherCommittee !== false) {
        throw new UnexpectedValueException('This folder contains documents assigned to ' . committee_label($otherCommittee) . '. Choose a folder for the selected committee.');
    }
}

/** Load website branding outside MySQL so it stays out of the project database. */
function get_barangay_profile(): array
{
    $defaults = [
        'barangay_name' => 'BARANGAY SAN ROQUE',
        'location' => 'Santo Domingo, Albay, Philippines',
        'office_address' => '',
    ];
    $profilePath = (defined('BASE_PATH') ? BASE_PATH : dirname(__DIR__)) . '/config/barangay-profile.local.php';
    if (!is_file($profilePath)) {
        return $defaults;
    }

    $profile = require $profilePath;
    if (!is_array($profile)) {
        return $defaults;
    }

    foreach ($defaults as $field => $default) {
        $defaults[$field] = is_string($profile[$field] ?? null) ? $profile[$field] : $default;
    }

    return $defaults;
}

/** Save website branding to a local PHP config file, separate from MySQL. */
function save_barangay_profile(array $profile): void
{
    $profilePath = (defined('BASE_PATH') ? BASE_PATH : dirname(__DIR__)) . '/config/barangay-profile.local.php';
    $safeProfile = [
        'barangay_name' => trim((string) ($profile['barangay_name'] ?? '')),
        'location' => trim((string) ($profile['location'] ?? '')),
        'office_address' => trim((string) ($profile['office_address'] ?? '')),
    ];
    $contents = "<?php\nreturn " . var_export($safeProfile, true) . ";\n";
    if (file_put_contents($profilePath, $contents, LOCK_EX) === false) {
        throw new RuntimeException('Could not write the website profile settings file.');
    }
}

/** Read the supported document list filters for the results and sidebar. */
function document_list_filters(): array
{
    try {
        $years = array_map('strval', db()->query('SELECT DISTINCT YEAR(date_received) FROM Documents ORDER BY 1 DESC')->fetchAll(PDO::FETCH_COLUMN));
    } catch (PDOException $exception) {
        error_log('B-TRACK year filter load error: ' . $exception->getMessage());
        $years = [];
    }
    $statuses = ['Pending', 'In Process', 'Completed'];
    $year = query_value('year', '2026');
    $status = query_value('status');

    return [
        $years,
        $statuses,
        query_value('search'),
        in_array($year, $years, true) ? $year : '',
        in_array($status, $statuses, true) ? $status : '',
    ];
}

/** Carry the filters and originating view through document navigation. */
function document_browse_query(): array
{
    $query = array_filter(array_intersect_key($_GET, array_flip(['search', 'year', 'status', 'category', 'page', 'folder_id', 'cabinet', 'drawer'])), 'is_string');

    $origin = query_value('from');

    if (in_array($origin, ['list', 'folder'], true)) {
        $query['from'] = $origin;
    }

    return $query;
}

/** Link to the overview and the page from which a document was opened. */
function document_breadcrumb_parents(array $browseQuery): array
{
    $origin = $browseQuery['from'] ?? '';
    unset($browseQuery['from']);
    $suffix = $browseQuery === [] ? '' : '?' . http_build_query($browseQuery);
    $overviewQuery = $browseQuery;
    unset($overviewQuery['folder_id'], $overviewQuery['page'], $overviewQuery['cabinet'], $overviewQuery['drawer']);
    $items = [['Overview', '../dashboard.php' . ($overviewQuery ? '?' . http_build_query($overviewQuery) : '')]];

    if ($origin === 'folder' && isset($browseQuery['folder_id'])) {
        $items[] = ['All records', 'index.php' . ($overviewQuery ? '?' . http_build_query($overviewQuery) : '')];
        $statement = db()->prepare('SELECT cabinet, drawer, folder FROM Storage_Locations WHERE location_id = ?');
        $statement->execute([$browseQuery['folder_id']]);
        $storage = $statement->fetch();
        if ($storage) {
            $items[] = [cabinet_label($storage['cabinet']), 'index.php?' . http_build_query($overviewQuery + ['cabinet' => $storage['cabinet']])];
            $items[] = [$storage['drawer'], 'index.php?' . http_build_query($overviewQuery + ['cabinet' => $storage['cabinet'], 'drawer' => $storage['drawer']])];
            $items[] = [$storage['folder'], 'index.php' . $suffix];
        }
    }

    if ($origin === 'list') {
        $items[] = ['All records', 'index.php' . $suffix];
    }

    return $items;
}

/** Store a one-request message in the session. */
function flash(string $type, string $title, string $message): void
{
    $_SESSION['_flash'] = [
        'type' => $type,
        'title' => $title,
        'message' => $message,
    ];
}

/** Retrieve and remove the current flash message. */
function pull_flash(): ?array
{
    $message = $_SESSION['_flash'] ?? null;
    unset($_SESSION['_flash']);

    return is_array($message) ? $message : null;
}

/** Return the session CSRF token, creating it when necessary. */
function csrf_token(): string
{
    if (empty($_SESSION['_csrf_token']) || !is_string($_SESSION['_csrf_token'])) {
        $_SESSION['_csrf_token'] = bin2hex(random_bytes(32));
    }

    return $_SESSION['_csrf_token'];
}

function csrf_field(): string
{
    return '<input type="hidden" name="_token" value="' . e(csrf_token()) . '">';
}

function verify_csrf_token(?string $token): bool
{
    $sessionToken = $_SESSION['_csrf_token'] ?? '';

    return is_string($token)
        && is_string($sessionToken)
        && $sessionToken !== ''
        && hash_equals($sessionToken, $token);
}

/** Show an exact storage location in a compact, unambiguous form. */
function storage_location_code(string $cabinet, string $drawer, string $folder): string
{
    $part = static function (string $label, string $prefix, int $width = 1): string {
        if (preg_match('/(\d+)/', $label, $matches) === 1) {
            $number = (string) (int) $matches[1];
            return $prefix . ($width > 1 ? str_pad($number, $width, '0', STR_PAD_LEFT) : $number);
        }

        $suffix = strtoupper(preg_replace('/[^a-z0-9]+/i', '', preg_replace('/^(cabinet|drawer|folder)\s*/i', '', $label) ?? '') ?? '');
        return $prefix . ($suffix !== '' ? $suffix : '0');
    };

    return $part($cabinet, 'C') . '-' . $part($drawer, 'D') . '-' . $part($folder, 'F', 2);
}

/** Convert a status label into a safe CSS modifier. */
function status_slug(string $status): string
{
    $slug = strtolower(trim($status));
    $slug = preg_replace('/[^a-z0-9]+/', '-', $slug) ?? '';

    return trim($slug, '-');
}

function next_document_status(string $status): ?string
{
    return match ($status) {
        'Pending' => 'In Process',
        'In Process' => 'Completed',
        default => null,
    };
}

/** Read document rows in the shape shared by the cabinet and list views. */
function fetch_documents(): array
{
    $sql = <<<'SQL'
        SELECT d.document_id AS id,
               d.location_id, d.committee_id, c.committee_name,
               d.tracking_number AS tracking,
               d.title,
               t.type_name AS category,
               d.direction,
               d.sender_recipient AS party_name,
               d.date_received AS recorded,
               d.status,
               CONCAT(l.cabinet, ' / ', l.drawer, ' / ', l.folder) AS location,
               d.created_at AS recorded_at,
               u.full_name AS recorded_by
        FROM Documents d
        JOIN Document_Types t ON t.type_id = d.type_id
        LEFT JOIN Committees c ON c.committee_id = d.committee_id
        JOIN Storage_Locations l ON l.location_id = d.location_id
        JOIN Users u ON u.user_id = d.recorded_by
        ORDER BY d.created_at DESC, d.document_id DESC
        SQL;

    return db()->query($sql)->fetchAll();
}

function document_filter_conditions(
    string $search = '',
    string $year = '',
    string $status = '',
    string $category = '',
    string $locationId = ''
): array {
    $where = [];
    $params = [];
    if ($search !== '') {
        $where[] = '(d.tracking_number LIKE :tracking OR d.title LIKE :title)';
        $params['tracking'] = '%' . $search . '%';
        $params['title'] = '%' . $search . '%';
    }
    if (preg_match('/^\d{4}$/', $year)) {
        $where[] = 'YEAR(d.date_received) = :year';
        $params['year'] = (int) $year;
    }
    if (in_array($status, ['Pending', 'In Process', 'Completed'], true)) {
        $where[] = 'd.status = :status';
        $params['status'] = $status;
    }
    if ($category !== '') {
        $where[] = 't.type_name = :category';
        $params['category'] = $category;
    }
    if (ctype_digit($locationId) && (int) $locationId > 0) {
        $where[] = 'd.location_id = :location_id';
        $params['location_id'] = (int) $locationId;
    }

    return [$where, $params];
}

function search_documents(
    string $search = '', string $year = '', string $status = '', string $category = '',
    string $locationId = '', int $page = 1, int $perPage = 50
): array {
    [$where, $params] = document_filter_conditions($search, $year, $status, $category, $locationId);

    $filterSql = $where ? ' WHERE ' . implode(' AND ', $where) : '';
    $connection = db();
    $countQuery = $connection->prepare(
        'SELECT COUNT(*) FROM Documents d JOIN Document_Types t ON t.type_id = d.type_id' . $filterSql
    );
    foreach ($params as $name => $value) {
        $countQuery->bindValue(':' . $name, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
    }
    $countQuery->execute();
    $total = (int) $countQuery->fetchColumn();

    $perPage = min(100, max(1, $perPage));
    $totalPages = max(1, (int) ceil($total / $perPage));
    $page = min($totalPages, max(1, $page));
    $offset = ($page - 1) * $perPage;

    $sql = <<<'SQL'
        SELECT d.document_id AS id, d.location_id, d.committee_id, c.committee_name, d.tracking_number AS tracking, d.title,
               t.type_name AS category, d.direction, d.sender_recipient AS party_name,
               d.date_received AS recorded, d.status,
               CONCAT(l.cabinet, ' / ', l.drawer, ' / ', l.folder) AS location,
               d.created_at AS recorded_at, u.full_name AS recorded_by
        FROM Documents d
        JOIN Document_Types t ON t.type_id = d.type_id
        LEFT JOIN Committees c ON c.committee_id = d.committee_id
        JOIN Storage_Locations l ON l.location_id = d.location_id
        JOIN Users u ON u.user_id = d.recorded_by
        SQL;
    $sql .= $filterSql . ' ORDER BY d.created_at DESC, d.document_id DESC LIMIT :limit OFFSET :offset';
    $statement = $connection->prepare($sql);
    foreach ($params as $name => $value) {
        $statement->bindValue(':' . $name, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
    }
    $statement->bindValue(':limit', $perPage, PDO::PARAM_INT);
    $statement->bindValue(':offset', $offset, PDO::PARAM_INT);
    $statement->execute();

    return [
        'rows' => $statement->fetchAll(),
        'pagination' => [
            'page' => $page,
            'per_page' => $perPage,
            'total' => $total,
            'total_pages' => $totalPages,
            'start' => $total === 0 ? 0 : $offset + 1,
            'end' => min($offset + $perPage, $total),
        ],
    ];
}
