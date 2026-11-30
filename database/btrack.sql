/*M!999999\- enable the sandbox mode */ 
-- MariaDB dump 10.19  Distrib 10.11.19-MariaDB, for Win64 (AMD64)
--
-- Host: 127.0.0.1    Database: btrack
-- ------------------------------------------------------
-- Server version	10.11.19-MariaDB

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Table structure for table `barangay_profile`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `barangay_profile` (
  `profile_id` tinyint(3) unsigned NOT NULL DEFAULT 1,
  `barangay_name` varchar(150) NOT NULL,
  `location` varchar(180) NOT NULL,
  `office_address` varchar(255) NOT NULL,
  `contact_number` varchar(40) NOT NULL,
  `updated_by` int(11) DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`profile_id`),
  KEY `updated_by` (`updated_by`),
  CONSTRAINT `barangay_profile_ibfk_1` FOREIGN KEY (`updated_by`) REFERENCES `users` (`user_id`) ON DELETE SET NULL,
  CONSTRAINT `chk_single_barangay_profile` CHECK (`profile_id` = 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `barangay_profile`
--

LOCK TABLES `barangay_profile` WRITE;
/*!40000 ALTER TABLE `barangay_profile` DISABLE KEYS */;
INSERT INTO `barangay_profile` VALUES
(1,'BARANGAY RIZAL','Casiguran, Sorsogon, Philippines','Barangay Rizal, Casiguran, Sorsogon, Philippines','91092019820820',305,'2026-11-29 18:48:39');
/*!40000 ALTER TABLE `barangay_profile` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `committees`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `committees` (
  `committee_id` int(11) NOT NULL AUTO_INCREMENT,
  `committee_name` varchar(100) NOT NULL,
  PRIMARY KEY (`committee_id`),
  UNIQUE KEY `committee_name` (`committee_name`)
) ENGINE=InnoDB AUTO_INCREMENT=205 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `committees`
--

LOCK TABLES `committees` WRITE;
/*!40000 ALTER TABLE `committees` DISABLE KEYS */;
INSERT INTO `committees` VALUES
(201,'Finance'),
(203,'Health and Sanitation'),
(204,'Infrastructure'),
(202,'Peace and Order');
/*!40000 ALTER TABLE `committees` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `document_types`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `document_types` (
  `type_id` int(11) NOT NULL AUTO_INCREMENT,
  `type_name` varchar(60) NOT NULL,
  `is_financial` tinyint(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (`type_id`),
  UNIQUE KEY `type_name` (`type_name`)
) ENGINE=InnoDB AUTO_INCREMENT=406 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `document_types`
--

LOCK TABLES `document_types` WRITE;
/*!40000 ALTER TABLE `document_types` DISABLE KEYS */;
INSERT INTO `document_types` VALUES
(401,'Finance',1),
(402,'Resolutions',0),
(403,'Requests & Endorsements',0),
(404,'Notices & Communications',0),
(405,'Administrative Records',0);
/*!40000 ALTER TABLE `document_types` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `documents`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `documents` (
  `document_id` int(11) NOT NULL AUTO_INCREMENT,
  `tracking_number` varchar(30) NOT NULL,
  `title` varchar(150) NOT NULL,
  `type_id` int(11) NOT NULL,
  `committee_id` int(11) DEFAULT NULL,
  `direction` varchar(20) NOT NULL,
  `sender_recipient` varchar(100) NOT NULL,
  `date_received` date NOT NULL,
  `status` varchar(30) NOT NULL DEFAULT 'Pending',
  `location_id` int(11) NOT NULL,
  `recorded_by` int(11) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`document_id`),
  UNIQUE KEY `tracking_number` (`tracking_number`),
  KEY `type_id` (`type_id`),
  KEY `committee_id` (`committee_id`),
  KEY `recorded_by` (`recorded_by`),
  KEY `fk_documents_location_type` (`location_id`,`type_id`),
  CONSTRAINT `documents_ibfk_1` FOREIGN KEY (`type_id`) REFERENCES `document_types` (`type_id`),
  CONSTRAINT `documents_ibfk_2` FOREIGN KEY (`committee_id`) REFERENCES `committees` (`committee_id`),
  CONSTRAINT `documents_ibfk_3` FOREIGN KEY (`location_id`) REFERENCES `storage_locations` (`location_id`),
  CONSTRAINT `documents_ibfk_4` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`user_id`),
  CONSTRAINT `chk_direction` CHECK (`direction` in ('Incoming','Outgoing')),
  CONSTRAINT `chk_sender` CHECK (char_length(trim(`sender_recipient`)) > 0),
  CONSTRAINT `chk_status` CHECK (`status` in ('Pending','In Process','Completed')),
  CONSTRAINT `chk_tracking` CHECK (`tracking_number` regexp '^DOC-[0-9]{4}-[0-9]{3}$')
) ENGINE=InnoDB AUTO_INCREMENT=1034 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `documents`
--

LOCK TABLES `documents` WRITE;
/*!40000 ALTER TABLE `documents` DISABLE KEYS */;
INSERT INTO `documents` VALUES
(1003,'DOC-2026-003','Notice of Barangay Assembly',404,202,'Outgoing','All Residents','2026-11-05','Completed',516,301,'2026-11-25 12:54:29'),
(1004,'DOC-2026-004','October 2026 Collections Report',401,201,'Outgoing','Municipal Treasurer','2026-11-05','In Process',507,302,'2026-11-25 12:54:29'),
(1005,'DOC-2026-005','Resolution on Drainage Improvement',402,204,'Incoming','Sangguniang Barangay','2026-11-10','In Process',511,301,'2026-11-25 12:54:29'),
(1006,'DOC-2026-006','Request for Medical Mission Support',403,203,'Incoming','Rural Health Unit','2026-11-10','Pending',513,301,'2026-11-25 12:54:29'),
(1007,'DOC-2026-007','Q3 2026 Statement of Expenditures',401,201,'Outgoing','COA Municipal Office','2026-11-12','In Process',507,302,'2026-11-25 12:54:29'),
(1008,'DOC-2026-008','Barangay Employee Records Update',405,NULL,'Incoming','Municipal HR','2026-11-17','Pending',521,301,'2026-11-25 12:54:29'),
(1009,'DOC-2026-009','Request for Street Lighting',403,204,'Incoming','Purok 3 Residents','2026-11-18','In Process',514,301,'2026-11-25 12:54:33'),
(1010,'DOC-2026-010','Balino FILES',405,NULL,'Incoming','NEEL BONOE','2026-11-25','Pending',520,305,'2026-11-25 16:12:46'),
(1011,'DOC-2026-011','Request Letter for Drainage Clearing in Purok 2',403,204,'Incoming','Purok 2 Residents','2026-11-03','Pending',513,301,'2026-11-28 16:33:49'),
(1012,'DOC-2026-012','Endorsement Letter for Purok 3 Streetlight Repair',403,204,'Outgoing','Municipal Engineering Office','2026-11-04','Pending',514,301,'2026-11-28 16:33:49'),
(1013,'DOC-2026-013','Notice of Barangay Solid Waste Management Committee Meeting - November 2026',404,203,'Outgoing','Barangay Solid Waste Management Committee','2026-11-05','Pending',516,301,'2026-11-28 16:33:49'),
(1014,'DOC-2026-014','Itemized Monthly Collections and Disbursements - October 2026',401,201,'Outgoing','Municipal Accounting Office','2026-11-05','Pending',507,301,'2026-11-28 16:33:49'),
(1015,'DOC-2026-015','Resolution No. 018, s. 2026 - Requesting Funds for Drainage Rehabilitation',402,204,'Outgoing','Office of the Municipal Mayor','2026-11-10','Pending',511,301,'2026-11-28 16:33:49'),
(1016,'DOC-2026-016','Request Letter for Community Health Outreach Assistance',403,203,'Outgoing','Municipal Health Office','2026-11-10','Pending',515,301,'2026-11-28 16:33:49'),
(1018,'DOC-2026-018','Minutes and Attendance Sheet - Regular Sangguniang Barangay Session, November 16, 2026',405,NULL,'Incoming','Office of the Sangguniang Barangay','2026-11-17','Pending',519,301,'2026-11-28 16:33:49'),
(1019,'DOC-2026-019','Proposed Barangay Annual Budget - FY 2027',401,201,'Outgoing','Municipal Budget Office','2026-11-18','Pending',508,301,'2026-11-28 16:33:49'),
(1020,'DOC-2026-020','Annual Procurement Plan - FY 2027',401,201,'Outgoing','Municipal Budget Office','2026-11-18','Pending',508,301,'2026-11-28 16:33:49'),
(1021,'DOC-2026-021','Resolution No. 019, s. 2026 - Approving the Solid Waste Management Action Plan',402,203,'Outgoing','Municipal Environment and Natural Resources Office','2026-11-19','Pending',510,301,'2026-11-28 16:33:49'),
(1022,'DOC-2026-022','Resolution No. 020, s. 2026 - Supporting Barangay Road Clearing Operations',402,204,'Outgoing','Office of the Municipal Mayor','2026-11-19','Pending',512,301,'2026-11-28 16:33:49'),
(1024,'DOC-2026-024','Request Letter for Use of the Barangay Covered Court',403,NULL,'Incoming','Purok 1 Youth Organization','2026-11-20','Pending',513,301,'2026-11-28 16:33:49'),
(1025,'DOC-2026-025','Invitation to Municipal Disaster Preparedness Coordination Meeting',404,NULL,'Incoming','Municipal Disaster Risk Reduction and Management Office','2026-11-23','Pending',517,301,'2026-11-28 16:33:49'),
(1026,'DOC-2026-026','Notice of Barangay Council for the Protection of Children Meeting',404,NULL,'Outgoing','Barangay Council for the Protection of Children Members','2026-11-23','Pending',516,301,'2026-11-28 16:33:49'),
(1027,'DOC-2026-027','Transmittal Letter for the Proposed Barangay Annual Budget - FY 2027',404,201,'Outgoing','Office of the Sangguniang Bayan','2026-11-24','Pending',518,301,'2026-11-28 16:33:49'),
(1028,'DOC-2026-028','Minutes and Attendance Sheet - Barangay Solid Waste Management Committee Meeting',405,203,'Incoming','Barangay Solid Waste Management Committee Secretariat','2026-11-24','Pending',520,301,'2026-11-28 16:33:49'),
(1029,'DOC-2026-029','Barangay GAD Accomplishment Report - Third Quarter 2026',405,NULL,'Outgoing','Municipal GAD Focal Point System','2026-11-25','Pending',521,301,'2026-11-28 16:33:49'),
(1030,'DOC-2026-030','Barangay Solid Waste Management Accomplishment Report - October 2026',405,203,'Outgoing','Municipal Environment and Natural Resources Office','2026-11-25','Pending',520,301,'2026-11-28 16:33:49'),
(1031,'DOC-2026-031','Request Letter for Repair of Streetlights in Purok 4',403,204,'Incoming','Purok 4 Residents','2026-11-26','Pending',513,301,'2026-11-28 16:33:49');
/*!40000 ALTER TABLE `documents` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_documents_before_insert
BEFORE INSERT ON Documents
FOR EACH ROW
BEGIN
  IF COALESCE((SELECT status FROM Users WHERE user_id = NEW.recorded_by), '') <> 'Active' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only Active accounts can record or update documents.';
  END IF;
  IF NEW.date_received > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Date received cannot be a future date.';
  END IF;
  IF NEW.status <> 'Pending' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A new document must start as Pending.';
  END IF;
END 
*/;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_documents_after_insert
AFTER INSERT ON Documents
FOR EACH ROW
BEGIN
  INSERT INTO Processing_History (document_id, handled_by, action_type, old_status, new_status, remarks)
  VALUES (NEW.document_id, NEW.recorded_by, 'Status Change', NULL, NEW.status, 'Document recorded');
  INSERT INTO Processing_History (document_id, handled_by, action_type, old_location_id, new_location_id, remarks)
  VALUES (NEW.document_id, NEW.recorded_by, 'Location Change', NULL, NEW.location_id, 'Initial storage location');
END 
*/;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_documents_before_update
BEFORE UPDATE ON Documents
FOR EACH ROW
BEGIN
  IF NEW.date_received > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Date received cannot be a future date.';
  END IF;
  IF NEW.tracking_number <> OLD.tracking_number THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tracking number cannot be changed.';
  END IF;
  IF NEW.status <> OLD.status THEN
    IF OLD.status = 'Completed' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A Completed document cannot be changed back.';
    ELSEIF NOT ((OLD.status = 'Pending' AND NEW.status = 'In Process')
             OR (OLD.status = 'In Process' AND NEW.status = 'Completed')) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Status must follow the order Pending, In Process, Completed.';
    END IF;
  END IF;
END 
*/;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_documents_after_update
AFTER UPDATE ON Documents
FOR EACH ROW
BEGIN
  IF OLD.status <> NEW.status THEN
    INSERT INTO Processing_History (document_id, handled_by, action_type, old_status, new_status, remarks)
    VALUES (NEW.document_id, COALESCE(@current_user_id, NEW.recorded_by), 'Status Change',
            OLD.status, NEW.status, COALESCE(@action_remarks, 'Status updated'));
  END IF;
  IF OLD.location_id <> NEW.location_id THEN
    INSERT INTO Processing_History (document_id, handled_by, action_type, old_location_id, new_location_id, remarks)
    VALUES (NEW.document_id, COALESCE(@current_user_id, NEW.recorded_by), 'Location Change',
            OLD.location_id, NEW.location_id, COALESCE(@action_remarks, 'Location updated'));
  END IF;
  IF OLD.title <> NEW.title OR OLD.type_id <> NEW.type_id OR OLD.direction <> NEW.direction
     OR OLD.sender_recipient <> NEW.sender_recipient OR OLD.date_received <> NEW.date_received THEN
    INSERT INTO Processing_History (document_id, handled_by, action_type, remarks)
    VALUES (NEW.document_id, COALESCE(@current_user_id, NEW.recorded_by), 'Details Change',
            COALESCE(@action_remarks, 'Document details updated'));
  END IF;
END 
*/;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER IF NOT EXISTS trg_documents_before_delete
BEFORE DELETE ON Documents
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Document records cannot be deleted.';
END 
*/;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `processing_history`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `processing_history` (
  `history_id` int(11) NOT NULL AUTO_INCREMENT,
  `document_id` int(11) NOT NULL,
  `handled_by` int(11) NOT NULL,
  `action_type` varchar(20) NOT NULL,
  `old_status` varchar(30) DEFAULT NULL,
  `new_status` varchar(30) DEFAULT NULL,
  `old_location_id` int(11) DEFAULT NULL,
  `new_location_id` int(11) DEFAULT NULL,
  `action_date` datetime NOT NULL DEFAULT current_timestamp(),
  `remarks` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`history_id`),
  KEY `document_id` (`document_id`),
  KEY `handled_by` (`handled_by`),
  KEY `old_location_id` (`old_location_id`),
  KEY `new_location_id` (`new_location_id`),
  CONSTRAINT `processing_history_ibfk_1` FOREIGN KEY (`document_id`) REFERENCES `documents` (`document_id`),
  CONSTRAINT `processing_history_ibfk_2` FOREIGN KEY (`handled_by`) REFERENCES `users` (`user_id`),
  CONSTRAINT `processing_history_ibfk_3` FOREIGN KEY (`old_location_id`) REFERENCES `storage_locations` (`location_id`),
  CONSTRAINT `processing_history_ibfk_4` FOREIGN KEY (`new_location_id`) REFERENCES `storage_locations` (`location_id`),
  CONSTRAINT `chk_action_type` CHECK (`action_type` in ('Status Change','Location Change','Details Change')),
  CONSTRAINT `chk_h_old` CHECK (`old_status` is null or `old_status` in ('Pending','In Process','Completed')),
  CONSTRAINT `chk_h_new` CHECK (`new_status` is null or `new_status` in ('Pending','In Process','Completed')),
  CONSTRAINT `chk_h_status_req` CHECK (`action_type` <> 'Status Change' or `new_status` is not null),
  CONSTRAINT `chk_h_loc_req` CHECK (`action_type` <> 'Location Change' or `new_location_id` is not null),
  CONSTRAINT `chk_h_action_fields` CHECK (`action_type` = 'Status Change' and `new_status` is not null and `old_location_id` is null and `new_location_id` is null or `action_type` = 'Location Change' and `new_location_id` is not null and `old_status` is null and `new_status` is null or `action_type` = 'Details Change' and `old_status` is null and `new_status` is null and `old_location_id` is null and `new_location_id` is null)
) ENGINE=InnoDB AUTO_INCREMENT=5090 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `processing_history`
--

LOCK TABLES `processing_history` WRITE;
/*!40000 ALTER TABLE `processing_history` DISABLE KEYS */;
INSERT INTO `processing_history` VALUES
(5005,1003,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-25 12:54:29','Document recorded'),
(5006,1003,301,'Location Change',NULL,NULL,NULL,501,'2026-11-25 12:54:29','Initial storage location'),
(5007,1004,302,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-25 12:54:29','Document recorded'),
(5008,1004,302,'Location Change',NULL,NULL,NULL,504,'2026-11-25 12:54:29','Initial storage location'),
(5009,1005,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-25 12:54:29','Document recorded'),
(5010,1005,301,'Location Change',NULL,NULL,NULL,505,'2026-11-25 12:54:29','Initial storage location'),
(5011,1006,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-25 12:54:29','Document recorded'),
(5012,1006,301,'Location Change',NULL,NULL,NULL,503,'2026-11-25 12:54:29','Initial storage location'),
(5013,1007,302,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-25 12:54:29','Document recorded'),
(5014,1007,302,'Location Change',NULL,NULL,NULL,504,'2026-11-25 12:54:29','Initial storage location'),
(5015,1008,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-25 12:54:29','Document recorded'),
(5016,1008,301,'Location Change',NULL,NULL,NULL,506,'2026-11-25 12:54:29','Initial storage location'),
(5020,1003,302,'Status Change','Pending','In Process',NULL,NULL,'2026-11-25 12:54:31','For posting'),
(5021,1003,302,'Status Change','In Process','Completed',NULL,NULL,'2026-11-25 12:54:31','Notice posted and released'),
(5022,1004,302,'Status Change','Pending','In Process',NULL,NULL,'2026-11-25 12:54:31','Waiting for Captain signature'),
(5023,1005,301,'Status Change','Pending','In Process',NULL,NULL,'2026-11-25 12:54:31','For committee review'),
(5025,1009,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-25 12:54:33','Document recorded'),
(5026,1009,301,'Location Change',NULL,NULL,NULL,502,'2026-11-25 12:54:33','Initial storage location'),
(5027,1009,301,'Status Change','Pending','In Process',NULL,NULL,'2026-11-25 12:54:33','Forwarded to Infrastructure committee'),
(5028,1006,301,'Location Change',NULL,NULL,503,504,'2026-11-25 12:54:33','Refiled to Cabinet B, Drawer 1'),
(5029,1010,305,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-25 16:12:46','Document recorded'),
(5030,1010,305,'Location Change',NULL,NULL,NULL,502,'2026-11-25 16:12:46','Initial storage location'),
(5033,1003,301,'Location Change',NULL,NULL,501,516,'2026-11-25 23:05:10','Storage path aligned with the document category cabinet.'),
(5034,1004,302,'Location Change',NULL,NULL,504,507,'2026-11-25 23:05:10','Storage path aligned with the document category cabinet.'),
(5035,1005,301,'Location Change',NULL,NULL,505,511,'2026-11-25 23:05:10','Storage path aligned with the document category cabinet.'),
(5036,1006,301,'Location Change',NULL,NULL,504,513,'2026-11-25 23:05:10','Storage path aligned with the document category cabinet.'),
(5037,1007,302,'Location Change',NULL,NULL,504,507,'2026-11-25 23:05:10','Storage path aligned with the document category cabinet.'),
(5038,1008,301,'Location Change',NULL,NULL,506,521,'2026-11-25 23:05:10','Storage path aligned with the document category cabinet.'),
(5039,1009,301,'Location Change',NULL,NULL,502,514,'2026-11-25 23:05:10','Storage path aligned with the document category cabinet.'),
(5040,1010,305,'Location Change',NULL,NULL,502,520,'2026-11-25 23:05:10','Storage path aligned with the document category cabinet.'),
(5041,1007,305,'Status Change','Pending','In Process',NULL,NULL,'2026-11-28 01:20:36','due to blank'),
(5042,1011,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5043,1011,301,'Location Change',NULL,NULL,NULL,513,'2026-11-28 16:33:49','Initial storage location'),
(5044,1012,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5045,1012,301,'Location Change',NULL,NULL,NULL,514,'2026-11-28 16:33:49','Initial storage location'),
(5046,1013,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5047,1013,301,'Location Change',NULL,NULL,NULL,516,'2026-11-28 16:33:49','Initial storage location'),
(5048,1014,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5049,1014,301,'Location Change',NULL,NULL,NULL,507,'2026-11-28 16:33:49','Initial storage location'),
(5050,1015,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5051,1015,301,'Location Change',NULL,NULL,NULL,511,'2026-11-28 16:33:49','Initial storage location'),
(5052,1016,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5053,1016,301,'Location Change',NULL,NULL,NULL,515,'2026-11-28 16:33:49','Initial storage location'),
(5056,1018,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5057,1018,301,'Location Change',NULL,NULL,NULL,519,'2026-11-28 16:33:49','Initial storage location'),
(5058,1019,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5059,1019,301,'Location Change',NULL,NULL,NULL,508,'2026-11-28 16:33:49','Initial storage location'),
(5060,1020,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5061,1020,301,'Location Change',NULL,NULL,NULL,508,'2026-11-28 16:33:49','Initial storage location'),
(5062,1021,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5063,1021,301,'Location Change',NULL,NULL,NULL,510,'2026-11-28 16:33:49','Initial storage location'),
(5064,1022,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5065,1022,301,'Location Change',NULL,NULL,NULL,512,'2026-11-28 16:33:49','Initial storage location'),
(5068,1024,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5069,1024,301,'Location Change',NULL,NULL,NULL,513,'2026-11-28 16:33:49','Initial storage location'),
(5070,1025,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5071,1025,301,'Location Change',NULL,NULL,NULL,517,'2026-11-28 16:33:49','Initial storage location'),
(5072,1026,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5073,1026,301,'Location Change',NULL,NULL,NULL,516,'2026-11-28 16:33:49','Initial storage location'),
(5074,1027,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5075,1027,301,'Location Change',NULL,NULL,NULL,518,'2026-11-28 16:33:49','Initial storage location'),
(5076,1028,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5077,1028,301,'Location Change',NULL,NULL,NULL,520,'2026-11-28 16:33:49','Initial storage location'),
(5078,1029,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5079,1029,301,'Location Change',NULL,NULL,NULL,521,'2026-11-28 16:33:49','Initial storage location'),
(5080,1030,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5081,1030,301,'Location Change',NULL,NULL,NULL,520,'2026-11-28 16:33:49','Initial storage location'),
(5082,1031,301,'Status Change',NULL,'Pending',NULL,NULL,'2026-11-28 16:33:49','Document recorded'),
(5083,1031,301,'Location Change',NULL,NULL,NULL,513,'2026-11-28 16:33:49','Initial storage location');
/*!40000 ALTER TABLE `processing_history` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_history_block_update
BEFORE UPDATE ON Processing_History
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Processing history entries cannot be edited.';
END 
*/;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER IF NOT EXISTS trg_history_block_delete
BEFORE DELETE ON Processing_History
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Processing history entries cannot be deleted.';
END 
*/;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `storage_locations`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `storage_locations` (
  `location_id` int(11) NOT NULL AUTO_INCREMENT,
  `cabinet` varchar(30) NOT NULL,
  `drawer` varchar(30) NOT NULL,
  `folder` varchar(30) NOT NULL,
  PRIMARY KEY (`location_id`),
  UNIQUE KEY `uq_location` (`cabinet`,`drawer`,`folder`)
) ENGINE=InnoDB AUTO_INCREMENT=522 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `storage_locations`
--

LOCK TABLES `storage_locations` WRITE;
/*!40000 ALTER TABLE `storage_locations` DISABLE KEYS */;
INSERT INTO `storage_locations` VALUES
(507,'Cabinet 01','Drawer 1','Folder 001'),
(508,'Cabinet 01','Drawer 1','Folder 002'),
(509,'Cabinet 01','Drawer 2','Folder 001'),
(510,'Cabinet 02','Drawer 1','Folder 001'),
(511,'Cabinet 02','Drawer 1','Folder 002'),
(512,'Cabinet 02','Drawer 2','Folder 001'),
(513,'Cabinet 03','Drawer 1','Folder 001'),
(514,'Cabinet 03','Drawer 1','Folder 002'),
(515,'Cabinet 03','Drawer 2','Folder 001'),
(516,'Cabinet 04','Drawer 1','Folder 001'),
(517,'Cabinet 04','Drawer 1','Folder 002'),
(518,'Cabinet 04','Drawer 2','Folder 001'),
(519,'Cabinet 05','Drawer 1','Folder 001'),
(520,'Cabinet 05','Drawer 1','Folder 002'),
(521,'Cabinet 05','Drawer 2','Folder 001'),
(501,'Cabinet A','Drawer 1','Folder 001'),
(502,'Cabinet A','Drawer 1','Folder 002'),
(503,'Cabinet A','Drawer 2','Folder 001'),
(504,'Cabinet B','Drawer 1','Folder 001'),
(505,'Cabinet B','Drawer 1','Folder 002'),
(506,'Cabinet B','Drawer 2','Folder 001');
/*!40000 ALTER TABLE `storage_locations` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `users`
--

/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `users` (
  `user_id` int(11) NOT NULL AUTO_INCREMENT,
  `full_name` varchar(100) NOT NULL,
  `username` varchar(50) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `status` varchar(10) NOT NULL DEFAULT 'Active',
  PRIMARY KEY (`user_id`),
  UNIQUE KEY `username` (`username`),
  CONSTRAINT `chk_user_status` CHECK (`status` in ('Active','Inactive'))
) ENGINE=InnoDB AUTO_INCREMENT=306 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `users`
--

LOCK TABLES `users` WRITE;
/*!40000 ALTER TABLE `users` DISABLE KEYS */;
INSERT INTO `users` VALUES
(301,'Reyes, Maria Lourdes','mreyes','$2y$10$xM0K2RA15fCBFuPw3z8tyO74icHTRdYYT2n6CPzaIkY91E9y1yC5K','Active'),
(302,'Cruz, Angelica','acruz','$2y$10$xM0K2RA15fCBFuPw3z8tyO74icHTRdYYT2n6CPzaIkY91E9y1yC5K','Inactive'),
(305,'lenard lasala','lenard','$2y$12$nawv4K2UHcnSdApdSD5zNuhMjXYku1FOypf7IFCxtChPHDVLBVZAG','Active');
/*!40000 ALTER TABLE `users` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`root`@`localhost`*/ /*!50003 TRIGGER trg_users_before_delete
BEFORE DELETE ON Users
FOR EACH ROW
BEGIN
  IF EXISTS (SELECT 1 FROM Documents WHERE recorded_by = OLD.user_id)
     OR EXISTS (SELECT 1 FROM Processing_History WHERE handled_by = OLD.user_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'This user has records and cannot be deleted. Set the account to Inactive instead.';
  END IF;
END 
*/;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Temporary table structure for view `vw_document_tracking`
--

SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8mb4;
/*!50001 CREATE VIEW `vw_document_tracking` AS SELECT
 NULL AS `document_id`,
 NULL AS `tracking_number`,
 NULL AS `title`,
 NULL AS `type_name`,
 NULL AS `is_financial`,
 NULL AS `direction`,
 NULL AS `committee_name`,
 NULL AS `sender_recipient`,
 NULL AS `date_received`,
 NULL AS `status`,
 NULL AS `storage_location`,
 NULL AS `recorded_by`,
 NULL AS `last_action`,
 NULL AS `days_open` */;
SET character_set_client = @saved_cs_client;

--
-- Dumping routines for database 'btrack'
--
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_add_document`(
  IN p_user_id INT, IN p_title VARCHAR(150), IN p_type_id INT, IN p_committee_id INT,
  IN p_direction VARCHAR(20), IN p_sender_recipient VARCHAR(100), IN p_date_received DATE,
  IN p_location_id INT
)
BEGIN
  DECLARE v_status VARCHAR(10);
  DECLARE v_last_tracking VARCHAR(30) DEFAULT NULL;
  DECLARE v_sequence INT UNSIGNED DEFAULT 0;
  DECLARE v_tracking VARCHAR(30);
  DECLARE v_lock_name VARCHAR(64);
  DECLARE v_lock_result INT DEFAULT 0;
  DECLARE v_recorded_at DATETIME;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    IF v_lock_result = 1 THEN DO RELEASE_LOCK(v_lock_name); END IF;
    RESIGNAL;
  END;

  SELECT status INTO v_status FROM Users WHERE user_id = p_user_id;
  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User not found.';
  ELSEIF v_status <> 'Active' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only Active accounts can record or update documents.';
  ELSEIF p_date_received > CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Date received cannot be a future date.';
  ELSEIF NOT EXISTS (SELECT 1 FROM Document_Types WHERE type_id = p_type_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Document type not found.';
  ELSEIF NOT EXISTS (SELECT 1 FROM Storage_Locations WHERE location_id = p_location_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Storage location not found.';
  ELSEIF p_committee_id IS NOT NULL
         AND NOT EXISTS (SELECT 1 FROM Committees WHERE committee_id = p_committee_id) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Committee not found.';
  END IF;

  SET v_lock_name = LEFT(CONCAT('btrack-tracking-', SHA2(DATABASE(), 256)), 64);
  SELECT GET_LOCK(v_lock_name, 10) INTO v_lock_result;
  IF COALESCE(v_lock_result, 0) <> 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Could not reserve a tracking number. Please try again.';
  END IF;

  SET v_recorded_at = NOW();
  SELECT tracking_number INTO v_last_tracking
  FROM Documents
  WHERE tracking_number LIKE CONCAT('DOC-', YEAR(v_recorded_at), '-%')
  ORDER BY tracking_number DESC LIMIT 1 FOR UPDATE;
  IF v_last_tracking IS NOT NULL THEN
    SET v_sequence = CAST(RIGHT(v_last_tracking, 3) AS UNSIGNED);
  END IF;
  IF v_sequence >= 999 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'The yearly tracking number limit has been reached.';
  END IF;
  SET v_tracking = CONCAT('DOC-', YEAR(v_recorded_at), '-', LPAD(v_sequence + 1, 3, '0'));

  INSERT INTO Documents (tracking_number, title, type_id, committee_id, direction,
                         sender_recipient, date_received, status, location_id, recorded_by, created_at)
  VALUES (v_tracking, p_title, p_type_id, p_committee_id, p_direction,
          p_sender_recipient, p_date_received, 'Pending', p_location_id, p_user_id, v_recorded_at);

  DO RELEASE_LOCK(v_lock_name);
  SET v_lock_result = 0;

  SELECT document_id, tracking_number, status FROM Documents WHERE tracking_number = v_tracking;
END
;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_ZERO_IN_DATE,NO_ZERO_DATE,NO_ENGINE_SUBSTITUTION' */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_general_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_move_document`(
  IN p_document_id INT, IN p_location_id INT, IN p_user_id INT, IN p_remarks VARCHAR(255)
)
BEGIN
  DECLARE v_ustatus VARCHAR(10);
  DECLARE v_old INT;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN SET @current_user_id = NULL; SET @action_remarks = NULL; RESIGNAL; END;

  SELECT status INTO v_ustatus FROM Users WHERE user_id = p_user_id;
  SELECT location_id INTO v_old FROM Documents WHERE document_id = p_document_id;

  IF v_old IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Document not found.';
  ELSEIF v_ustatus IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User not found.';
  ELSEIF v_ustatus <> 'Active' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only Active accounts can record or update documents.';
  ELSEIF NOT EXISTS (
    SELECT 1 FROM Storage_Locations WHERE location_id = p_location_id
  ) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Storage location not found.';
  ELSEIF v_old = p_location_id THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Document is already in that location.';
  END IF;

  SET @current_user_id = p_user_id;
  SET @action_remarks  = p_remarks;
  UPDATE Documents SET location_id = p_location_id WHERE document_id = p_document_id;
  SET @current_user_id = NULL;
  SET @action_remarks  = NULL;

  SELECT d.document_id, d.tracking_number,
         CONCAT(l.cabinet, ', ', l.drawer, ', ', l.folder) AS storage_location
  FROM Documents d JOIN Storage_Locations l ON l.location_id = d.location_id
  WHERE d.document_id = p_document_id;
END
;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'NO_AUTO_VALUE_ON_ZERO' */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_unicode_ci */ ;
DELIMITER ;;
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_update_document_status`(
  IN p_document_id INT, IN p_new_status VARCHAR(30), IN p_user_id INT, IN p_remarks VARCHAR(255)
)
BEGIN
  DECLARE v_ustatus VARCHAR(10);
  DECLARE v_old VARCHAR(30);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN SET @current_user_id = NULL; SET @action_remarks = NULL; RESIGNAL; END;

  SELECT status INTO v_ustatus FROM Users WHERE user_id = p_user_id;
  SELECT status INTO v_old FROM Documents WHERE document_id = p_document_id;

  IF v_old IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Document not found.';
  ELSEIF v_ustatus IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User not found.';
  ELSEIF v_ustatus <> 'Active' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only Active accounts can record or update documents.';
  ELSEIF p_new_status NOT IN ('Pending','In Process','Completed') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid status.';
  ELSEIF v_old = p_new_status THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Document already has that status.';
  END IF;

  SET @current_user_id = p_user_id;
  SET @action_remarks  = p_remarks;
  UPDATE Documents SET status = p_new_status WHERE document_id = p_document_id;
  SET @current_user_id = NULL;
  SET @action_remarks  = NULL;

  SELECT document_id, tracking_number, status FROM Documents WHERE document_id = p_document_id;
END
;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Final view structure for view `vw_document_tracking`
--

/*!50001 DROP VIEW IF EXISTS `vw_document_tracking`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `vw_document_tracking` AS select `d`.`document_id` AS `document_id`,`d`.`tracking_number` AS `tracking_number`,`d`.`title` AS `title`,`t`.`type_name` AS `type_name`,`t`.`is_financial` AS `is_financial`,`d`.`direction` AS `direction`,`c`.`committee_name` AS `committee_name`,`d`.`sender_recipient` AS `sender_recipient`,`d`.`date_received` AS `date_received`,`d`.`status` AS `status`,concat(`l`.`cabinet`,', ',`l`.`drawer`,', ',`l`.`folder`) AS `storage_location`,`u`.`full_name` AS `recorded_by`,(select max(`h`.`action_date`) from `processing_history` `h` where `h`.`document_id` = `d`.`document_id`) AS `last_action`,case when `d`.`status` = 'Completed' then NULL else to_days(curdate()) - to_days(`d`.`date_received`) end AS `days_open` from ((((`documents` `d` join `document_types` `t` on(`t`.`type_id` = `d`.`type_id`)) join `users` `u` on(`u`.`user_id` = `d`.`recorded_by`)) join `storage_locations` `l` on(`l`.`location_id` = `d`.`location_id`)) left join `committees` `c` on(`c`.`committee_id` = `d`.`committee_id`)) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed
