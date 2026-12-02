-- Storage rules for the existing six-table database.
-- Keep the current documents, accounts, locations, and processing history.
-- Run this file using database/update-storage.php for an existing installation.

DROP PROCEDURE IF EXISTS sp_check_storage_limits;
DELIMITER $$
CREATE PROCEDURE sp_check_storage_limits()
BEGIN
    DECLARE v_location_id INT UNSIGNED DEFAULT NULL;
    DECLARE v_message VARCHAR(128);

    IF EXISTS (
        SELECT 1 FROM Storage_Locations
        WHERE BINARY drawer NOT IN ('Drawer 1', 'Drawer 2', 'Drawer 3')
           OR BINARY folder NOT REGEXP '^Folder 00[1-9]$|^Folder 010$'
           OR CHAR_LENGTH(TRIM(cabinet)) = 0
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT =
            'Storage update stopped. Use Drawer 1 to Drawer 3 and Folder 001 to Folder 010. Existing rows were not changed.';
    END IF;

    SELECT MIN(full_folder.location_id) INTO v_location_id
    FROM (
        SELECT location_id FROM Documents GROUP BY location_id HAVING COUNT(*) > 10
    ) AS full_folder;
    IF v_location_id IS NOT NULL THEN
        SET v_message = CONCAT('Storage update stopped. Location ID ', v_location_id,
            ' has more than 10 documents. Move the extra documents first.');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
    END IF;

    SELECT MIN(mixed_folder.location_id) INTO v_location_id
    FROM (
        SELECT location_id FROM Documents GROUP BY location_id
        HAVING COUNT(DISTINCT committee_id) + MAX(committee_id IS NULL) > 1
    ) AS mixed_folder;
    IF v_location_id IS NOT NULL THEN
        SET v_message = CONCAT('Storage update stopped. Location ID ', v_location_id,
            ' mixes committees or assigned/unassigned documents. Fix its committee assignments first.');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
    END IF;
END$$
DELIMITER ;

-- Check the existing records before adding locations or replacing any storage rules.
CALL sp_check_storage_limits();
DROP PROCEDURE sp_check_storage_limits;

-- Complete the three drawers without replacing any existing location IDs.
INSERT INTO Storage_Locations (cabinet, drawer, folder)
SELECT cabinets.cabinet, drawers.drawer, 'Folder 001'
FROM (SELECT DISTINCT cabinet FROM Storage_Locations) AS cabinets
CROSS JOIN (
    SELECT 'Drawer 1' AS drawer UNION ALL SELECT 'Drawer 2' UNION ALL SELECT 'Drawer 3'
) AS drawers
WHERE NOT EXISTS (
    SELECT 1 FROM Storage_Locations existing
    WHERE existing.cabinet = cabinets.cabinet AND existing.drawer = drawers.drawer
);

DROP TRIGGER IF EXISTS trg_documents_storage_before_insert;
DROP TRIGGER IF EXISTS trg_documents_storage_before_update;
DROP TRIGGER IF EXISTS trg_storage_before_insert;
DROP TRIGGER IF EXISTS trg_storage_before_update;
DROP TRIGGER IF EXISTS trg_storage_before_delete;
DROP PROCEDURE IF EXISTS sp_validate_folder_storage;

DELIMITER $$
CREATE PROCEDURE sp_validate_folder_storage(
    IN p_location_id INT UNSIGNED,
    IN p_committee_id INT UNSIGNED,
    IN p_document_id INT UNSIGNED
)
BEGIN
    DECLARE v_location_id INT UNSIGNED DEFAULT NULL;
    DECLARE v_document_count INT DEFAULT 0;
    DECLARE v_conflict_count INT DEFAULT 0;

    -- All assignments to the same folder wait for this row lock.
    SELECT location_id INTO v_location_id FROM Storage_Locations
    WHERE location_id = p_location_id FOR UPDATE;
    IF v_location_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose an existing paper folder.';
    END IF;

    -- A shared locking read sees committed contents even in an older transaction snapshot.
    SELECT COUNT(*), COALESCE(SUM(NOT (committee_id <=> p_committee_id)), 0)
      INTO v_document_count, v_conflict_count
    FROM Documents
    WHERE location_id = p_location_id AND document_id <> p_document_id
    LOCK IN SHARE MODE;

    IF v_document_count >= 10 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This folder already contains 10 documents. Choose another folder.';
    END IF;
    IF v_conflict_count > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Documents in one folder must belong to the same committee. Choose another folder.';
    END IF;
END$$

CREATE TRIGGER trg_documents_storage_before_insert
BEFORE INSERT ON Documents FOR EACH ROW
BEGIN
    CALL sp_validate_folder_storage(NEW.location_id, NEW.committee_id, 0);
END$$

CREATE TRIGGER trg_documents_storage_before_update
BEFORE UPDATE ON Documents FOR EACH ROW
BEGIN
    IF NEW.location_id <> OLD.location_id OR NOT (NEW.committee_id <=> OLD.committee_id) THEN
        CALL sp_validate_folder_storage(NEW.location_id, NEW.committee_id, OLD.document_id);
    END IF;
END$$

CREATE TRIGGER trg_storage_before_insert
BEFORE INSERT ON Storage_Locations FOR EACH ROW
BEGIN
    IF BINARY NEW.drawer NOT IN ('Drawer 1', 'Drawer 2', 'Drawer 3') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Each cabinet has exactly three drawers: Drawer 1, Drawer 2, and Drawer 3.';
    END IF;
    IF BINARY NEW.folder NOT REGEXP '^Folder 00[1-9]$|^Folder 010$' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Each drawer supports Folder 001 to Folder 010 only.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Storage_Locations WHERE cabinet = NEW.cabinet) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Choose an existing configured cabinet.';
    END IF;
    -- The unique cabinet/drawer/folder key prevents duplicate numbered folders.
END$$

CREATE TRIGGER trg_storage_before_update
BEFORE UPDATE ON Storage_Locations FOR EACH ROW
BEGIN
    IF NEW.location_id <> OLD.location_id
       OR BINARY NEW.cabinet <> BINARY OLD.cabinet
       OR BINARY NEW.drawer <> BINARY OLD.drawer
       OR BINARY NEW.folder <> BINARY OLD.folder THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Storage paths are fixed. Move the document to another existing folder instead.';
    END IF;
END$$

CREATE TRIGGER trg_storage_before_delete
BEFORE DELETE ON Storage_Locations FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Configured storage locations cannot be deleted. Each cabinet must keep its three drawers.';
END$$
DELIMITER ;
