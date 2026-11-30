<div class="modal-field">
    <label for="<?= e($folderFieldId) ?>">Original paper folder <b>*</b></label>
    <select id="<?= e($folderFieldId) ?>" name="location_id" required
            aria-describedby="<?= e($folderFieldId) ?>-hint<?= isset($formErrors['location_id']) ? ' ' . e($folderFieldId) . '-error' : '' ?>"<?= isset($formErrors['location_id']) ? ' aria-invalid="true"' : '' ?>>
        <option value="">Choose a folder</option>
        <?php foreach ($storageLocations as $location): ?>
            <?php
            $selectedFolder = $formValues['location_id'] === (string) $location['location_id'];
            ?>
            <option value="<?= e($location['location_id']) ?>"<?= $selectedFolder ? ' selected' : '' ?>><?= e(storage_location_code($location['cabinet'], $location['drawer'], $location['folder'])) ?></option>
        <?php endforeach; ?>
    </select>
    <small id="<?= e($folderFieldId) ?>-hint" class="modal-field__hint">Choose the folder holding the original paper copy.</small>
    <?php if (isset($formErrors['location_id'])): ?>
        <small id="<?= e($folderFieldId) ?>-error"><?= e($formErrors['location_id']) ?></small>
    <?php endif; ?>
</div>
