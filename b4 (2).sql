
-- PHẦN A: PHÂN TÍCH & ĐỀ XUẤT GIẢI PHÁP

-- INPUT:
-- p_patient_id : mã bệnh nhân
-- p_amount     : số tiền thanh toán

-- OUTPUT:
-- p_message    : thông báo trạng thái

-- Cách 1
-- Chạy trực tiếp UPDATE và chỉ bắt lỗi hệ thống
-- Ưu điểm:
-- + Đơn giản
-- + Ngắn gọn

-- Nhược điểm:
-- - Không kiểm tra số dư ví
-- - Có thể làm ví âm
-- - Không kiểm tra số tiền âm
-- - Độ an toàn thấp

-- Cách 2
-- Kiểm tra dữ liệu trước khi cập nhật
-- Nếu dữ liệu sai -> rollback
-- Nếu hợp lệ -> commit

-- Ưu điểm:
-- + Chủ động kiểm soát dữ liệu
-- + Ngăn ví âm
-- + Ngăn nhập tiền âm
-- + Đảm bảo toàn vẹn dữ liệu

-- Nhược điểm:
-- - Code dài hơn
-- - Xử lý phức tạp hơn


-- LỰA CHỌN GIẢI PHÁP:Chọn cách 2
-- Vì hệ thống thanh toán cần độ an toàn cao
-- và phải đảm bảo dữ liệu luôn chính xác

-- PHẦN B: THIẾT KẾ & TRIỂN KHAI

-- Luồng xử lý:
-- 1. START TRANSACTION
-- 2. Lấy số dư ví
-- 3. Kiểm tra số tiền hợp lệ
-- 4. Kiểm tra đủ số dư hay không
-- 5. Nếu hợp lệ:
--      - Trừ tiền ví
--      - Giảm công nợ
--      - COMMIT
-- 6. Nếu lỗi:
--      - ROLLBACK


DELIMITER //

CREATE PROCEDURE PayHospitalFee(
    IN p_patient_id INT,
    IN p_amount DECIMAL(18,2),
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_balance DECIMAL(18,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;

        SET p_message = 'Lỗi hệ thống khi thanh toán';
    END;

    START TRANSACTION;

    SELECT balance
    INTO v_balance
    FROM Wallets
    WHERE patient_id = p_patient_id;

    IF p_amount <= 0 THEN

        ROLLBACK;

        SET p_message = 'Lỗi: Số tiền thanh toán phải lớn hơn 0';

    ELSEIF v_balance < p_amount THEN

        ROLLBACK;

        SET p_message = 'Lỗi: Số dư ví không đủ';

    ELSE

        UPDATE Wallets
        SET balance = balance - p_amount
        WHERE patient_id = p_patient_id;
        UPDATE Patient_Invoices
        SET total_due = total_due - p_amount
        WHERE patient_id = p_patient_id;
        COMMIT;

        SET p_message = 'Thanh toán thành công';

    END IF;

END //

DELIMITER ;
-- teste case
-- Giao dịch hợp lệ
CALL PayHospitalFee(1, 200000, @msg);
SELECT @msg;

-- Không đủ số dư ví
CALL PayHospitalFee(1, 500000, @msg);
SELECT @msg;
-- Nhập số tiền âm
CALL PayHospitalFee(1, -50000, @msg);
SELECT @msg;