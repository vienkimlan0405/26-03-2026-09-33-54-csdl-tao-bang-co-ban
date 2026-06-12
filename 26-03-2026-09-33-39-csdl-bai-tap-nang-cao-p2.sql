--1. Trigger kiểm tra tuổi sinh viên ≥ 18
DELIMITER $$

CREATE TRIGGER CheckAgeBeforeInsert
BEFORE INSERT ON SinhVien
FOR EACH ROW
BEGIN
    -- Tính tuổi dựa trên năm hiện tại trừ năm sinh
    IF TIMESTAMPDIFF(YEAR, NEW.NgaySinh, CURDATE()) < 18 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Sinh viên phải từ 18 tuổi trở lên!';
    END IF;
END $$

DELIMITER ;

--2. Trigger cập nhật số lượng tồn kho
DELIMITER $$

CREATE TRIGGER UpdateStockAfterInsertDetail
AFTER INSERT ON ChiTietHoaDon
FOR EACH ROW
BEGIN
    UPDATE SanPham
    SET SoLuongTon = SoLuongTon - NEW.SoLuong
    WHERE MaSP = NEW.MaSP;
END $$

DELIMITER ;

--3. Trigger log lại lịch sử cập nhật lương
DELIMITER $$

CREATE TRIGGER LogSalaryChange
AFTER UPDATE ON NhanVien
FOR EACH ROW
BEGIN
    -- Chỉ ghi log khi thực sự có sự thay đổi về lương
    IF OLD.Luong <> NEW.Luong THEN
        INSERT INTO LichSuLuong (MaNV, LuongCu, LuongMoi, NgayCapNhat)
        VALUES (OLD.MaNV, OLD.Luong, NEW.Luong, NOW());
    END IF;
END $$

DELIMITER ;

--4. Không cho xóa lớp nếu còn sinh viên
DELIMITER $$

CREATE TRIGGER PreventDeleteLop
BEFORE DELETE ON Lop
FOR EACH ROW
BEGIN
    DECLARE v_count INT;
    
    -- Kiểm tra số lượng sinh viên thuộc lớp sắp xóa
    SELECT COUNT(*) INTO v_count FROM SinhVien WHERE MaLop = OLD.MaLop;
    
    IF v_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Không thể xóa lớp này vì hiện tại vẫn còn sinh viên đang học!';
    END IF;
END $$

DELIMITER ;

--5. Trigger tự động tạo username khi thêm nhân viên
DELIMITER $$

CREATE TRIGGER AutoCreateUsername
AFTER INSERT ON NhanVien
FOR EACH ROW
BEGIN
    DECLARE v_username VARCHAR(100);
    
    -- Chuyển về chữ thường và loại bỏ tất cả khoảng trắng
    SET v_username = LOWER(REPLACE(NEW.HoTen, ' ', ''));
    
    -- Chèn tài khoản mới vào bảng Accounts liên kết với nhân viên vừa tạo
    INSERT INTO Accounts (Username, MaNV, CreatedAt)
    VALUES (v_username, NEW.MaNV, NOW());
END $$

DELIMITER ;

--6. Trigger ghi log đăng nhập
DELIMITER $$

CREATE TRIGGER AutoSetLoginTime
BEFORE INSERT ON LoginHistory
FOR EACH ROW
BEGIN
    -- Gán thời gian hiện tại vào cột LoginTime trước khi lưu
    SET NEW.LoginTime = NOW();
END $$

DELIMITER ;

--7. Tạo index cho tìm kiếm sinh viên theo tên
CREATE INDEX idx_SinhVien_HoTen ON SinhVien(HoTen);

--8. Tạo composite index cho bảng ChiTietHoaDon
CREATE INDEX idx_ChiTietHoaDon_MaHD_MaSP ON ChiTietHoaDon(MaHD, MaSP);

--9. Tạo unique index để tránh trùng email
CREATE UNIQUE INDEX idx_Users_Email_Unique ON Users(Email);

--10. So sánh hiệu suất trước và sau INDEX
-- Bước 1: Đo hiệu suất KHI CHƯA tạo index
EXPLAIN ANALYZE 
SELECT * FROM HoaDon WHERE NgayTao = '2026-03-26';

-- Bước 2: Tạo Index trên cột NgayTao
CREATE INDEX idx_HoaDon_NgayTao ON HoaDon(NgayTao);

-- Bước 3: Đo lại hiệu suất SAU KHI đã có index
EXPLAIN ANALYZE 
SELECT * FROM HoaDon WHERE NgayTao = '2026-03-26';

--11. Tạo view tổng hợp điểm sinh viên
CREATE OR REPLACE VIEW v_TongHopDiemSinhVien AS
SELECT 
    s.MaSV,
    s.HoTen,
    m.TenMH,
    d.DiemSo,
    CASE 
        WHEN d.DiemSo >= 8.5 THEN 'A'
        WHEN d.DiemSo >= 7.0 THEN 'B'
        WHEN d.DiemSo >= 5.5 THEN 'C'
        WHEN d.DiemSo >= 4.0 THEN 'D'
        ELSE 'F'
    END AS DiemChu [cite: 95]
FROM SinhVien s
INNER JOIN Diem d ON s.MaSV = d.MaSV
INNER JOIN MonHoc m ON d.MaMH = m.MaMH;

--12. Tạo view top 10 sản phẩm bán chạy
CREATE OR REPLACE VIEW v_Top10SanPhamBanChay AS
SELECT 
    sp.MaSP,
    sp.TenSP,
    SUM(ct.SoLuong) AS TongSoLuongBan
FROM SanPham sp
INNER JOIN ChiTietHoaDon ct ON sp.MaSP = ct.MaSP
INNER JOIN HoaDon hd ON ct.MaHD = hd.MaHD
GROUP BY sp.MaSP, sp.TenSP
ORDER BY TongSoLuongBan DESC
LIMIT 10;

--13. View danh sách sinh viên theo khoa
CREATE OR REPLACE VIEW v_DanhSachSinhVienTheoKhoa AS
SELECT 
    k.MaKhoa,
    k.TenKhoa,
    l.TenLop,
    s.MaSV,
    s.HoTen,
    s.NgaySinh
FROM Khoa k
INNER JOIN Lop l ON k.MaKhoa = l.MaKhoa
INNER JOIN SinhVien s ON l.MaLop = s.MaLop;

--14. View lương nhân viên sau khi trừ thuế
CREATE OR REPLACE VIEW v_LuongNhanVienSauThue AS
SELECT 
    HoTen,
    Luong AS LuongGoc,
    (Luong * 0.9) AS LuongSauThue [cite: 107]
FROM NhanVien;

--15. Stored procedure thêm sinh viên
DELIMITER $$

CREATE PROCEDURE AddStudent(
    IN p_MaSV VARCHAR(20),
    IN p_HoTen VARCHAR(100),
    IN p_NgaySinh DATE,
    IN p_MaLop VARCHAR(20)
)
BEGIN
    DECLARE v_CheckSV INT;
    DECLARE v_CheckLop INT;

    -- 1. Kiểm tra xem mã sinh viên đã tồn tại chưa
    SELECT COUNT(*) INTO v_CheckSV FROM SinhVien WHERE MaSV = p_MaSV;
    
    -- 2. Kiểm tra xem mã lớp truyền vào có hợp lệ không
    SELECT COUNT(*) INTO v_CheckLop FROM Lop WHERE MaLop = p_MaLop;

    IF v_CheckSV > 0 THEN
        SELECT 'Lỗi: Mã sinh viên này đã tồn tại trong hệ thống!' AS Notification;
    ELSEIF v_CheckLop = 0 THEN
        SELECT 'Lỗi: Lớp học không tồn tại!' AS Notification;
    ELSE
        -- Nếu mọi điều kiện đều thỏa mãn, tiến hành thêm mới
        INSERT INTO SinhVien(MaSV, HoTen, NgaySinh, MaLop)
        VALUES (p_MaSV, p_HoTen, p_NgaySinh, p_MaLop);
        
        SELECT 'Thành công: Đã thêm sinh viên mới!' AS Notification;
    END IF;
END $$

DELIMITER ;

--16. Stored procedure cập nhật lương theo %
DELIMITER $$

CREATE PROCEDURE UpdateSalaryByPercent(
    IN p_MaNV VARCHAR(20),
    IN p_percent_increase DECIMAL(5,2)
)
BEGIN
    -- Thực hiện công thức: Lương mới = Lương cũ * (1 + percent/100)
    UPDATE NhanVien
    SET Luong = Luong * (1 + (p_percent_increase / 100))
    WHERE MaNV = p_MaNV;
END $$

DELIMITER ;

--17. Function tính tuổi
DELIMITER $$

CREATE FUNCTION TinhTuoi(p_NgaySinh DATE)
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE v_Tuoi INT;
    SET v_Tuoi = TIMESTAMPDIFF(YEAR, p_NgaySinh, CURDATE());
    RETURN v_Tuoi;
END $$

DELIMITER ;

--18. Function tính GPA 4.0
DELIMITER $$

CREATE FUNCTION TinhGPA4(p_MaSV VARCHAR(20))
RETURNS DECIMAL(3,2)
DETERMINISTIC
BEGIN
    DECLARE v_GPA4 DECIMAL(3,2);
    
    SELECT 
        SUM(
            CASE 
                WHEN DiemSo >= 8.5 THEN 4.0
                WHEN DiemSo >= 7.0 THEN 3.0
                WHEN DiemSo >= 5.5 THEN 2.0
                WHEN DiemSo >= 4.0 THEN 1.0
                ELSE 0.0
            END * TinChi
        ) / SUM(TinChi) INTO v_GPA4
    FROM Diem d
    INNER JOIN MonHoc m ON d.MaMH = m.MaMH
    WHERE d.MaSV = p_MaSV;
    
    RETURN IFNULL(v_GPA4, 0.00);
END $$

DELIMITER ;