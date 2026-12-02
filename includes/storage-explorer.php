<?php
// Server-rendered counterpart of the List view storage explorer.
$storageFolders = storage_folder_catalog(query_value('search'), query_value('year'), query_value('status'), query_value('category'));
$storageFilters = array_filter([
    'search' => query_value('search'), 'year' => query_value('year'),
    'status' => query_value('status'), 'category' => query_value('category'),
], static fn (string $value): bool => $value !== '');
$storageUrl = static function (array $selection = []) use ($storageFilters): string {
    $query = http_build_query($storageFilters + $selection);
    return 'index.php' . ($query ? '?' . $query : '');
};
$openStorageFolder = null;
foreach ($storageFolders as $storageFolder) {
    if ((string) $storageFolder['location_id'] === query_value('folder_id')) $openStorageFolder = $storageFolder;
}
$storageCabinet = $openStorageFolder['cabinet'] ?? query_value('cabinet');
$storageDrawer = $openStorageFolder['drawer'] ?? query_value('drawer');
$storageHasFilter = $storageFilters !== [];
$visibleStorageFolders = array_values(array_filter($storageFolders, static fn (array $folder): bool => !$storageHasFilter || (int) $folder['matching_count'] > 0));
$storageCabinets = array_values(array_unique(array_column($visibleStorageFolders, 'cabinet')));
natcasesort($storageCabinets);
$storageQuantity = static fn (int $count, string $noun): string => $count . ' ' . $noun . ($count === 1 ? '' : 's');
$storageBackIcon = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" aria-hidden="true"><path d="m14 6-6 6 6 6M8 12h12"/></svg>';
$storageChevron = '<svg class="storage-entry-chevron" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" aria-hidden="true"><path d="m9 6 6 6-6 6"/></svg>';
?>
<?php if (query_value('folder_id') !== ''): ?>
    <div class="folder-contents-heading">
        <div class="storage-heading-main">
        <a class="storage-back" aria-label="Back to folders" title="Back to folders" href="<?= e($storageUrl($openStorageFolder ? ['cabinet' => $storageCabinet] : [])) ?>"><?= $storageBackIcon ?></a>
        <div><h2><?= e($openStorageFolder['folder'] ?? 'Folder not found') ?></h2>
        <?php if ($openStorageFolder): ?><p><?= e(cabinet_label($storageCabinet) . ' / ' . $storageDrawer . ' · ' . ($openStorageFolder['committee_name'] ?: 'Committee not set')) ?></p><?php endif; ?></div>
        </div>
    </div>
    <?php if ($openStorageFolder): ?>
        <?php
        $storagePage = search_documents(query_value('search'), query_value('year'), query_value('status'), query_value('category'), (string) $openStorageFolder['location_id'], max(1, (int) query_value('page', '1')));
        $storageSelection = ['cabinet' => $storageCabinet, 'drawer' => $storageDrawer, 'folder_id' => $openStorageFolder['location_id']];
        ?>
        <?php if ((int) $openStorageFolder['unassigned_count'] > 0): ?><p class="folder-assignment-note">Some existing documents have no committee. Open their edit form to assign one.</p><?php endif; ?>
        <?php if ($storagePage['rows']): ?>
            <div class="record-table-wrap document-list-wrap storage-document-table" tabindex="0" role="region" aria-label="Documents in this folder">
                <table class="record-table document-list-table">
                    <thead><tr><th scope="col">Tracking number</th><th scope="col">Document title</th><th scope="col">Status</th><th scope="col">Recorded</th></tr></thead>
                    <tbody><?php foreach ($storagePage['rows'] as $storageDocument): ?>
                        <tr>
                            <td><?= e($storageDocument['tracking']) ?></td>
                            <td><a class="record-title" href="view.php?<?= e(http_build_query(['id' => $storageDocument['id'], 'from' => 'folder'] + $storageFilters + $storageSelection + ['page' => $storagePage['pagination']['page']])) ?>"><?= e($storageDocument['title']) ?></a>
                            <?php if (!$storageDocument['committee_id']): ?><small class="folder-assignment-note">Committee not set</small><?php endif; ?></td>
                            <td><?= e($storageDocument['status']) ?></td><td><?= e(substr($storageDocument['recorded_at'], 0, 10)) ?></td>
                        </tr>
                    <?php endforeach; ?></tbody>
                </table>
            </div>
            <nav class="record-pagination" aria-label="Folder document pages">
                <p>Showing <?= (int) $storagePage['pagination']['start'] ?>–<?= (int) $storagePage['pagination']['end'] ?> of <?= (int) $storagePage['pagination']['total'] ?> documents</p>
                <div class="record-pagination-controls">
                    <?php if ($storagePage['pagination']['page'] > 1): ?><a class="button button--secondary" href="<?= e($storageUrl($storageSelection + ['page' => $storagePage['pagination']['page'] - 1])) ?>">Previous</a><?php endif; ?>
                    <?php if ($storagePage['pagination']['page'] < $storagePage['pagination']['total_pages']): ?><a class="button button--secondary" href="<?= e($storageUrl($storageSelection + ['page' => $storagePage['pagination']['page'] + 1])) ?>">Next</a><?php endif; ?>
                </div>
            </nav>
        <?php else: ?><div class="list-state"><h3>No documents in this folder match the filters</h3><p>Select this folder when recording a document, or clear the search filters.</p></div><?php endif; ?>
    <?php endif; ?>
<?php elseif ($storageCabinet === ''): ?>
    <div class="folder-contents-heading"><div class="storage-heading-main"><div><h2>Cabinets</h2><p>Choose a cabinet to browse its drawers.</p></div></div></div>
    <div class="storage-directory-grid" aria-label="Storage cabinets">
        <?php foreach ($storageCabinets as $cabinet): ?>
            <?php $cabinetFolders = array_values(array_filter($visibleStorageFolders, static fn (array $folder): bool => $folder['cabinet'] === $cabinet)); ?>
            <a class="storage-directory-item" href="<?= e($storageUrl(['cabinet' => $cabinet])) ?>">
                <svg class="storage-directory-mark" viewBox="0 0 48 48" fill="none" stroke="currentColor" stroke-width="1.5" aria-hidden="true"><rect x="9" y="5" width="30" height="38" rx="2"/><path d="M9 18h30M9 30h30M21 11h6M21 24h6M21 36h6"/></svg>
                <span class="storage-entry-name"><strong><?= e(cabinet_label($cabinet)) ?></strong><span>Open drawers</span></span>
                <span class="storage-entry-metadata"><?= e($storageQuantity(count(array_unique(array_column($cabinetFolders, 'drawer'))), 'drawer') . ' · ' . $storageQuantity(count($cabinetFolders), 'folder')) ?></span>
                <span class="storage-entry-count"><?= e($storageQuantity((int) array_sum(array_column($cabinetFolders, 'document_count')), 'document')) ?></span>
                <?= $storageChevron ?>
            </a>
        <?php endforeach; ?>
    </div>
    <?php if (!$storageCabinets): ?><p class="list-state">No storage folders match your search.</p><?php endif; ?>
<?php else: ?>
    <?php $cabinetStorageFolders = array_values(array_filter($visibleStorageFolders, static fn (array $folder): bool => $folder['cabinet'] === $storageCabinet)); ?>
    <div class="folder-contents-heading">
        <div class="storage-heading-main">
        <a class="storage-back" aria-label="Back to cabinets" title="Back to cabinets" href="<?= e($storageUrl()) ?>"><?= $storageBackIcon ?></a>
        <div><h2><?= e(cabinet_label($storageCabinet)) ?></h2><p>Choose a folder from its drawer to see its documents.</p></div>
        </div>
    </div>
        <div class="storage-drawers">
            <?php $storageDrawers = array_unique(array_column($cabinetStorageFolders, 'drawer')); natcasesort($storageDrawers); ?>
            <?php foreach ($storageDrawers as $drawer): ?>
                <?php $drawerFolders = array_values(array_filter($cabinetStorageFolders, static fn (array $folder): bool => $folder['drawer'] === $drawer)); ?>
                <section class="storage-drawer-section" aria-label="<?= e($drawer) ?>"><h3><?= e($drawer) ?></h3>
                <div class="storage-directory-grid storage-folder-grid">
                <?php foreach ($drawerFolders as $folder): ?>
                    <div class="storage-folder-group">
                        <a class="document-folder storage-folder" href="<?= e($storageUrl(['cabinet' => $storageCabinet, 'drawer' => $drawer, 'folder_id' => $folder['location_id']])) ?>" aria-label="<?= e('Open ' . $drawer . ', ' . $folder['folder'] . ', ' . $storageQuantity((int) $folder['document_count'], 'document')) ?>"><h4><?= e($folder['folder']) ?></h4></a>
                        <div class="storage-folder-context"><span><?= e($folder['committee_name'] ?: 'Committee not set') ?></span><span><?= e($storageQuantity((int) $folder['document_count'], 'document')) ?></span></div>
                    </div>
                <?php endforeach; ?>
                </div></section>
            <?php endforeach; ?>
        </div>
<?php endif; ?>
