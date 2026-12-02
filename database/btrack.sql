-- B-TRACK database based on Weeks 1 and 2 of our paper.
-- Barangay info is only a website feature, so it is not included here.
-- This file adds one starter account and one example document for each committee.
-- Each example document also gets its starting status and folder history.
-- Each cabinet has three drawers. Each drawer has up to ten folders.
-- Each folder holds up to ten documents from the same committee.

CREATE DATABASE IF NOT EXISTS btrack
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_general_ci;
USE btrack;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE IF NOT EXISTS Committees (
    committee_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    committee_name VARCHAR(100) NOT NULL,
    PRIMARY KEY (committee_id),
    UNIQUE KEY uq_committees_name (committee_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS Users (
    user_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    username VARCHAR(50) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    status ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active',
    PRIMARY KEY (user_id),
    UNIQUE KEY uq_users_username (username),
    CONSTRAINT chk_users_full_name CHECK (CHAR_LENGTH(TRIM(full_name)) > 0),
    CONSTRAINT chk_users_username CHECK (CHAR_LENGTH(TRIM(username)) > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS Document_Types (
    type_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    type_name VARCHAR(60) NOT NULL,
    is_financial TINYINT(1) NOT NULL DEFAULT 0,
    PRIMARY KEY (type_id),
    UNIQUE KEY uq_document_types_name (type_name),
    CONSTRAINT chk_document_types_financial CHECK (is_financial IN (0, 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS Storage_Locations (
    location_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    cabinet VARCHAR(30) NOT NULL,
    drawer VARCHAR(30) NOT NULL,
    folder VARCHAR(30) NOT NULL,
    PRIMARY KEY (location_id),
    UNIQUE KEY uq_storage_location (cabinet, drawer, folder),
    CONSTRAINT chk_storage_cabinet CHECK (CHAR_LENGTH(TRIM(cabinet)) > 0),
    CONSTRAINT chk_storage_drawer CHECK (CHAR_LENGTH(TRIM(drawer)) > 0),
    CONSTRAINT chk_storage_folder CHECK (CHAR_LENGTH(TRIM(folder)) > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS Documents (
    document_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    tracking_number VARCHAR(30) NOT NULL,
    title VARCHAR(150) NOT NULL,
    type_id INT UNSIGNED NOT NULL,
    committee_id INT UNSIGNED NULL,
    direction ENUM('Incoming', 'Outgoing') NOT NULL,
    sender_recipient VARCHAR(100) NOT NULL,
    date_received DATE NOT NULL,
    status ENUM('Pending', 'In Process', 'Completed') NOT NULL DEFAULT 'Pending',
    location_id INT UNSIGNED NOT NULL,
    recorded_by INT UNSIGNED NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (document_id),
    UNIQUE KEY uq_documents_tracking_number (tracking_number),
    KEY ix_documents_date_received (date_received),
    KEY ix_documents_status (status),
    KEY ix_documents_type_status (type_id, status),
    KEY ix_documents_committee (committee_id),
    KEY ix_documents_location (location_id),
    KEY ix_documents_recorded_by (recorded_by),
    CONSTRAINT fk_documents_type
        FOREIGN KEY (type_id) REFERENCES Document_Types (type_id),
    CONSTRAINT fk_documents_committee
        FOREIGN KEY (committee_id) REFERENCES Committees (committee_id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_documents_location
        FOREIGN KEY (location_id) REFERENCES Storage_Locations (location_id),
    CONSTRAINT fk_documents_recorded_by
        FOREIGN KEY (recorded_by) REFERENCES Users (user_id),
    CONSTRAINT chk_documents_tracking_format
        CHECK (tracking_number REGEXP '^DOC-[0-9]{4}-[0-9]{3}$'),
    CONSTRAINT chk_documents_title CHECK (CHAR_LENGTH(TRIM(title)) > 0),
    CONSTRAINT chk_documents_sender CHECK (CHAR_LENGTH(TRIM(sender_recipient)) > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

CREATE TABLE IF NOT EXISTS Processing_History (
    history_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    document_id INT UNSIGNED NOT NULL,
    handled_by INT UNSIGNED NOT NULL,
    action_type ENUM('Status Change', 'Location Change') NOT NULL,
    old_status ENUM('Pending', 'In Process', 'Completed') NULL,
    new_status ENUM('Pending', 'In Process', 'Completed') NULL,
    old_location_id INT UNSIGNED NULL,
    new_location_id INT UNSIGNED NULL,
    action_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    remarks VARCHAR(255) NULL,
    PRIMARY KEY (history_id),
    KEY ix_history_document_date (document_id, action_date),
    KEY ix_history_handled_by (handled_by),
    KEY ix_history_old_location (old_location_id),
    KEY ix_history_new_location (new_location_id),
    CONSTRAINT fk_history_document
        FOREIGN KEY (document_id) REFERENCES Documents (document_id),
    CONSTRAINT fk_history_handled_by
        FOREIGN KEY (handled_by) REFERENCES Users (user_id),
    CONSTRAINT fk_history_old_location
        FOREIGN KEY (old_location_id) REFERENCES Storage_Locations (location_id),
    CONSTRAINT fk_history_new_location
        FOREIGN KEY (new_location_id) REFERENCES Storage_Locations (location_id),
    CONSTRAINT chk_history_action_fields CHECK (
        (action_type = 'Status Change'
            AND new_status IS NOT NULL
            AND old_location_id IS NULL AND new_location_id IS NULL)
        OR
        (action_type = 'Location Change'
            AND new_location_id IS NOT NULL
            AND old_status IS NULL AND new_status IS NULL)
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- These are the document categories used by the website.
-- Keep the IDs the same so each category stays in the right cabinet.
INSERT INTO Document_Types (type_id, type_name, is_financial) VALUES
    (401, 'Finance', 1),
    (402, 'Resolutions', 0),
    (403, 'Requests & Endorsements', 0),
    (404, 'Notices & Communications', 0),
    (405, 'Administrative Records', 0)
ON DUPLICATE KEY UPDATE
    is_financial = VALUES(is_financial);

-- These are the committees used for the example documents below.
INSERT INTO Committees (committee_id, committee_name) VALUES
    (201, 'Finance'),
    (202, 'Health and Sanitation'),
    (203, 'Infrastructure'),
    (204, 'Peace and Order')
ON DUPLICATE KEY UPDATE
    committee_name = VALUES(committee_name);

-- Starter secretary account. The password is saved as a hash, not plain text.
INSERT INTO Users (full_name, username, password_hash, status) VALUES
    ('Group 8 Secretary', 'group8', '$2y$12$ekT14gkIisl6ht.PUNXgtOVqmDv0bTYxTQSb775kcjLlWF77oVgjG', 'Active')
ON DUPLICATE KEY UPDATE
    full_name = VALUES(full_name),
    password_hash = VALUES(password_hash),
    status = VALUES(status);

-- Add three starter drawers for each cabinet, with one folder in each drawer.
-- Keep the cabinet and drawer hierarchy ready for the List view explorer.
INSERT INTO Storage_Locations (location_id, cabinet, drawer, folder) VALUES
    (501, 'Cabinet 01', 'Drawer 1', 'Folder 001'),
    (502, 'Cabinet 02', 'Drawer 1', 'Folder 001'),
    (503, 'Cabinet 03', 'Drawer 1', 'Folder 001'),
    (504, 'Cabinet 04', 'Drawer 1', 'Folder 001'),
    (505, 'Cabinet 05', 'Drawer 1', 'Folder 001')
ON DUPLICATE KEY UPDATE
    folder = VALUES(folder);

-- Add one starter folder to each cabinet's second and third drawer.
-- Let MySQL assign these IDs so this file also works on an existing database.
INSERT INTO Storage_Locations (cabinet, drawer, folder) VALUES
    ('Cabinet 01', 'Drawer 2', 'Folder 001'),
    ('Cabinet 01', 'Drawer 3', 'Folder 001'),
    ('Cabinet 02', 'Drawer 2', 'Folder 001'),
    ('Cabinet 02', 'Drawer 3', 'Folder 001'),
    ('Cabinet 03', 'Drawer 2', 'Folder 001'),
    ('Cabinet 03', 'Drawer 3', 'Folder 001'),
    ('Cabinet 04', 'Drawer 2', 'Folder 001'),
    ('Cabinet 04', 'Drawer 3', 'Folder 001'),
    ('Cabinet 05', 'Drawer 2', 'Folder 001'),
    ('Cabinet 05', 'Drawer 3', 'Folder 001')
ON DUPLICATE KEY UPDATE
    folder = VALUES(folder);

-- One example document for each committee. These use the existing categories
-- and the first folder in the matching cabinet.
INSERT INTO Documents (
    tracking_number, title, type_id, committee_id, direction,
    sender_recipient, date_received, status, location_id, recorded_by
)
SELECT 'DOC-2026-001', 'October 2026 Collections and Disbursements Report',
       t.type_id, c.committee_id, 'Outgoing', 'Municipal Treasurer''s Office',
       '2026-11-05', 'Pending', l.location_id, u.user_id
  FROM Document_Types t
  JOIN Committees c ON c.committee_name = 'Finance'
  JOIN Storage_Locations l ON l.cabinet = 'Cabinet 01' AND l.drawer = 'Drawer 1' AND l.folder = 'Folder 001'
  JOIN Users u ON u.username = 'group8'
 WHERE t.type_name = 'Finance'
ON DUPLICATE KEY UPDATE
    title = VALUES(title), type_id = VALUES(type_id), committee_id = VALUES(committee_id),
    direction = VALUES(direction), sender_recipient = VALUES(sender_recipient),
    date_received = VALUES(date_received), location_id = VALUES(location_id), recorded_by = VALUES(recorded_by);

INSERT INTO Documents (
    tracking_number, title, type_id, committee_id, direction,
    sender_recipient, date_received, status, location_id, recorded_by
)
SELECT 'DOC-2026-002', 'Request for Barangay Health Mission Support',
       t.type_id, c.committee_id, 'Incoming', 'Santo Domingo Rural Health Unit',
       '2026-11-10', 'Pending', l.location_id, u.user_id
  FROM Document_Types t
  JOIN Committees c ON c.committee_name = 'Health and Sanitation'
  JOIN Storage_Locations l ON l.cabinet = 'Cabinet 03' AND l.drawer = 'Drawer 1' AND l.folder = 'Folder 001'
  JOIN Users u ON u.username = 'group8'
 WHERE t.type_name = 'Requests & Endorsements'
ON DUPLICATE KEY UPDATE
    title = VALUES(title), type_id = VALUES(type_id), committee_id = VALUES(committee_id),
    direction = VALUES(direction), sender_recipient = VALUES(sender_recipient),
    date_received = VALUES(date_received), location_id = VALUES(location_id), recorded_by = VALUES(recorded_by);

INSERT INTO Documents (
    tracking_number, title, type_id, committee_id, direction,
    sender_recipient, date_received, status, location_id, recorded_by
)
SELECT 'DOC-2026-003', 'Resolution on Barangay Road and Drainage Improvements',
       t.type_id, c.committee_id, 'Outgoing', 'Sangguniang Barangay',
       '2026-11-15', 'Pending', l.location_id, u.user_id
  FROM Document_Types t
  JOIN Committees c ON c.committee_name = 'Infrastructure'
  JOIN Storage_Locations l ON l.cabinet = 'Cabinet 02' AND l.drawer = 'Drawer 1' AND l.folder = 'Folder 001'
  JOIN Users u ON u.username = 'group8'
 WHERE t.type_name = 'Resolutions'
ON DUPLICATE KEY UPDATE
    title = VALUES(title), type_id = VALUES(type_id), committee_id = VALUES(committee_id),
    direction = VALUES(direction), sender_recipient = VALUES(sender_recipient),
    date_received = VALUES(date_received), location_id = VALUES(location_id), recorded_by = VALUES(recorded_by);

INSERT INTO Documents (
    tracking_number, title, type_id, committee_id, direction,
    sender_recipient, date_received, status, location_id, recorded_by
)
SELECT 'DOC-2026-004', 'Notice of Barangay Peace and Order Committee Meeting',
       t.type_id, c.committee_id, 'Outgoing', 'Peace and Order Committee Members',
       '2026-11-20', 'Pending', l.location_id, u.user_id
  FROM Document_Types t
  JOIN Committees c ON c.committee_name = 'Peace and Order'
  JOIN Storage_Locations l ON l.cabinet = 'Cabinet 04' AND l.drawer = 'Drawer 1' AND l.folder = 'Folder 001'
  JOIN Users u ON u.username = 'group8'
 WHERE t.type_name = 'Notices & Communications'
ON DUPLICATE KEY UPDATE
    title = VALUES(title), type_id = VALUES(type_id), committee_id = VALUES(committee_id),
    direction = VALUES(direction), sender_recipient = VALUES(sender_recipient),
    date_received = VALUES(date_received), location_id = VALUES(location_id), recorded_by = VALUES(recorded_by);

-- Remove the old triggers first so this SQL file can be imported again safely.
DROP TRIGGER IF EXISTS trg_documents_before_insert;
DROP TRIGGER IF EXISTS trg_documents_after_insert;
DROP TRIGGER IF EXISTS trg_documents_before_update;
DROP TRIGGER IF EXISTS trg_documents_after_update;
DROP TRIGGER IF EXISTS trg_documents_before_delete;
DROP TRIGGER IF EXISTS trg_history_before_update;
DROP TRIGGER IF EXISTS trg_history_before_delete;
DROP TRIGGER IF EXISTS trg_users_before_delete;

DELIMITER $$

CREATE OR REPLACE VIEW vw_document_tracking AS
SELECT
    d.document_id,
    d.tracking_number,
    d.title,
    t.type_name,
    t.is_financial,
    d.direction,
    c.committee_name,
    d.sender_recipient,
    d.date_received,
    d.status,
    CONCAT(l.cabinet, ', ', l.drawer, ', ', l.folder) AS storage_location,
    u.full_name AS recorded_by,
    (SELECT MAX(h.action_date)
       FROM Processing_History h
      WHERE h.document_id = d.document_id) AS last_action,
    CASE WHEN d.status = 'Completed' THEN NULL
         ELSE DATEDIFF(CURDATE(), d.date_received)
    END AS days_open
FROM Documents d
JOIN Document_Types t ON t.type_id = d.type_id
LEFT JOIN Committees c ON c.committee_id = d.committee_id
JOIN Storage_Locations l ON l.location_id = d.location_id
JOIN Users u ON u.user_id = d.recorded_by$$

CREATE OR REPLACE PROCEDURE sp_add_document(
    IN p_user_id INT UNSIGNED,
    IN p_title VARCHAR(150),
    IN p_type_id INT UNSIGNED,
    IN p_committee_id INT UNSIGNED,
    IN p_direction VARCHAR(20),
    IN p_sender_recipient VARCHAR(100),
    IN p_date_received DATE,
    IN p_location_id INT UNSIGNED
)
BEGIN
    DECLARE v_user_status VARCHAR(10) DEFAULT NULL;
    DECLARE v_sequence INT UNSIGNED DEFAULT 0;
    DECLARE v_tracking VARCHAR(30);
    DECLARE v_lock_name VARCHAR(64);
    DECLARE v_lock_result INT DEFAULT 0;
    DECLARE v_created_at DATETIME;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_lock_result = 1 THEN
            DO RELEASE_LOCK(v_lock_name);
        END IF;
        RESIGNAL;
    END;

    SELECT status INTO v_user_status
      FROM Users WHERE user_id = p_user_id;
    IF v_user_status IS NULL OR v_user_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only an active secretary account can record documents.';
    END IF;
    IF p_date_received IS NULL OR p_date_received > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Date received cannot be a future date.';
    END IF;
    IF p_title IS NULL OR CHAR_LENGTH(TRIM(p_title)) = 0
       OR p_sender_recipient IS NULL OR CHAR_LENGTH(TRIM(p_sender_recipient)) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Title and sender or recipient are required.';
    END IF;

    SET v_lock_name = CONCAT('btrack-tracking-', DATABASE());
    SELECT GET_LOCK(v_lock_name, 10) INTO v_lock_result;
    IF COALESCE(v_lock_result, 0) <> 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Could not reserve a tracking number. Try again.';
    END IF;

    SET v_created_at = NOW();
    SELECT COALESCE(MAX(CAST(SUBSTRING_INDEX(tracking_number, '-', -1) AS UNSIGNED)), 0)
      INTO v_sequence
      FROM Documents
     WHERE tracking_number LIKE CONCAT('DOC-', YEAR(v_created_at), '-%');
    IF v_sequence >= 999 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'The yearly tracking number limit has been reached.';
    END IF;

    SET v_tracking = CONCAT('DOC-', YEAR(v_created_at), '-', LPAD(v_sequence + 1, 3, '0'));
    INSERT INTO Documents (
        tracking_number, title, type_id, committee_id, direction,
        sender_recipient, date_received, status, location_id, recorded_by, created_at
    ) VALUES (
        v_tracking, TRIM(p_title), p_type_id, p_committee_id, p_direction,
        TRIM(p_sender_recipient), p_date_received, 'Pending', p_location_id, p_user_id, v_created_at
    );

    DO RELEASE_LOCK(v_lock_name);
    SET v_lock_result = 0;
    SELECT document_id, tracking_number, status
      FROM Documents WHERE tracking_number = v_tracking;
END$$

CREATE OR REPLACE PROCEDURE sp_update_document_status(
    IN p_document_id INT UNSIGNED,
    IN p_new_status VARCHAR(30),
    IN p_user_id INT UNSIGNED,
    IN p_remarks VARCHAR(255)
)
BEGIN
    DECLARE v_user_status VARCHAR(10) DEFAULT NULL;
    DECLARE v_current_status VARCHAR(30) DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET @current_user_id = NULL;
        SET @action_remarks = NULL;
        RESIGNAL;
    END;

    SELECT status INTO v_user_status FROM Users WHERE user_id = p_user_id;
    SELECT status INTO v_current_status FROM Documents WHERE document_id = p_document_id;
    IF v_current_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Document not found.';
    ELSEIF v_user_status IS NULL OR v_user_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only an active secretary account can update documents.';
    ELSEIF v_current_status = p_new_status THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Document already has that status.';
    END IF;

    SET @current_user_id = p_user_id;
    SET @action_remarks = p_remarks;
    UPDATE Documents SET status = p_new_status WHERE document_id = p_document_id;
    SET @current_user_id = NULL;
    SET @action_remarks = NULL;
    SELECT document_id, tracking_number, status
      FROM Documents WHERE document_id = p_document_id;
END$$

CREATE TRIGGER trg_documents_before_insert
BEFORE INSERT ON Documents
FOR EACH ROW
BEGIN
    IF NEW.date_received > CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Date received cannot be a future date.';
    END IF;
    IF NEW.status <> 'Pending' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A new document must start as Pending.';
    END IF;
END$$

CREATE TRIGGER trg_documents_after_insert
AFTER INSERT ON Documents
FOR EACH ROW
BEGIN
    INSERT INTO Processing_History (
        document_id, handled_by, action_type, old_status, new_status, remarks
    ) VALUES (
        NEW.document_id, NEW.recorded_by, 'Status Change', NULL, NEW.status, 'Document recorded'
    );
    INSERT INTO Processing_History (
        document_id, handled_by, action_type, old_location_id, new_location_id, remarks
    ) VALUES (
        NEW.document_id, NEW.recorded_by, 'Location Change', NULL, NEW.location_id, 'Initial storage location'
    );
END$$

CREATE TRIGGER trg_documents_before_update
BEFORE UPDATE ON Documents
FOR EACH ROW
BEGIN
    IF NEW.date_received > CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Date received cannot be a future date.';
    END IF;
    IF NEW.tracking_number <> OLD.tracking_number THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tracking number cannot be changed.';
    END IF;
    IF NEW.status <> OLD.status AND NOT (
        (OLD.status = 'Pending' AND NEW.status = 'In Process')
        OR (OLD.status = 'In Process' AND NEW.status = 'Completed')
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status must progress Pending, In Process, Completed.';
    END IF;
END$$

CREATE TRIGGER trg_documents_after_update
AFTER UPDATE ON Documents
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO Processing_History (
            document_id, handled_by, action_type, old_status, new_status, remarks
        ) VALUES (
            NEW.document_id, COALESCE(@current_user_id, NEW.recorded_by),
            'Status Change', OLD.status, NEW.status, COALESCE(@action_remarks, 'Status updated')
        );
    END IF;
    IF OLD.location_id <> NEW.location_id THEN
        INSERT INTO Processing_History (
            document_id, handled_by, action_type, old_location_id, new_location_id, remarks
        ) VALUES (
            NEW.document_id, COALESCE(@current_user_id, NEW.recorded_by),
            'Location Change', OLD.location_id, NEW.location_id, COALESCE(@action_remarks, 'Location updated')
        );
    END IF;
END$$

CREATE TRIGGER trg_documents_before_delete
BEFORE DELETE ON Documents
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Document records cannot be deleted.';
END$$

CREATE TRIGGER trg_history_before_update
BEFORE UPDATE ON Processing_History
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Processing history entries are immutable.';
END$$

CREATE TRIGGER trg_history_before_delete
BEFORE DELETE ON Processing_History
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Processing history entries cannot be deleted.';
END$$

CREATE TRIGGER trg_users_before_delete
BEFORE DELETE ON Users
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM Documents WHERE recorded_by = OLD.user_id)
       OR EXISTS (SELECT 1 FROM Processing_History WHERE handled_by = OLD.user_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'This account has recorded activity. Set it to Inactive instead.';
    END IF;
END$$

DELIMITER ;

-- Add the starting status and folder history for the example documents.
INSERT INTO Processing_History (
    document_id, handled_by, action_type, old_status, new_status, remarks
)
SELECT d.document_id, d.recorded_by, 'Status Change', NULL, d.status, 'Document recorded'
  FROM Documents d
 WHERE d.tracking_number IN ('DOC-2026-001', 'DOC-2026-002', 'DOC-2026-003', 'DOC-2026-004')
   AND NOT EXISTS (
       SELECT 1 FROM Processing_History h
        WHERE h.document_id = d.document_id
          AND h.action_type = 'Status Change'
          AND h.old_status IS NULL AND h.new_status = d.status
   );

INSERT INTO Processing_History (
    document_id, handled_by, action_type, old_location_id, new_location_id, remarks
)
SELECT d.document_id, d.recorded_by, 'Location Change', NULL, d.location_id, 'Initial storage location'
  FROM Documents d
 WHERE d.tracking_number IN ('DOC-2026-001', 'DOC-2026-002', 'DOC-2026-003', 'DOC-2026-004')
   AND NOT EXISTS (
       SELECT 1 FROM Processing_History h
        WHERE h.document_id = d.document_id
          AND h.action_type = 'Location Change'
          AND h.old_location_id IS NULL AND h.new_location_id = d.location_id
   );

-- Apply the same storage rules used by the existing-database update.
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
