<label class="modal-field">
    <span>Responsible committee (Optional)</span>
    <input name="committee_name" type="text" maxlength="100" value="<?= e($formValues['committee_name'] ?? '') ?>">
    <?php if (isset($formErrors['committee_name'])): ?><small><?= e($formErrors['committee_name']) ?></small><?php endif; ?>
</label>
<div class="modal-field">
    <label for="<?= e($folderFieldId) ?>">Original paper folder <b>*</b></label>
    <select id="<?= e($folderFieldId) ?>" class="<?= $folderFieldId !== 'edit-location_id' ? 'folder-location-select' : '' ?>" name="location_id" required>
        <option value="">Choose folder</option>
        <?php $previousGroup = null; foreach ($storageLocations as $location): ?>
            <?php if ($folderFieldId !== 'edit-location_id'):
                $group = cabinet_label($location['cabinet']);
                if ($group !== $previousGroup) {
                    if ($previousGroup !== null) echo '</optgroup>';
                    echo '<optgroup label="' . e($group) . '">';
                    $previousGroup = $group;
                }
                $spaces = max(0, 10 - (int) $location['document_count']);
                $folderName = preg_replace_callback('/^Folder\s+0*(\d+)$/i', static fn (array $m): string => 'Folder ' . (int) $m[1], $location['folder']);
                $optionLabel = $location['drawer'] . ' | ' . $folderName . ' — ' . ($spaces ? $spaces . ($spaces === 1 ? ' slot available' : ' slots available') : 'Full');
            else:
                $spaces = 1;
                $optionLabel = storage_location_code($location['cabinet'], $location['drawer'], $location['folder']);
            endif; ?>
            <option value="<?= e($location['location_id']) ?>"<?= ($formValues['location_id'] ?? '') === (string) $location['location_id'] ? ' selected' : '' ?><?= $spaces === 0 ? ' disabled' : '' ?>><?= e($optionLabel) ?></option>
        <?php endforeach; ?>
        <?php if ($previousGroup !== null): ?></optgroup><?php endif; ?>
    </select>
    <?php if ($folderFieldId !== 'edit-location_id'): ?>
        <?php foreach ($storageLocations as $location): if (($formValues['location_id'] ?? '') !== (string) $location['location_id']) continue; ?>
            <small><?= e(cabinet_label($location['cabinet']) . ' → ' . $location['drawer'] . ' → ' . $location['folder']) ?></small>
        <?php endforeach; ?>
    <?php endif; ?>
    <?php if (isset($formErrors['location_id'])): ?><small><?= e($formErrors['location_id']) ?></small><?php endif; ?>
</div>
