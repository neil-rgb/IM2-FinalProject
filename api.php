<?php
declare(strict_types=1);
require_once __DIR__ . '/includes/auth.php';
require_once __DIR__ . '/includes/barangay-location.php';
header('Content-Type: application/json; charset=UTF-8');
header('Cache-Control: no-store');
if (query_value('auth') === '1') {
    echo json_encode(['csrf' => csrf_token()]);
    exit;
}
if (!is_authenticated()) {
    http_response_code(401);
    echo json_encode(['message' => 'Sign in to continue.']);
    exit;
}
try {
    $db = db();
    $active = $db->prepare('SELECT status FROM Users WHERE user_id = ?');
    $active->execute([current_user()['id']]);
    $accountStatus = $active->fetchColumn();
    if ($accountStatus === false) {
        // A database reset can leave a valid-looking PHP session for a user
        // that no longer exists. Clear it so the login page won't redirect
        // back into the dashboard/API 401 loop.
        logout_user();
        http_response_code(401);
        echo json_encode(['message' => 'Your previous sign-in session is no longer valid. Sign in again.']);
        exit;
    }
    if ($accountStatus !== 'Active') {
        http_response_code(403);
        echo json_encode(['message' => 'This account is inactive. Contact the system administrator.']);
        exit;
    }
    if (is_post_request() && post_value('_action') === 'add_folder') {
        if (!verify_csrf_token(post_value('_token'))) {
            http_response_code(403);
            echo json_encode(['message' => 'Your session expired. Refresh and try again.']);
            exit;
        }
        $cabinet = post_value('cabinet');
        $drawer = post_value('drawer');
        if (!in_array($drawer, ['Drawer 1', 'Drawer 2', 'Drawer 3'], true)) {
            http_response_code(422);
            echo json_encode(['message' => 'Choose a valid drawer.']);
            exit;
        }
        $db->beginTransaction();
        $locations = $db->prepare('SELECT folder FROM Storage_Locations WHERE cabinet = ? AND drawer = ? FOR UPDATE');
        $locations->execute([$cabinet, $drawer]);
        $existing = $locations->fetchAll(PDO::FETCH_COLUMN);
        if (!$existing) {
            $db->rollBack();
            http_response_code(422);
            echo json_encode(['message' => 'Choose an existing cabinet and drawer.']);
            exit;
        }
        $name = null;
        for ($i = 1; $i <= 10; $i++) {
            $candidate = sprintf('Folder %03d', $i);
            if (!in_array($candidate, $existing, true)) { $name = $candidate; break; }
        }
        if ($name === null) {
            $db->rollBack();
            http_response_code(422);
            echo json_encode(['message' => 'This drawer already has 10 folders. Choose another drawer.']);
            exit;
        }
        $insert = $db->prepare('INSERT INTO Storage_Locations (cabinet, drawer, folder) VALUES (?, ?, ?)');
        $insert->execute([$cabinet, $drawer, $name]);
        $id = (int) $db->lastInsertId();
        $db->commit();
        echo json_encode(['location_id' => $id, 'folder' => $name]);
        exit;
    }
    if (query_value('record') !== '') {
        $id = filter_var(query_value('record'), FILTER_VALIDATE_INT);
        $record = $db->prepare(
            'SELECT d.*, u.full_name AS recorded_by_name
             FROM Documents d
             JOIN Users u ON u.user_id = d.recorded_by
             WHERE d.document_id = ?'
        );
        $record->execute([$id ?: 0]);
        $document = $record->fetch();
        if (!$document) {
            http_response_code(404);
            echo json_encode(['message' => 'Document not found.']);
            exit;
        }
        $history = $db->prepare('SELECT h.*, u.full_name AS handled_by_name FROM Processing_History h JOIN Users u ON u.user_id=h.handled_by WHERE h.document_id=? ORDER BY h.action_date DESC, h.history_id DESC');
        $history->execute([$id]);
        echo json_encode(['document' => $document, 'history' => $history->fetchAll()]);
        exit;
    }
    $profile = get_barangay_profile();
    $requestedPage = filter_var(query_value('page', '1'), FILTER_VALIDATE_INT);
    $page = is_int($requestedPage) && $requestedPage > 0 ? $requestedPage : 1;
    $folders = storage_folder_catalog(query_value('search'), query_value('year'), query_value('status'), query_value('category'));
    $folderId = query_value('folder_id');
    $openFolder = null;
    foreach ($folders as $folder) {
        if ((string) $folder['location_id'] === $folderId) $openFolder = $folder;
    }
    $documentPage = search_documents(
        query_value('search'),
        query_value('year'),
        query_value('status'),
        query_value('category'),
        $openFolder ? (string) $openFolder['location_id'] : query_value('location_id'),
        $page
    );
    if ($folderId !== '' && !$openFolder) {
        $documentPage = ['rows' => [], 'pagination' => ['page' => 1, 'per_page' => 50, 'total' => 0, 'total_pages' => 1, 'start' => 0, 'end' => 0]];
    }
    echo json_encode([
        'user' => current_user(), 'csrf' => csrf_token(), 'today' => date('Y-m-d'),
        'documents' => array_map(
            static fn (array $row): array => $row + ['category_label' => document_type_label($row['category'])],
            $documentPage['rows']
        ),
        'pagination' => $documentPage['pagination'],
        'years' => $db->query('SELECT DISTINCT YEAR(date_received) AS year FROM Documents ORDER BY year DESC')->fetchAll(PDO::FETCH_COLUMN),
        'status_counts' => $db->query("SELECT status, COUNT(*) AS total FROM Documents GROUP BY status")->fetchAll(PDO::FETCH_KEY_PAIR),
        'types' => array_map(
            static fn (array $type): array => $type + ['label' => document_type_label($type['type_name'])],
            $db->query('SELECT * FROM Document_Types ORDER BY type_id')->fetchAll()
        ),
        'locations' => $folders,
        'open_folder' => $openFolder,
        'committees' => array_map(
            static fn (array $committee): array => $committee + ['label' => committee_label($committee['committee_name'])],
            $db->query('SELECT committee_id, committee_name FROM Committees ORDER BY committee_name')->fetchAll()
        ),
        'profile' => $profile + barangay_profile_selection($profile),
        'notice' => pull_flash()
    ]);
} catch (PDOException $error) {
    error_log('B-TRACK React API: ' . $error->getMessage());
    http_response_code(503);
    echo json_encode(['message' => 'Records could not be loaded. Check MySQL and try again.']);
}
