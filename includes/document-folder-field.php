<label class="modal-field">
    <span>Responsible committee (Optional)</span>
    <input name="committee_name" type="text" maxlength="100" list="committee-suggestions" data-folder-committee value="<?= e($formValues['committee_name'] ?? '') ?>">
    <datalist id="committee-suggestions"><?php foreach ($committees as $committee): ?><option value="<?= e(committee_label($committee['committee_name'])) ?>" data-id="<?= e($committee['committee_id']) ?>" data-raw-name="<?= e($committee['committee_name']) ?>"><?php endforeach; ?></datalist>
    <small class="modal-field__hint">Leave blank if no committee is assigned.</small>
    <?php if (isset($formErrors['committee_name'])): ?><small><?= e($formErrors['committee_name']) ?></small><?php endif; ?>
</label>
<div class="modal-field">
    <label for="<?= e($folderFieldId) ?>">Original paper folder <b>*</b></label>
    <select id="<?= e($folderFieldId) ?>" class="<?= $folderFieldId !== 'edit-location_id' ? 'folder-location-select' : '' ?>" name="location_id" data-committee-folder required>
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
            <?php $isCurrent = isset($document) && $document && (string) ($document['location_id'] ?? '') === (string) $location['location_id'];
                $otherCount = (int) $location['document_count'] - ($isCurrent ? 1 : 0);
                $otherAssigned = (int) $location['assigned_count'] - ($isCurrent && !empty($document['committee_id']) ? 1 : 0);
                $otherUnassigned = (int) $location['unassigned_count'] - ($isCurrent && empty($document['committee_id']) ? 1 : 0); ?>
            <option value="<?= e($location['location_id']) ?>" data-count="<?= $otherCount ?>" data-assigned="<?= $otherAssigned ?>" data-unassigned="<?= $otherUnassigned ?>" data-committee-id="<?= e($location['committee_id'] ?? '') ?>"<?= ($formValues['location_id'] ?? '') === (string) $location['location_id'] ? ' selected' : '' ?>><?= e($optionLabel) ?></option>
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
