USE RikkeiClinicDB;

-- PHẦN A: PHÂN TÍCH

/*
Việc bệnh nhân bị "mất tích" do đã rời giường cũ
nhưng chưa được gán vào giường mới đang vi phạm
tính Atomicity trong ACID.

Atomicity yêu cầu:
- Hoặc toàn bộ giao dịch cùng thành công
- Hoặc toàn bộ phải rollback

Không được phép xảy ra trạng thái trung gian.
*/

-- PHẦN B: SỬA STORED PROCEDURE
DROP PROCEDURE IF EXISTS TransferBed;

DELIMITER //

CREATE PROCEDURE TransferBed(
    IN p_patient_id INT,
    IN p_new_bed_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Chuyen giuong that bai!';
    END;

    START TRANSACTION;

    IF NOT EXISTS (
        SELECT 1
        FROM Patients
        WHERE patient_id = p_patient_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Benh nhan khong ton tai!';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM Beds
        WHERE bed_id = p_new_bed_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Giuong moi khong ton tai!';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM Beds
        WHERE bed_id = p_new_bed_id
          AND patient_id IS NOT NULL
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Giuong moi da co nguoi!';
    END IF;

    UPDATE Beds
    SET patient_id = NULL
    WHERE patient_id = p_patient_id;

    UPDATE Beds
    SET patient_id = p_patient_id
    WHERE bed_id = p_new_bed_id;

    COMMIT;
END //
DELIMITER ;

-- KIỂM THỬ


-- CASE 1: Chuyển thành công
CALL TransferBed(1, 201);

SELECT * FROM Beds;

-- CASE 2: Giường đã có người
CALL TransferBed(1, 301);

-- CASE 3: Giường không tồn tại
CALL TransferBed(1, 999);

-- CASE 4: Bệnh nhân không tồn tại
CALL TransferBed(999, 201);