--1. Tạo bảng SinhVien
CREATE TABLE SinhVien (
    MaSV CHAR(10),
    HoTen VARCHAR(50),
    NgaySinh DATE,
    GioiTinh BIT
);

--2. Tạo bảng Lop
CREATE TABLE Lop (
    MaLop CHAR(10),
    TenLop VARCHAR(50),
    SiSo INT
);

--3. Tạo bảng MonHoc
CREATE TABLE MonHoc (
    MaMH CHAR(10),
    TenMH VARCHAR(100),
    SoTinChi INT
);

--4. Thêm khóa chính cho bảng SinhVien
CREATE TABLE SinhVien (
    MaSV CHAR(10) PRIMARY KEY,
    HoTen VARCHAR(50),
    NgaySinh DATE,
    GioiTinh BIT
);

--5. Bảng Khoa có khóa chính
CREATE TABLE Khoa (
    MaKhoa CHAR(10) PRIMARY KEY,
    TenKhoa VARCHAR(50) NOT NULL
);

--6. Bảng NhanVien có khóa chính tự tăng
CREATE TABLE NhanVien (
    ID INT AUTO_INCREMENT PRIMARY KEY,
    HoTen VARCHAR(50),
    ChucVu VARCHAR(30)
);

--7. Sinh viên thuộc 1 lớp
CREATE TABLE SinhVien (
    MaSV CHAR(10) PRIMARY KEY,
    HoTen VARCHAR(50),
    MaLop CHAR(10),
    FOREIGN KEY (MaLop) REFERENCES Lop(MaLop)
);

--8. Môn học thuộc 1 khoa
CREATE TABLE MonHoc (
    MaMH CHAR(10) PRIMARY KEY,
    TenMH VARCHAR(100),
    MaKhoa CHAR(10),
    FOREIGN KEY (MaKhoa) REFERENCES Khoa(MaKhoa)
);

--9. Bảng Diem có 2 khóa ngoại
CREATE TABLE Diem (
    MaSV CHAR(10),
    MaMH CHAR(10),
    DiemSo FLOAT,
    FOREIGN KEY (MaSV) REFERENCES SinhVien(MaSV),
    FOREIGN KEY (MaMH) REFERENCES MonHoc(MaMH)
);

--10. CHECK giới tính
CREATE TABLE SinhVien (
    MaSV CHAR(10) PRIMARY KEY,
    HoTen VARCHAR(50),
    GioiTinh CHAR(1) CHECK (GioiTinh IN ('M', 'F'))
);

--11. CHECK số tín chỉ > 0
CREATE TABLE MonHoc (
    MaMH CHAR(10) PRIMARY KEY,
    TenMH VARCHAR(100),
    SoTinChi INT CHECK (SoTinChi > 0)
);

--12. UNIQUE email
CREATE TABLE Users (
    UserID INT PRIMARY KEY,
    Username VARCHAR(30) UNIQUE,
    Email VARCHAR(50) UNIQUE
);

--13. DEFAULT ngày tạo
CREATE TABLE TaiKhoan (
    ID INT PRIMARY KEY,
    NgayTao DATE DEFAULT (CURRENT_DATE)
);

--14. CHECK lương nhân viên
CREATE TABLE NhanVien (
    ID INT AUTO_INCREMENT PRIMARY KEY,
    HoTen VARCHAR(50),
    Luong DECIMAL(10,2) CHECK (Luong >= 0)
);

--15. Tạo bảng DangKy
CREATE TABLE DangKy (
    MaSV CHAR(10),
    MaMH CHAR(10),
    NgayDangKy DATE,
    PRIMARY KEY (MaSV, MaMH),
    FOREIGN KEY (MaSV) REFERENCES SinhVien(MaSV),
    FOREIGN KEY (MaMH) REFERENCES MonHoc(MaMH)
);

--16. Bảng ChiTietHoaDon
CREATE TABLE ChiTietHoaDon (
    MaHD CHAR(10),
    MaSP CHAR(10),
    SoLuong INT,
    PRIMARY KEY (MaHD, MaSP)
);

--17. Bảng PhanCong
CREATE TABLE PhanCong (
    MaNhanVien CHAR(10),
    MaDuAn CHAR(10),
    NgayThamGia DATE,
    PRIMARY KEY (MaNhanVien, MaDuAn)
);

--18. Ràng buộc không cho ngày sinh lớn hơn ngày hiện tại
CREATE TABLE SinhVien (
    MaSV CHAR(10) PRIMARY KEY,
    HoTen VARCHAR(50),
    NgaySinh DATE CHECK (NgaySinh < CURRENT_DATE)
);

--19. Mật khẩu phải dài ≥ 6 ký tự
CREATE TABLE TaiKhoan (
    ID INT PRIMARY KEY,
    Password VARCHAR(50) CHECK (LENGTH(Password) >= 6)
);

--20. Giá sản phẩm phải >= 1000 và còn hàng phải ≥ 0
CREATE TABLE SanPham (
    MaSP CHAR(10) PRIMARY KEY,
    TenSP VARCHAR(100),
    Gia INT CHECK (Gia >= 1000),
    SoLuong INT CHECK (SoLuong >= 0)
);