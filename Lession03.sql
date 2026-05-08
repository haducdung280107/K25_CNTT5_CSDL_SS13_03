/*
1. Phân tích & Giải pháp
Cấu trúc bảng Price_Changes_Log
log_id: Khóa chính tự tăng.
medicine_id: Mã thuốc bị thay đổi giá.
old_price: Giá trước khi sửa.
new_price: Giá sau khi sửa.
change_type: Trạng thái ('TĂNG GIÁ' hoặc 'GIẢM GIÁ').
price_diff: Số tiền chênh lệch (luôn là số dương để dễ đọc báo cáo).
changed_at: Thời điểm thực hiện thay đổi.
- BEFORE UPDATE trên bảng Medicines. Chúng ta chọn BEFORE để có thể chặn ngay giao dịch nếu giá mới 
không hợp lệ (số âm/bằng 0) trước khi nó kịp ghi vào database.
- Kiểm tra tính hợp lệ: So sánh NEW.price với 0.
- Kiểm tra "log rác": So sánh NEW.price <=> OLD.price. Nếu bằng nhau thì không làm gì cả.
- Phân loại: Nếu NEW.price > OLD.price thì ghi log là 'TĂNG GIÁ', ngược lại là 'GIẢM GIÁ'.
*/
CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT,
    old_price DECIMAL(18,2),
    new_price DECIMAL(18,2),
    change_type VARCHAR(20),
    price_diff DECIMAL(18,2),
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (medicine_id) REFERENCES Medicines(medicine_id)
);

DELIMITER //

CREATE TRIGGER trg_AfterPriceChange
BEFORE UPDATE ON Medicines
FOR EACH ROW
BEGIN
    -- 1. Chặn nếu giá mới không hợp lệ (<= 0)
    IF NEW.price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ';
    END IF;

    -- 2. Chỉ xử lý nếu giá thực sự thay đổi (tránh log rác)
    IF NEW.price <> OLD.price THEN
        -- Trường hợp TĂNG GIÁ
        IF NEW.price > OLD.price THEN
            INSERT INTO Price_Changes_Log (medicine_id, old_price, new_price, change_type, price_diff)
            VALUES (OLD.medicine_id, OLD.price, NEW.price, 'TĂNG GIÁ', NEW.price - OLD.price);
        
        -- Trường hợp GIẢM GIÁ
        ELSE
            INSERT INTO Price_Changes_Log (medicine_id, old_price, new_price, change_type, price_diff)
            VALUES (OLD.medicine_id, OLD.price, NEW.price, 'GIẢM GIÁ', OLD.price - NEW.price);
        END IF;
    END IF;
END //

DELIMITER ;

-- Tăng giá thuốc
UPDATE Medicines SET price = 18000 WHERE medicine_id = 1;
SELECT * FROM Price_Changes_Log; 

-- Giảm giá thuốc 
UPDATE Medicines SET price = 16000 WHERE medicine_id = 1;
SELECT * FROM Price_Changes_Log; 

-- Chỉ cập nhật số lượng tồn kho
UPDATE Medicines SET stock = 150 WHERE medicine_id = 1;
SELECT * FROM Price_Changes_Log; 

-- Gõ nhầm giá âm
UPDATE Medicines SET price = -5000 WHERE medicine_id = 1;