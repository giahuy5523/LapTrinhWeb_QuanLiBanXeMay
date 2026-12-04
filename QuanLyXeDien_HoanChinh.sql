-- QUAN LY XE DIEN - MOT FILE SQL DUY NHAT (12/11/2026)
-- Dua tren: QuanLyXeDien_HoanChinh_KhoiTaoMoi.sql + QuanLyXeDien_BoSungAnh_DanhMuc_AnToan.sql.
-- SQL Server 2012+; ASP.NET MVC 5 + EF5 Database First.
--
-- TU DONG CHON CHE DO:
--   A. Chua co database / database trong: tao schema, procedure, du lieu demo, danh muc va anh.
--   B. Da co schema QuanLyXeDien hop le: dong bo schema, module, quyen runtime, danh muc va anh dang thieu.
--   C. Schema chua day du / co bang khong ro: DUNG, khong tu y ghi de.
--
-- KHONG DROP DATABASE, KHONG XOA DON HANG, KHONG RESET TAI KHOAN.
-- Cac nhom phan loai xe la de xuat cua do an, can xac nhan voi nhom.
-- Mot so mau xe khong co anh khop ten, khong ep gan anh sai mau.
-- Anh phai duoc copy vao Content/Img/ tren website; SQL chi luu duong dan.
-- Du lieu tai khoan va giao dich trong khoi tao moi la DEMO.
-- BAT BUOC: SSMS > Query > SQLCMD Mode; sao luu truoc khi chay tren DB dang su dung.
:ON ERROR EXIT

USE master;
GO
IF DB_ID(N'QuanLyXeDien') IS NULL
    EXEC(N'CREATE DATABASE QuanLyXeDien');
GO
USE QuanLyXeDien;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF OBJECT_ID('tempdb..#QuanLyXeDien_CheDo') IS NOT NULL DROP TABLE #QuanLyXeDien_CheDo;
CREATE TABLE #QuanLyXeDien_CheDo (CheDo varchar(12) NOT NULL);
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE schema_id = SCHEMA_ID('dbo'))
BEGIN
    INSERT #QuanLyXeDien_CheDo VALUES ('KHOI_TAO');
    PRINT N'Che do: KHOI TAO MOI.';
END
ELSE IF OBJECT_ID(N'dbo.Xe',N'U') IS NOT NULL
    AND OBJECT_ID(N'dbo.LoaiXe',N'U') IS NOT NULL
    AND OBJECT_ID(N'dbo.BienTheXe',N'U') IS NOT NULL
    AND OBJECT_ID(N'dbo.MauSac',N'U') IS NOT NULL
    AND OBJECT_ID(N'dbo.AnhXe',N'U') IS NOT NULL
    AND OBJECT_ID(N'dbo.DonHang',N'U') IS NOT NULL
    AND OBJECT_ID(N'dbo.NguoiDung',N'U') IS NOT NULL
BEGIN
    INSERT #QuanLyXeDien_CheDo VALUES ('BO_SUNG');
    PRINT N'Che do: NANG CAP SCHEMA / NGHIEP VU VA BO SUNG DANH MUC.';
END
ELSE
BEGIN
    THROW 50800,N'Database da co bang nhung schema chua day du. Dung, kiem tra sao luu va cau truc bang.',1;
END;
GO

-- ========================================================
-- PHAN A: TAO MOI (CHI CHAY NEU DB CHUA CO BANG)
-- ========================================================
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'BO_SUNG')
BEGIN
    BEGIN TRAN;
    IF EXISTS (SELECT 1 FROM (VALUES
        (N'dbo.VaiTro'),
        (N'dbo.ChiNhanh'),
        (N'dbo.NguoiDung'),
        (N'dbo.DangNhapNgoai'),
        (N'dbo.TokenTaiKhoan'),
        (N'dbo.LoaiXe'),
        (N'dbo.Xe'),
        (N'dbo.MauSac'),
        (N'dbo.BienTheXe'),
        (N'dbo.AnhXe'),
        (N'dbo.TonKho'),
        (N'dbo.KhuyenMai'),
        (N'dbo.NhaCungCap'),
        (N'dbo.PhieuNhap'),
        (N'dbo.ChiTietPhieuNhap'),
        (N'dbo.GioHang'),
        (N'dbo.ChiTietGioHang'),
        (N'dbo.DonHang'),
        (N'dbo.ChiTietDonHang'),
        (N'dbo.ThanhToan'),
        (N'dbo.LichSuDonHang'),
        (N'dbo.ChinhSachBaoHanh'),
        (N'dbo.XeBanGiao'),
        (N'dbo.PhieuBaoHanh'),
        (N'dbo.DanhGia')
    ) AS required(Name) WHERE OBJECT_ID(required.Name,N'U') IS NULL)
        THROW 50801,N'Thieu bang nen; dung nang cap de kiem tra schema.',1;
    IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE schema_id=SCHEMA_ID('dbo')
               AND (is_disabled=1 OR is_not_trusted=1))
       OR EXISTS (SELECT 1 FROM sys.check_constraints WHERE schema_id=SCHEMA_ID('dbo')
                  AND (is_disabled=1 OR is_not_trusted=1))
        THROW 50802,N'Co rang buoc dbo bi vo hieu hoa hoac chua duoc xac minh.',1;
END;
GO

-- Tuy chon bat buoc khi tao va ghi vao filtered index.
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- KHOI_TAO - batch 2/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'IF DB_NAME()<>N''QuanLyXeDien'' BEGIN ;THROW 50000,N''Sai database. Dung, khong tao bang trong database he thong.'',1; END;
IF EXISTS (SELECT 1 FROM sys.tables WHERE schema_id=SCHEMA_ID(''dbo''))
BEGIN
    ;THROW 50001,N''Database da co bang. Dung tai day, khong chay lai file 01.'',1;
END;
BEGIN TRANSACTION;
CREATE TABLE dbo.VaiTro (
 MaVaiTro int IDENTITY PRIMARY KEY, TenVaiTro varchar(20) NOT NULL UNIQUE,
 CONSTRAINT CK_VaiTro CHECK(TenVaiTro IN (''KhachHang'',''NhanVien'',''QuanTriVien'')));
CREATE TABLE dbo.ChiNhanh (
 MaChiNhanh int IDENTITY PRIMARY KEY, TenChiNhanh nvarchar(150) NOT NULL,
 DiaChi nvarchar(300) NOT NULL, DienThoai varchar(20) NULL,
 PhiGiaoHang decimal(18,0) NOT NULL DEFAULT 0 CHECK(PhiGiaoHang>=0),
 HoatDong bit NOT NULL DEFAULT 1);
CREATE TABLE dbo.NguoiDung (
 MaNguoiDung int IDENTITY PRIMARY KEY, MaVaiTro int NOT NULL REFERENCES dbo.VaiTro(MaVaiTro),
 MaChiNhanh int NULL REFERENCES dbo.ChiNhanh(MaChiNhanh),
 HoTen nvarchar(100) NOT NULL, Email nvarchar(254) NOT NULL,
 EmailChuan AS LOWER(LTRIM(RTRIM(Email))) PERSISTED,
 DienThoai varchar(20) NULL, DiaChi nvarchar(300) NULL,
 MatKhauBam varbinary(32) NULL, Salt varbinary(16) NULL,
 SoVongLap int NULL, EmailDaXacMinh bit NOT NULL DEFAULT 0,
 HoatDong bit NOT NULL DEFAULT 1, NgayTao datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
 PhienBan rowversion,
 CONSTRAINT CK_NguoiDung_Email CHECK(LEN(LTRIM(RTRIM(Email)))>3),
 CONSTRAINT CK_NguoiDung_MatKhau CHECK(
 (MatKhauBam IS NULL AND Salt IS NULL AND SoVongLap IS NULL) OR
 (MatKhauBam IS NOT NULL AND DATALENGTH(MatKhauBam)=32 AND Salt IS NOT NULL AND DATALENGTH(Salt)=16 AND SoVongLap IS NOT NULL AND SoVongLap>=100000)));
CREATE UNIQUE INDEX UX_NguoiDung_Email ON dbo.NguoiDung(EmailChuan);
CREATE TABLE dbo.DangNhapNgoai (
 MaDangNhapNgoai int IDENTITY PRIMARY KEY,
 MaNguoiDung int NOT NULL REFERENCES dbo.NguoiDung(MaNguoiDung),
 NhaCungCap varchar(20) NOT NULL CHECK(NhaCungCap=''Google''),
 DinhDanhNgoai varchar(255) NOT NULL, UNIQUE(NhaCungCap,DinhDanhNgoai));
CREATE TABLE dbo.TokenTaiKhoan (
 MaToken int IDENTITY PRIMARY KEY, MaNguoiDung int NOT NULL REFERENCES dbo.NguoiDung(MaNguoiDung),
 LoaiToken varchar(20) NOT NULL CHECK(LoaiToken IN (''DatLaiMatKhau'',''XacMinhEmail'')),
 TokenBam binary(32) NOT NULL UNIQUE, HetHanLuc datetime2(0) NOT NULL,
 DaDungLuc datetime2(0) NULL, NgayTao datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
 CHECK(HetHanLuc>NgayTao), CHECK(DaDungLuc IS NULL OR DaDungLuc>=NgayTao));
CREATE TABLE dbo.LoaiXe (
 MaLoaiXe int IDENTITY PRIMARY KEY, TenLoaiXe nvarchar(100) NOT NULL UNIQUE,
 HoatDong bit NOT NULL DEFAULT 1);
CREATE TABLE dbo.Xe (
 MaXe int IDENTITY PRIMARY KEY, MaLoaiXe int NOT NULL REFERENCES dbo.LoaiXe(MaLoaiXe),
 TenXe nvarchar(150) NOT NULL UNIQUE, Slug varchar(160) NOT NULL UNIQUE,
 ThuongHieu nvarchar(50) NOT NULL DEFAULT N''VinFast'',
 GiaNiemYet decimal(18,0) NOT NULL CHECK(GiaNiemYet>0),
 MoTa nvarchar(max) NULL, ThongSo nvarchar(max) NULL,
 UrlNguon nvarchar(500) NULL, NgayDoiChieu date NULL,
 HoatDong bit NOT NULL DEFAULT 1, NoiBat bit NOT NULL DEFAULT 0,
 NgayTao datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME(), PhienBan rowversion);
CREATE INDEX IX_Xe_Loai ON dbo.Xe(MaLoaiXe,HoatDong);
CREATE TABLE dbo.MauSac (
 MaMau int IDENTITY PRIMARY KEY, TenMau nvarchar(60) NOT NULL UNIQUE,
 MaHex varchar(7) NULL);
CREATE TABLE dbo.BienTheXe (
 MaBienThe int IDENTITY PRIMARY KEY, MaXe int NOT NULL REFERENCES dbo.Xe(MaXe),
 MaMau int NOT NULL REFERENCES dbo.MauSac(MaMau),
 SKU varchar(60) NOT NULL UNIQUE, HoatDong bit NOT NULL DEFAULT 1,
 UNIQUE(MaXe,MaMau));
CREATE TABLE dbo.AnhXe (
 MaAnh int IDENTITY PRIMARY KEY, MaXe int NOT NULL REFERENCES dbo.Xe(MaXe),
 MaBienThe int NULL, DuongDan nvarchar(500) NOT NULL, MoTaAnh nvarchar(150) NULL,
 ThuTu int NOT NULL DEFAULT 0 CHECK(ThuTu>=0), AnhChinh bit NOT NULL DEFAULT 0);
ALTER TABLE dbo.BienTheXe ADD CONSTRAINT UQ_BienThe_Xe UNIQUE(MaBienThe,MaXe);
ALTER TABLE dbo.AnhXe ADD CONSTRAINT FK_Anh_BienThe FOREIGN KEY(MaBienThe,MaXe)
 REFERENCES dbo.BienTheXe(MaBienThe,MaXe);
CREATE UNIQUE INDEX UX_Anh_Chinh ON dbo.AnhXe(MaXe) WHERE AnhChinh=1;
CREATE TABLE dbo.TonKho (
 MaTonKho int IDENTITY PRIMARY KEY, MaChiNhanh int NOT NULL REFERENCES dbo.ChiNhanh(MaChiNhanh),
 MaBienThe int NOT NULL REFERENCES dbo.BienTheXe(MaBienThe),
 SoLuongTon int NOT NULL DEFAULT 0, SoLuongGiu int NOT NULL DEFAULT 0,
 PhienBan rowversion, UNIQUE(MaChiNhanh,MaBienThe),
 CHECK(SoLuongTon>=0 AND SoLuongGiu>=0 AND SoLuongGiu<=SoLuongTon));
CREATE TABLE dbo.KhuyenMai (
 MaKhuyenMai int IDENTITY PRIMARY KEY, MaXe int NOT NULL REFERENCES dbo.Xe(MaXe),
 TenKhuyenMai nvarchar(150) NOT NULL,
 KieuGiam varchar(10) NOT NULL CHECK(KieuGiam IN (''PhanTram'',''SoTien'')),
 GiaTri decimal(18,2) NOT NULL, BatDau datetime2(0) NOT NULL, KetThuc datetime2(0) NOT NULL,
 HoatDong bit NOT NULL DEFAULT 1, CHECK(KetThuc>BatDau),
 CHECK(GiaTri>0 AND ((KieuGiam=''PhanTram'' AND GiaTri<=100) OR KieuGiam=''SoTien'')));
CREATE INDEX IX_KhuyenMai_Xe ON dbo.KhuyenMai(MaXe,BatDau,KetThuc);
CREATE TABLE dbo.NhaCungCap (
 MaNhaCungCap int IDENTITY PRIMARY KEY, TenNhaCungCap nvarchar(150) NOT NULL,
 DiaChi nvarchar(300) NULL, DienThoai varchar(20) NULL, Email nvarchar(254) NULL,
 HoatDong bit NOT NULL DEFAULT 1);
CREATE TABLE dbo.PhieuNhap (
 MaPhieuNhap int IDENTITY PRIMARY KEY, MaChiNhanh int NOT NULL REFERENCES dbo.ChiNhanh(MaChiNhanh),
 MaNhaCungCap int NOT NULL REFERENCES dbo.NhaCungCap(MaNhaCungCap),
 NguoiLap int NOT NULL REFERENCES dbo.NguoiDung(MaNguoiDung),
 TrangThai varchar(10) NOT NULL DEFAULT ''Nhap'' CHECK(TrangThai IN (''Nhap'',''DaNhap'')),
 NgayLap datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME(), NgayNhap datetime2(0) NULL,
 GhiChu nvarchar(500) NULL,
 CHECK((TrangThai=''Nhap'' AND NgayNhap IS NULL) OR (TrangThai=''DaNhap'' AND NgayNhap IS NOT NULL)));
CREATE TABLE dbo.ChiTietPhieuNhap (
 MaChiTietNhap int IDENTITY PRIMARY KEY, MaPhieuNhap int NOT NULL REFERENCES dbo.PhieuNhap(MaPhieuNhap),
 MaBienThe int NOT NULL REFERENCES dbo.BienTheXe(MaBienThe),
 SoLuong int NOT NULL CHECK(SoLuong>0), DonGiaNhap decimal(18,0) NOT NULL CHECK(DonGiaNhap>=0),
 ThanhTien AS CONVERT(decimal(18,0),SoLuong*DonGiaNhap) PERSISTED,
 UNIQUE(MaPhieuNhap,MaBienThe));
CREATE TABLE dbo.GioHang (
 MaGioHang int IDENTITY PRIMARY KEY, MaNguoiDung int NOT NULL UNIQUE REFERENCES dbo.NguoiDung(MaNguoiDung),
 MaChiNhanh int NOT NULL REFERENCES dbo.ChiNhanh(MaChiNhanh));
CREATE TABLE dbo.ChiTietGioHang (
 MaChiTietGio int IDENTITY PRIMARY KEY, MaGioHang int NOT NULL REFERENCES dbo.GioHang(MaGioHang),
 MaBienThe int NOT NULL REFERENCES dbo.BienTheXe(MaBienThe),
 SoLuong int NOT NULL CHECK(SoLuong>0), UNIQUE(MaGioHang,MaBienThe));
CREATE TABLE dbo.DonHang (
 MaDonHang int IDENTITY PRIMARY KEY, MaKhachHang int NOT NULL REFERENCES dbo.NguoiDung(MaNguoiDung),
 MaChiNhanh int NOT NULL REFERENCES dbo.ChiNhanh(MaChiNhanh),
 TenNguoiNhan nvarchar(100) NOT NULL, DienThoaiNhan varchar(20) NOT NULL,
 HinhThucNhan varchar(15) NOT NULL CHECK(HinhThucNhan IN (''TaiCuaHang'',''GiaoTanNoi'')),
 DiaChiNhan nvarchar(300) NULL,
 TrangThai varchar(15) NOT NULL DEFAULT ''ChoXacNhan''
 CHECK(TrangThai IN (''ChoXacNhan'',''DaXacNhan'',''DangGiao'',''HoanTat'',''DaHuy'')),
 TienHang decimal(18,0) NOT NULL CHECK(TienHang>=0),
 PhiGiaoHang decimal(18,0) NOT NULL CHECK(PhiGiaoHang>=0),
 TongThanhToan AS CONVERT(decimal(18,0),TienHang+PhiGiaoHang) PERSISTED,
 NgayDat datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME(), NgayHoanTat datetime2(0) NULL,
 GhiChu nvarchar(500) NULL, PhienBan rowversion,
 CHECK(LEN(LTRIM(RTRIM(TenNguoiNhan)))>0 AND LEN(LTRIM(RTRIM(DienThoaiNhan)))>=8),
 CHECK((HinhThucNhan=''TaiCuaHang'' AND PhiGiaoHang=0) OR
 (HinhThucNhan=''GiaoTanNoi'' AND DiaChiNhan IS NOT NULL AND LEN(LTRIM(RTRIM(DiaChiNhan)))>0)),
 CHECK((TrangThai=''HoanTat'' AND NgayHoanTat IS NOT NULL AND NgayHoanTat>=NgayDat) OR
 (TrangThai<>''HoanTat'' AND NgayHoanTat IS NULL)));
CREATE INDEX IX_DonHang_Khach ON dbo.DonHang(MaKhachHang,NgayDat);
CREATE INDEX IX_DonHang_ThongKe ON dbo.DonHang(TrangThai,NgayHoanTat,MaChiNhanh);
CREATE TABLE dbo.ChiTietDonHang (
 MaChiTietDon int IDENTITY PRIMARY KEY, MaDonHang int NOT NULL REFERENCES dbo.DonHang(MaDonHang),
 MaBienThe int NOT NULL REFERENCES dbo.BienTheXe(MaBienThe),
 MaKhuyenMai int NULL REFERENCES dbo.KhuyenMai(MaKhuyenMai),
 TenXeLucMua nvarchar(150) NOT NULL, MauLucMua nvarchar(60) NOT NULL,
 SoLuong int NOT NULL CHECK(SoLuong>0), GiaGoc decimal(18,0) NOT NULL CHECK(GiaGoc>0),
 GiamMoiXe decimal(18,0) NOT NULL CHECK(GiamMoiXe>=0),
 DonGia AS CONVERT(decimal(18,0),GiaGoc-GiamMoiXe) PERSISTED,
 ThanhTien AS CONVERT(decimal(18,0),(GiaGoc-GiamMoiXe)*SoLuong) PERSISTED,
 CHECK(GiamMoiXe<=GiaGoc), UNIQUE(MaDonHang,MaBienThe));
CREATE TABLE dbo.ThanhToan (
 MaThanhToan int IDENTITY PRIMARY KEY, MaDonHang int NOT NULL UNIQUE REFERENCES dbo.DonHang(MaDonHang),
 TrangThai varchar(20) NOT NULL DEFAULT ''ChuaThanhToan''
 CHECK(TrangThai IN (''ChuaThanhToan'',''ThanhCong'',''DaHoanTien'')),
 SoTien decimal(18,0) NOT NULL CHECK(SoTien>=0), NgayThanhToan datetime2(0) NULL,
 NgayHoanTien datetime2(0) NULL, LaMoPhong bit NOT NULL DEFAULT 1 CHECK(LaMoPhong=1),
 CHECK((TrangThai=''ChuaThanhToan'' AND NgayThanhToan IS NULL AND NgayHoanTien IS NULL) OR
 (TrangThai=''ThanhCong'' AND NgayThanhToan IS NOT NULL AND NgayHoanTien IS NULL) OR
 (TrangThai=''DaHoanTien'' AND NgayThanhToan IS NOT NULL AND NgayHoanTien IS NOT NULL AND NgayHoanTien>=NgayThanhToan)));
CREATE TABLE dbo.LichSuDonHang (
 MaLichSu int IDENTITY PRIMARY KEY, MaDonHang int NOT NULL REFERENCES dbo.DonHang(MaDonHang),
 TrangThaiCu varchar(15) NULL, TrangThaiMoi varchar(15) NOT NULL,
 NguoiThucHien int NOT NULL REFERENCES dbo.NguoiDung(MaNguoiDung),
 ThoiDiem datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME(), LyDo nvarchar(500) NULL);
CREATE TABLE dbo.ChinhSachBaoHanh (
 MaChinhSach int IDENTITY PRIMARY KEY, MaXe int NOT NULL REFERENCES dbo.Xe(MaXe),
 TenChinhSach nvarchar(150) NOT NULL, SoThang int NOT NULL CHECK(SoThang>0),
 SoKmToiDa int NULL CHECK(SoKmToiDa>0), NoiDung nvarchar(max) NULL,
 HoatDong bit NOT NULL DEFAULT 1);
CREATE UNIQUE INDEX UX_BaoHanh_Xe ON dbo.ChinhSachBaoHanh(MaXe) WHERE HoatDong=1;
CREATE TABLE dbo.XeBanGiao (
 MaXeBanGiao int IDENTITY PRIMARY KEY, MaChiTietDon int NOT NULL REFERENCES dbo.ChiTietDonHang(MaChiTietDon),
 SoThuTu int NOT NULL CHECK(SoThuTu>0), SoKhung varchar(50) NOT NULL UNIQUE,
 SoMay varchar(50) NULL, NgayBanGiao datetime2(0) NOT NULL,
 NguoiBanGiao int NOT NULL REFERENCES dbo.NguoiDung(MaNguoiDung),
 MaChinhSach int NULL REFERENCES dbo.ChinhSachBaoHanh(MaChinhSach),
 TenChinhSachLucGiao nvarchar(150) NULL, SoThangBaoHanh int NULL,
 SoKmBaoHanh int NULL, NoiDungBaoHanhLucGiao nvarchar(max) NULL,
 HetHanBaoHanh date NULL, UNIQUE(MaChiTietDon,SoThuTu),
 CHECK(LEN(LTRIM(RTRIM(SoKhung)))>0), CHECK(SoMay IS NULL OR LEN(LTRIM(RTRIM(SoMay)))>0),
 CHECK((MaChinhSach IS NULL AND SoThangBaoHanh IS NULL AND HetHanBaoHanh IS NULL) OR
 (MaChinhSach IS NOT NULL AND SoThangBaoHanh>0 AND TenChinhSachLucGiao IS NOT NULL
 AND HetHanBaoHanh>=CONVERT(date,NgayBanGiao))));
CREATE UNIQUE INDEX UX_XeBanGiao_SoMay ON dbo.XeBanGiao(SoMay) WHERE SoMay IS NOT NULL;
CREATE TABLE dbo.PhieuBaoHanh (
 MaPhieuBaoHanh int IDENTITY PRIMARY KEY, MaXeBanGiao int NOT NULL REFERENCES dbo.XeBanGiao(MaXeBanGiao),
 MaChiNhanh int NOT NULL REFERENCES dbo.ChiNhanh(MaChiNhanh),
 NguoiTiepNhan int NOT NULL REFERENCES dbo.NguoiDung(MaNguoiDung),
 NgayTiepNhan datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
 SoKmHienTai int NULL CHECK(SoKmHienTai>=0), MoTaLoi nvarchar(1000) NOT NULL,
 TrangThai varchar(15) NOT NULL DEFAULT ''TiepNhan'' CHECK(TrangThai IN (''TiepNhan'',''DangXuLy'',''HoanTat'',''TuChoi'')),
 KetQua nvarchar(1000) NULL, NgayKetThuc datetime2(0) NULL,
 CHECK(NgayKetThuc IS NULL OR NgayKetThuc>=NgayTiepNhan));
CREATE TABLE dbo.DanhGia (
 MaDanhGia int IDENTITY PRIMARY KEY, MaKhachHang int NOT NULL REFERENCES dbo.NguoiDung(MaNguoiDung),
 MaXe int NOT NULL REFERENCES dbo.Xe(MaXe), SoSao int NOT NULL CHECK(SoSao BETWEEN 1 AND 5),
 NoiDung nvarchar(2000) NULL, HienThi bit NOT NULL DEFAULT 1,
 NgayDanhGia datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME(), UNIQUE(MaKhachHang,MaXe));
COMMIT;';
END;
GO

-- KHOI_TAO - batch 3/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'PRINT N''Da tao schema. Tiep tuc file 02.'';';
END;
GO

-- KHOI_TAO - batch 4/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'-- 02_NghiepVu.sql
-- ============================================================
USE QuanLyXeDien;';
END;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'CREATE FUNCTION dbo.fn_CoQuyenChiNhanh(@NguoiDung int,@ChiNhanh int)
RETURNS bit AS
BEGIN
 DECLARE @OK bit=0;
 IF EXISTS(SELECT 1 FROM dbo.NguoiDung n JOIN dbo.VaiTro v ON v.MaVaiTro=n.MaVaiTro
 WHERE n.MaNguoiDung=@NguoiDung AND n.HoatDong=1
 AND (v.TenVaiTro=''QuanTriVien'' OR (v.TenVaiTro=''NhanVien'' AND n.MaChiNhanh=@ChiNhanh))) SET @OK=1;
 RETURN @OK;
END;';
IF OBJECT_ID(N'dbo.fn_CoQuyenChiNhanh',N'FN') IS NOT NULL
    SET @Module=STUFF(@Module,1,6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'CREATE VIEW dbo.v_GiaXeHienTai AS
SELECT x.MaXe,x.TenXe,x.GiaNiemYet,k.MaKhuyenMai,
 CONVERT(decimal(18,0),x.GiaNiemYet-CASE WHEN k.MaKhuyenMai IS NULL THEN 0
 WHEN k.KieuGiam=''PhanTram'' THEN ROUND(x.GiaNiemYet*k.GiaTri/100,0)
 WHEN k.GiaTri>x.GiaNiemYet THEN x.GiaNiemYet ELSE k.GiaTri END) AS GiaBan
FROM dbo.Xe x LEFT JOIN dbo.KhuyenMai k ON k.MaXe=x.MaXe AND k.HoatDong=1
 AND k.BatDau<=SYSUTCDATETIME() AND SYSUTCDATETIME()<k.KetThuc;';
IF OBJECT_ID(N'dbo.v_GiaXeHienTai',N'V') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE VIEW dbo.v_GiaXeHienTai',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'CREATE VIEW dbo.v_TonKhoKhaDung AS
SELECT t.MaTonKho,t.MaChiNhanh,t.MaBienThe,b.MaXe,b.MaMau,t.SoLuongTon,t.SoLuongGiu,
 t.SoLuongTon-t.SoLuongGiu AS SoLuongCoTheBan FROM dbo.TonKho t
 JOIN dbo.BienTheXe b ON b.MaBienThe=t.MaBienThe;';
IF OBJECT_ID(N'dbo.v_TonKhoKhaDung',N'V') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE VIEW dbo.v_TonKhoKhaDung',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'CREATE VIEW dbo.v_DoanhThuNgay AS
SELECT d.MaChiNhanh,CONVERT(date,DATEADD(hour,7,d.NgayHoanTat)) AS NgayVietNam,
 COUNT_BIG(*) AS SoDon,SUM(d.TienHang) AS DoanhThuXe,
 SUM(d.PhiGiaoHang) AS PhiGiaoHang,SUM(d.TongThanhToan) AS TongThu
FROM dbo.DonHang d JOIN dbo.ThanhToan t ON t.MaDonHang=d.MaDonHang
WHERE d.TrangThai=''HoanTat'' AND t.TrangThai=''ThanhCong''
GROUP BY d.MaChiNhanh,CONVERT(date,DATEADD(hour,7,d.NgayHoanTat));';
IF OBJECT_ID(N'dbo.v_DoanhThuNgay',N'V') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE VIEW dbo.v_DoanhThuNgay',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'/* Khoa tren dong Xe de hai transaction khong tao khuyen mai trung lich.
   Deadlock 1205 co the xay ra khi sua nhieu xe: rollback va thu lai transaction. */
CREATE TRIGGER dbo.tr_KhuyenMai_KhongTrung ON dbo.KhuyenMai AFTER INSERT,UPDATE AS
BEGIN
 SET NOCOUNT ON;
 UPDATE x SET TenXe=x.TenXe FROM dbo.Xe x JOIN
 (SELECT MaXe FROM inserted UNION SELECT MaXe FROM deleted) a ON a.MaXe=x.MaXe;
 IF EXISTS(SELECT 1 FROM dbo.KhuyenMai a JOIN dbo.KhuyenMai b WITH(UPDLOCK,HOLDLOCK)
 ON a.MaXe=b.MaXe AND a.MaKhuyenMai<b.MaKhuyenMai
 AND a.BatDau<b.KetThuc AND b.BatDau<a.KetThuc
 WHERE a.HoatDong=1 AND b.HoatDong=1
 AND a.MaXe IN(SELECT MaXe FROM inserted))
 BEGIN ;THROW 50010,N''Khuyen mai dang hoat dong bi trung khoang thoi gian.'',1; END;
END;';
IF OBJECT_ID(N'dbo.tr_KhuyenMai_KhongTrung',N'TR') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE TRIGGER dbo.tr_KhuyenMai_KhongTrung',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'CREATE TRIGGER dbo.tr_NguoiDung_VaiTro ON dbo.NguoiDung AFTER INSERT,UPDATE AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM inserted i JOIN dbo.VaiTro v ON i.MaVaiTro=v.MaVaiTro
 WHERE (v.TenVaiTro=''NhanVien'' AND i.MaChiNhanh IS NULL)
 OR (v.TenVaiTro<>''NhanVien'' AND i.MaChiNhanh IS NOT NULL))
 BEGIN ;THROW 50011,N''Nhan vien phai thuoc mot chi nhanh; tai khoan khac de chi nhanh NULL.'',1; END;
END;';
IF OBJECT_ID(N'dbo.tr_NguoiDung_VaiTro',N'TR') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE TRIGGER dbo.tr_NguoiDung_VaiTro',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'CREATE TRIGGER dbo.tr_DanhGia_DaMua ON dbo.DanhGia AFTER INSERT,UPDATE AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM inserted i WHERE NOT EXISTS(
 SELECT 1 FROM dbo.DonHang d JOIN dbo.ChiTietDonHang c ON c.MaDonHang=d.MaDonHang
 JOIN dbo.BienTheXe b ON b.MaBienThe=c.MaBienThe
 WHERE d.MaKhachHang=i.MaKhachHang AND d.TrangThai=''HoanTat'' AND b.MaXe=i.MaXe))
 BEGIN ;THROW 50012,N''Chi khach da mua xe trong don hoan tat moi duoc danh gia.'',1; END;
END;';
IF OBJECT_ID(N'dbo.tr_DanhGia_DaMua',N'TR') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE TRIGGER dbo.tr_DanhGia_DaMua',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'CREATE PROCEDURE dbo.usp_NhapKho @MaPhieuNhap int,@NguoiThucHien int AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @CN int,@TT varchar(10);
 SELECT @CN=MaChiNhanh,@TT=TrangThai FROM dbo.PhieuNhap WITH(UPDLOCK,HOLDLOCK) WHERE MaPhieuNhap=@MaPhieuNhap;
 IF @CN IS NULL OR dbo.fn_CoQuyenChiNhanh(@NguoiThucHien,@CN)=0
 BEGIN ;THROW 50100,N''Phieu nhap khong ton tai hoac khong co quyen.'',1; END;
 IF @TT=''DaNhap'' BEGIN COMMIT; RETURN; END;
 IF NOT EXISTS(SELECT 1 FROM dbo.ChiNhanh WHERE MaChiNhanh=@CN AND HoatDong=1)
 OR NOT EXISTS(SELECT 1 FROM dbo.PhieuNhap p JOIN dbo.NhaCungCap n ON n.MaNhaCungCap=p.MaNhaCungCap
 WHERE p.MaPhieuNhap=@MaPhieuNhap AND n.HoatDong=1)
 BEGIN ;THROW 50101,N''Chi nhanh hoac nha cung cap da ngung hoat dong.'',1; END;
 IF NOT EXISTS(SELECT 1 FROM dbo.ChiTietPhieuNhap WITH(UPDLOCK,HOLDLOCK) WHERE MaPhieuNhap=@MaPhieuNhap)
 BEGIN ;THROW 50102,N''Phieu nhap chua co chi tiet.'',1; END;
 INSERT dbo.TonKho(MaChiNhanh,MaBienThe)
 SELECT @CN,c.MaBienThe FROM dbo.ChiTietPhieuNhap c WHERE c.MaPhieuNhap=@MaPhieuNhap
 AND NOT EXISTS(SELECT 1 FROM dbo.TonKho WITH(UPDLOCK,HOLDLOCK) WHERE MaChiNhanh=@CN AND MaBienThe=c.MaBienThe);
 UPDATE t SET SoLuongTon=t.SoLuongTon+c.SoLuong FROM dbo.TonKho t
 JOIN dbo.ChiTietPhieuNhap c ON c.MaBienThe=t.MaBienThe
 WHERE t.MaChiNhanh=@CN AND c.MaPhieuNhap=@MaPhieuNhap;
 UPDATE dbo.PhieuNhap SET TrangThai=''DaNhap'',NgayNhap=SYSUTCDATETIME() WHERE MaPhieuNhap=@MaPhieuNhap;
 COMMIT;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH;
END;';
IF OBJECT_ID(N'dbo.usp_NhapKho',N'P') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE PROCEDURE dbo.usp_NhapKho',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'/* Chi tiet cua phieu da nhap phai bat bien. Tao/sua phieu Nhap bang EF transaction,
   khoa dong PhieuNhap truoc khi sua chi tiet. */
CREATE TRIGGER dbo.tr_ChiTietNhap_Khoa ON dbo.ChiTietPhieuNhap AFTER INSERT,UPDATE,DELETE AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM dbo.PhieuNhap p WITH(UPDLOCK,HOLDLOCK)
 WHERE p.TrangThai=''DaNhap'' AND p.MaPhieuNhap IN
 (SELECT MaPhieuNhap FROM inserted UNION SELECT MaPhieuNhap FROM deleted))
 BEGIN ;THROW 50103,N''Khong sua chi tiet phieu da nhap kho.'',1; END;
END;';
IF OBJECT_ID(N'dbo.tr_ChiTietNhap_Khoa',N'TR') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE TRIGGER dbo.tr_ChiTietNhap_Khoa',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- KHOI_TAO - batch 14/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
    EXEC sys.sp_executesql N'CREATE PROCEDURE dbo.usp_DatHang AS RETURN;';
GO

-- Dung cung mot dinh nghia cho KHOI_TAO va BO_SUNG; ALTER giu quyen hien co.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
EXEC sys.sp_executesql N'ALTER PROCEDURE dbo.usp_DatHang
 @MaKhachHang int,@TenNguoiNhan nvarchar(100),@DienThoai varchar(20),
 @HinhThucNhan varchar(15),@DiaChi nvarchar(300)=NULL,@GhiChu nvarchar(500)=NULL,
 @MaChiNhanhXacNhan int,@PhiGiaoXacNhan decimal(18,0),@GioXacNhan xml AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @Gio int,@CN int,@Don int,@Phi decimal(18,0),@Ngay datetime2(0)=SYSUTCDATETIME();
 IF NOT EXISTS(SELECT 1 FROM dbo.NguoiDung n WITH(UPDLOCK,HOLDLOCK) JOIN dbo.VaiTro v ON v.MaVaiTro=n.MaVaiTro
 WHERE n.MaNguoiDung=@MaKhachHang AND n.HoatDong=1 AND v.TenVaiTro=''KhachHang'')
 BEGIN ;THROW 50200,N''Can tai khoan khach hang dang hoat dong.'',1; END;
 SELECT @Gio=MaGioHang,@CN=MaChiNhanh FROM dbo.GioHang WITH(UPDLOCK,HOLDLOCK) WHERE MaNguoiDung=@MaKhachHang;
 IF @Gio IS NULL OR NOT EXISTS(SELECT 1 FROM dbo.ChiTietGioHang WITH(UPDLOCK,HOLDLOCK) WHERE MaGioHang=@Gio)
 BEGIN ;THROW 50201,N''Gio hang rong.'',1; END;
 IF @HinhThucNhan IS NULL OR @HinhThucNhan NOT IN (''TaiCuaHang'',''GiaoTanNoi'')
 OR @TenNguoiNhan IS NULL OR LEN(LTRIM(RTRIM(@TenNguoiNhan)))=0
 OR @DienThoai IS NULL OR LEN(LTRIM(RTRIM(@DienThoai)))<8
 OR (@HinhThucNhan=''GiaoTanNoi'' AND (@DiaChi IS NULL OR LEN(LTRIM(RTRIM(@DiaChi)))=0))
 BEGIN ;THROW 50202,N''Thong tin nhan xe khong hop le.'',1; END;
 SELECT @Phi=CASE WHEN @HinhThucNhan=''TaiCuaHang'' THEN 0 ELSE PhiGiaoHang END
 FROM dbo.ChiNhanh WITH(HOLDLOCK) WHERE MaChiNhanh=@CN AND HoatDong=1;
 IF @Phi IS NULL BEGIN ;THROW 50203,N''Chi nhanh da ngung hoat dong.'',1; END;
 DECLARE @Hang TABLE(MaBienThe int PRIMARY KEY,SL int,TenXe nvarchar(150),Mau nvarchar(60),Gia decimal(18,0),Giam decimal(18,0),KM int);
 INSERT @Hang SELECT c.MaBienThe,c.SoLuong,x.TenXe,m.TenMau,x.GiaNiemYet,
 CONVERT(decimal(18,0),CASE WHEN k.MaKhuyenMai IS NULL THEN 0
 WHEN k.KieuGiam=''PhanTram'' THEN ROUND(x.GiaNiemYet*k.GiaTri/100,0)
 WHEN k.GiaTri>x.GiaNiemYet THEN x.GiaNiemYet ELSE k.GiaTri END),k.MaKhuyenMai
 FROM dbo.ChiTietGioHang c WITH(UPDLOCK,HOLDLOCK)
 JOIN dbo.BienTheXe b WITH(HOLDLOCK) ON b.MaBienThe=c.MaBienThe AND b.HoatDong=1
 JOIN dbo.Xe x WITH(HOLDLOCK) ON x.MaXe=b.MaXe AND x.HoatDong=1
 JOIN dbo.LoaiXe l WITH(HOLDLOCK) ON l.MaLoaiXe=x.MaLoaiXe AND l.HoatDong=1
 JOIN dbo.MauSac m ON m.MaMau=b.MaMau
 LEFT JOIN dbo.KhuyenMai k WITH(HOLDLOCK) ON k.MaXe=x.MaXe AND k.HoatDong=1 AND k.BatDau<=@Ngay AND @Ngay<k.KetThuc
 WHERE c.MaGioHang=@Gio;
 IF (SELECT COUNT(*) FROM @Hang)<>(SELECT COUNT(*) FROM dbo.ChiTietGioHang WHERE MaGioHang=@Gio)
 BEGIN ;THROW 50204,N''Co xe hoac mau da ngung ban.'',1; END;
 DECLARE @SoDong int=(SELECT COUNT(*) FROM @Hang);
 DECLARE @DaXacNhan TABLE(MaBienThe int,SL int,DonGia decimal(18,0));
 INSERT @DaXacNhan(MaBienThe,SL,DonGia)
 SELECT d.value(''@MaBienThe'',''int''),d.value(''@SoLuong'',''int''),d.value(''@DonGia'',''decimal(18,0)'')
 FROM @GioXacNhan.nodes(''/GioHang/Dong'') AS g(d);
 IF @MaChiNhanhXacNhan IS NULL OR @MaChiNhanhXacNhan<>@CN
 OR @PhiGiaoXacNhan IS NULL OR @PhiGiaoXacNhan<>@Phi
 OR (SELECT COUNT(*) FROM @DaXacNhan)<>@SoDong
 OR EXISTS(SELECT MaBienThe,SL,Gia-Giam FROM @Hang EXCEPT SELECT MaBienThe,SL,DonGia FROM @DaXacNhan)
 BEGIN ;THROW 50206,N''Giỏ hàng, giá hoặc phí giao đã thay đổi. Vui lòng kiểm tra và xác nhận lại.'',1; END;
 UPDATE t WITH(UPDLOCK) SET SoLuongGiu=t.SoLuongGiu+h.SL FROM dbo.TonKho t
 JOIN @Hang h ON h.MaBienThe=t.MaBienThe
 WHERE t.MaChiNhanh=@CN AND t.SoLuongTon-t.SoLuongGiu>=h.SL;
 IF @@ROWCOUNT<>@SoDong BEGIN ;THROW 50205,N''Khong du xe tai chi nhanh da chon.'',1; END;
 INSERT dbo.DonHang(MaKhachHang,MaChiNhanh,TenNguoiNhan,DienThoaiNhan,HinhThucNhan,DiaChiNhan,TienHang,PhiGiaoHang,NgayDat,GhiChu)
 SELECT @MaKhachHang,@CN,@TenNguoiNhan,@DienThoai,@HinhThucNhan,@DiaChi,SUM((Gia-Giam)*SL),@Phi,@Ngay,@GhiChu FROM @Hang;
 SET @Don=CONVERT(int,SCOPE_IDENTITY());
 INSERT dbo.ChiTietDonHang(MaDonHang,MaBienThe,MaKhuyenMai,TenXeLucMua,MauLucMua,SoLuong,GiaGoc,GiamMoiXe)
 SELECT @Don,MaBienThe,KM,TenXe,Mau,SL,Gia,Giam FROM @Hang;
 INSERT dbo.ThanhToan(MaDonHang,SoTien) SELECT @Don,TongThanhToan FROM dbo.DonHang WHERE MaDonHang=@Don;
 INSERT dbo.LichSuDonHang(MaDonHang,TrangThaiMoi,NguoiThucHien) VALUES(@Don,''ChoXacNhan'',@MaKhachHang);
 DELETE dbo.ChiTietGioHang WHERE MaGioHang=@Gio;
 COMMIT;
 SELECT @Don AS MaDonHang;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH;
END;';
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'CREATE PROCEDURE dbo.usp_ThanhToanMoPhong @MaDonHang int,@NguoiThucHien int AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @CN int,@Khach int,@TT varchar(15);
 SELECT @CN=MaChiNhanh,@Khach=MaKhachHang,@TT=TrangThai FROM dbo.DonHang WITH(UPDLOCK,HOLDLOCK) WHERE MaDonHang=@MaDonHang;
 IF @CN IS NULL OR NOT EXISTS(SELECT 1 FROM dbo.NguoiDung WHERE MaNguoiDung=@NguoiThucHien AND HoatDong=1)
 OR dbo.fn_CoQuyenChiNhanh(@NguoiThucHien,@CN)=0
 BEGIN ;THROW 50300,N''Khong co quyen thanh toan don nay.'',1; END;
 IF @TT IS NULL OR @TT NOT IN (''ChoXacNhan'',''DaXacNhan'',''DangGiao'') BEGIN ;THROW 50301,N''Trạng thái đơn không cho phép xác nhận thanh toán.'',1; END;
 UPDATE dbo.ThanhToan SET TrangThai=''ThanhCong'',NgayThanhToan=SYSUTCDATETIME()
 WHERE MaDonHang=@MaDonHang AND TrangThai=''ChuaThanhToan'';
 IF @@ROWCOUNT<>1 BEGIN ;THROW 50302,N''Khong con khoan thanh toan cho xac nhan.'',1; END;
 COMMIT;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH;
END;';
IF OBJECT_ID(N'dbo.usp_ThanhToanMoPhong',N'P') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE PROCEDURE dbo.usp_ThanhToanMoPhong',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- QA-02: migrate in place; existing rows remain confirmed and keep their warranty links.
BEGIN TRAN;
IF COL_LENGTH('dbo.XeBanGiao','TrangThai') IS NULL
BEGIN
 IF OBJECT_ID('dbo.LichSuXeBanGiao','U') IS NOT NULL
  THROW 50600,N'QA-02: unexpected partial schema.',1;

 DECLARE @Khung sysname,@ViTri sysname;
 SELECT @Khung=k.name FROM sys.key_constraints k
 JOIN sys.index_columns i ON i.object_id=k.parent_object_id AND i.index_id=k.unique_index_id AND i.key_ordinal=1
 WHERE k.parent_object_id=OBJECT_ID('dbo.XeBanGiao') AND k.type='UQ'
 AND COL_NAME(i.object_id,i.column_id)='SoKhung'
 AND NOT EXISTS(SELECT 1 FROM sys.index_columns j WHERE j.object_id=i.object_id AND j.index_id=i.index_id AND j.key_ordinal>1);
 SELECT @ViTri=k.name FROM sys.key_constraints k
 JOIN sys.index_columns i ON i.object_id=k.parent_object_id AND i.index_id=k.unique_index_id AND i.key_ordinal=1
 JOIN sys.index_columns j ON j.object_id=i.object_id AND j.index_id=i.index_id AND j.key_ordinal=2
 WHERE k.parent_object_id=OBJECT_ID('dbo.XeBanGiao') AND k.type='UQ'
 AND COL_NAME(i.object_id,i.column_id)='MaChiTietDon' AND COL_NAME(j.object_id,j.column_id)='SoThuTu'
 AND NOT EXISTS(SELECT 1 FROM sys.index_columns x WHERE x.object_id=i.object_id AND x.index_id=i.index_id AND x.key_ordinal>2);
 IF @Khung IS NULL OR @ViTri IS NULL OR NOT EXISTS(
  SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.XeBanGiao') AND name='UX_XeBanGiao_SoMay' AND is_unique=1 AND has_filter=1)
  THROW 50600,N'QA-02: legacy unique keys do not match the expected schema.',1;

 ALTER TABLE dbo.XeBanGiao ADD TrangThai varchar(10) NOT NULL
  CONSTRAINT DF_XeBanGiao_TrangThai DEFAULT 'DaBanGiao' WITH VALUES,
  PhienBan rowversion;
 ALTER TABLE dbo.XeBanGiao ALTER COLUMN NgayBanGiao datetime2(0) NULL;
 ALTER TABLE dbo.XeBanGiao ALTER COLUMN NguoiBanGiao int NULL;
 EXEC sys.sp_executesql N'
  ALTER TABLE dbo.XeBanGiao WITH CHECK ADD CONSTRAINT CK_XeBanGiao_TrangThai CHECK(
   (TrangThai=''DaBanGiao'' AND NgayBanGiao IS NOT NULL AND NguoiBanGiao IS NOT NULL)
   OR (TrangThai IN (''ChuanBi'',''VoHieuHoa'') AND NgayBanGiao IS NULL AND NguoiBanGiao IS NULL
       AND MaChinhSach IS NULL AND TenChinhSachLucGiao IS NULL AND SoThangBaoHanh IS NULL
       AND SoKmBaoHanh IS NULL AND NoiDungBaoHanhLucGiao IS NULL AND HetHanBaoHanh IS NULL));
  CREATE UNIQUE INDEX UX_XeBanGiao_SoKhung_HieuLuc ON dbo.XeBanGiao(SoKhung) WHERE TrangThai<>''VoHieuHoa'';
  CREATE UNIQUE INDEX UX_XeBanGiao_SoMay_HieuLuc ON dbo.XeBanGiao(SoMay) WHERE TrangThai<>''VoHieuHoa'' AND SoMay IS NOT NULL;
  CREATE UNIQUE INDEX UX_XeBanGiao_ViTri_HieuLuc ON dbo.XeBanGiao(MaChiTietDon,SoThuTu) WHERE TrangThai<>''VoHieuHoa'';';
 DECLARE @DropCu nvarchar(max)=N'ALTER TABLE dbo.XeBanGiao DROP CONSTRAINT '+QUOTENAME(@Khung)+N', '+QUOTENAME(@ViTri)+N';';
 EXEC sys.sp_executesql @DropCu;
 DROP INDEX UX_XeBanGiao_SoMay ON dbo.XeBanGiao;

 CREATE TABLE dbo.LichSuXeBanGiao(
  MaLichSu int IDENTITY PRIMARY KEY,
  MaXeBanGiao int NOT NULL REFERENCES dbo.XeBanGiao(MaXeBanGiao),
  NguoiThucHien int NOT NULL REFERENCES dbo.NguoiDung(MaNguoiDung),
  ThoiDiem datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
  ThaoTac varchar(12) NOT NULL CHECK(ThaoTac IN ('Tao','Sua','XacNhan','VoHieuHoa')),
  TrangThaiCu varchar(10) NULL, TrangThaiMoi varchar(10) NOT NULL,
  SoKhungCu varchar(50) NULL, SoKhungMoi varchar(50) NOT NULL,
  SoMayCu varchar(50) NULL, SoMayMoi varchar(50) NULL
 );
END;
IF COL_LENGTH('dbo.XeBanGiao','PhienBan') IS NULL OR OBJECT_ID('dbo.LichSuXeBanGiao','U') IS NULL
 OR NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID('dbo.XeBanGiao')
               AND name='CK_XeBanGiao_TrangThai' AND is_disabled=0 AND is_not_trusted=0)
 OR EXISTS(SELECT 1 FROM (VALUES
     ('UX_XeBanGiao_SoKhung_HieuLuc'),('UX_XeBanGiao_SoMay_HieuLuc'),('UX_XeBanGiao_ViTri_HieuLuc')
 ) required(Name) WHERE NOT EXISTS(
     SELECT 1 FROM sys.indexes i WHERE i.object_id=OBJECT_ID('dbo.XeBanGiao') AND i.name=required.Name
     AND i.is_unique=1 AND i.has_filter=1 AND i.is_disabled=0))
 THROW 50600,N'QA-02: incomplete handover schema.',1;
GO

IF OBJECT_ID(N'dbo.usp_GhiXeBanGiao',N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.usp_GhiXeBanGiao AS RETURN;');
EXEC sys.sp_executesql N'ALTER PROCEDURE dbo.usp_GhiXeBanGiao
 @MaChiTietDon int,@SoThuTu int,@SoKhung varchar(50),@SoMay varchar(50)=NULL,
 @NguoiThucHien int,@PhienBan binary(8)=NULL AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @Don int,@CN int,@SL int,@TT varchar(15),@XeBanGiao int,@TrangThaiXe varchar(10);
 SELECT @Don=MaDonHang,@SL=SoLuong FROM dbo.ChiTietDonHang WHERE MaChiTietDon=@MaChiTietDon;
 SELECT @CN=MaChiNhanh,@TT=TrangThai FROM dbo.DonHang WITH(UPDLOCK,HOLDLOCK) WHERE MaDonHang=@Don;
 IF @CN IS NULL OR dbo.fn_CoQuyenChiNhanh(@NguoiThucHien,@CN)=0 OR @TT NOT IN (''DaXacNhan'',''DangGiao'')
 BEGIN ;THROW 50500,N''Không có quyền hoặc đơn chưa sẵn sàng chuẩn bị xe.'',1; END;
 IF @SoThuTu IS NULL OR @SoThuTu<1 OR @SoThuTu>@SL
 BEGIN ;THROW 50501,N''Số thứ tự vượt số lượng mua.'',1; END;
 SET @SoKhung=UPPER(LTRIM(RTRIM(@SoKhung)));
 SET @SoMay=NULLIF(UPPER(LTRIM(RTRIM(@SoMay))),'''');
 IF NULLIF(@SoKhung,'''') IS NULL
 BEGIN ;THROW 50601,N''Cần nhập số khung.'',1; END;

 SELECT @XeBanGiao=MaXeBanGiao,@TrangThaiXe=TrangThai FROM dbo.XeBanGiao
 WHERE MaChiTietDon=@MaChiTietDon AND SoThuTu=@SoThuTu AND TrangThai<>''VoHieuHoa'';
 DECLARE @LichSu TABLE(MaXe int,TTcu varchar(10),TTmoi varchar(10),KhungCu varchar(50),KhungMoi varchar(50),MayCu varchar(50),MayMoi varchar(50));
 IF @XeBanGiao IS NULL AND @PhienBan IS NULL
 BEGIN
 INSERT dbo.XeBanGiao(MaChiTietDon,SoThuTu,SoKhung,SoMay,TrangThai)
 OUTPUT inserted.MaXeBanGiao,NULL,inserted.TrangThai,NULL,inserted.SoKhung,NULL,inserted.SoMay INTO @LichSu
 VALUES(@MaChiTietDon,@SoThuTu,@SoKhung,@SoMay,''ChuanBi'');
 END
 ELSE
 BEGIN
 IF @XeBanGiao IS NULL OR @TrangThaiXe<>''ChuanBi'' OR @PhienBan IS NULL
 BEGIN ;THROW 50602,N''Vị trí đã có xe hoặc không còn được hiệu chỉnh. Tải lại đơn.'',1; END;
 UPDATE dbo.XeBanGiao SET SoKhung=@SoKhung,SoMay=@SoMay
 OUTPUT inserted.MaXeBanGiao,deleted.TrangThai,inserted.TrangThai,deleted.SoKhung,inserted.SoKhung,deleted.SoMay,inserted.SoMay INTO @LichSu
 WHERE MaXeBanGiao=@XeBanGiao AND PhienBan=@PhienBan;
 IF @@ROWCOUNT<>1 BEGIN ;THROW 50602,N''Dữ liệu xe đã thay đổi. Tải lại đơn.'',1; END;
 END;
 INSERT dbo.LichSuXeBanGiao(MaXeBanGiao,NguoiThucHien,ThaoTac,TrangThaiCu,TrangThaiMoi,SoKhungCu,SoKhungMoi,SoMayCu,SoMayMoi)
 SELECT MaXe,@NguoiThucHien,CASE WHEN TTcu IS NULL THEN ''Tao'' ELSE ''Sua'' END,TTcu,TTmoi,KhungCu,KhungMoi,MayCu,MayMoi FROM @LichSu;
 COMMIT;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH;
END;';
GO
IF OBJECT_ID(N'dbo.usp_XacNhanBanGiao',N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.usp_XacNhanBanGiao AS RETURN;');
EXEC sys.sp_executesql N'ALTER PROCEDURE dbo.usp_XacNhanBanGiao @MaDonHang int,@NguoiThucHien int AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @CN int,@TT varchar(15),@Nhan varchar(15),@Ngay datetime2(0);
 SELECT @CN=MaChiNhanh,@TT=TrangThai,@Nhan=HinhThucNhan
 FROM dbo.DonHang WITH(UPDLOCK,HOLDLOCK) WHERE MaDonHang=@MaDonHang;
 IF @CN IS NULL OR dbo.fn_CoQuyenChiNhanh(@NguoiThucHien,@CN)=0 OR NOT(
  (@Nhan=''TaiCuaHang'' AND @TT=''DaXacNhan'') OR (@Nhan=''GiaoTanNoi'' AND @TT=''DangGiao''))
 BEGIN ;THROW 50603,N''Không có quyền hoặc trạng thái đơn chưa phù hợp để bàn giao.'',1; END;
 IF NOT EXISTS(SELECT 1 FROM dbo.ThanhToan WHERE MaDonHang=@MaDonHang AND TrangThai=''ThanhCong'')
 BEGIN ;THROW 50604,N''Cần thanh toán thành công trước khi bàn giao.'',1; END;
 IF NOT EXISTS(SELECT 1 FROM dbo.ChiTietDonHang WHERE MaDonHang=@MaDonHang)
 OR EXISTS(SELECT 1 FROM dbo.ChiTietDonHang c WHERE c.MaDonHang=@MaDonHang AND c.SoLuong<>
  (SELECT COUNT(*) FROM dbo.XeBanGiao g WHERE g.MaChiTietDon=c.MaChiTietDon AND g.TrangThai IN (''ChuanBi'',''DaBanGiao'')))
 BEGIN ;THROW 50605,N''Chưa chuẩn bị đủ xe để bàn giao.'',1; END;
 SET @Ngay=SYSUTCDATETIME();
 DECLARE @LichSu TABLE(MaXe int,SoKhung varchar(50),SoMay varchar(50));
 UPDATE g SET TrangThai=''DaBanGiao'',NgayBanGiao=@Ngay,NguoiBanGiao=@NguoiThucHien,
  MaChinhSach=p.MaChinhSach,TenChinhSachLucGiao=p.TenChinhSach,SoThangBaoHanh=p.SoThang,
  SoKmBaoHanh=p.SoKmToiDa,NoiDungBaoHanhLucGiao=p.NoiDung,HetHanBaoHanh=CONVERT(date,DATEADD(month,p.SoThang,@Ngay))
 OUTPUT inserted.MaXeBanGiao,inserted.SoKhung,inserted.SoMay INTO @LichSu
 FROM dbo.XeBanGiao g JOIN dbo.ChiTietDonHang c ON c.MaChiTietDon=g.MaChiTietDon
 JOIN dbo.BienTheXe b ON b.MaBienThe=c.MaBienThe
 LEFT JOIN dbo.ChinhSachBaoHanh p WITH(HOLDLOCK) ON p.MaXe=b.MaXe AND p.HoatDong=1
 WHERE c.MaDonHang=@MaDonHang AND g.TrangThai=''ChuanBi'';
 IF @@ROWCOUNT=0 BEGIN ;THROW 50606,N''Đơn đã xác nhận bàn giao.'',1; END;
 INSERT dbo.LichSuXeBanGiao(MaXeBanGiao,NguoiThucHien,ThaoTac,TrangThaiCu,TrangThaiMoi,SoKhungCu,SoKhungMoi,SoMayCu,SoMayMoi)
 SELECT MaXe,@NguoiThucHien,''XacNhan'',''ChuanBi'',''DaBanGiao'',SoKhung,SoKhung,SoMay,SoMay FROM @LichSu;
 COMMIT;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH;
END;';
GO
IF OBJECT_ID(N'dbo.usp_DoiTrangThaiDon',N'P') IS NULL EXEC(N'CREATE PROCEDURE dbo.usp_DoiTrangThaiDon AS RETURN;');
EXEC sys.sp_executesql N'ALTER PROCEDURE dbo.usp_DoiTrangThaiDon
 @MaDonHang int,@NguoiThucHien int,@TrangThaiMoi varchar(15),@LyDo nvarchar(500)=NULL AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @CN int,@Khach int,@Cu varchar(15),@Nhan varchar(15),@Quyen bit;
 SELECT @CN=MaChiNhanh,@Khach=MaKhachHang,@Cu=TrangThai,@Nhan=HinhThucNhan
 FROM dbo.DonHang WITH(UPDLOCK,HOLDLOCK) WHERE MaDonHang=@MaDonHang;
 SET @Quyen=dbo.fn_CoQuyenChiNhanh(@NguoiThucHien,@CN);
 IF @CN IS NULL OR NOT EXISTS(SELECT 1 FROM dbo.NguoiDung WHERE MaNguoiDung=@NguoiThucHien AND HoatDong=1)
 OR NOT(@Quyen=1 OR (@NguoiThucHien=@Khach AND @TrangThaiMoi=''DaHuy'' AND @Cu=''ChoXacNhan''))
 BEGIN ;THROW 50400,N''Khong co quyen cap nhat don.'',1; END;
 IF @Cu=@TrangThaiMoi BEGIN COMMIT; RETURN; END;
 IF @TrangThaiMoi IS NULL OR NOT(
 (@Cu=''ChoXacNhan'' AND @TrangThaiMoi IN (''DaXacNhan'',''DaHuy'')) OR
 (@Cu=''DaXacNhan'' AND (@TrangThaiMoi=''DaHuy'' OR
 (@TrangThaiMoi=''DangGiao'' AND @Nhan=''GiaoTanNoi'') OR (@TrangThaiMoi=''HoanTat'' AND @Nhan=''TaiCuaHang''))) OR
 (@Cu=''DangGiao'' AND @TrangThaiMoi=''HoanTat''))
 BEGIN ;THROW 50401,N''Chuyen trang thai khong hop le.'',1; END;
 DECLARE @SoDongTon int;
 IF @TrangThaiMoi IN (''DaHuy'',''HoanTat'')
 BEGIN
 SELECT @SoDongTon=COUNT(*) FROM dbo.ChiTietDonHang WHERE MaDonHang=@MaDonHang;
 IF @SoDongTon=0 BEGIN ;THROW 50406,N''Don khong co chi tiet de cap nhat ton kho.'',1; END;
 END;
 IF @TrangThaiMoi=''DaHuy''
 BEGIN
 IF @LyDo IS NULL OR LEN(LTRIM(RTRIM(@LyDo)))=0 BEGIN ;THROW 50402,N''Can ly do huy.'',1; END;
 IF EXISTS(SELECT 1 FROM dbo.XeBanGiao g JOIN dbo.ChiTietDonHang c ON c.MaChiTietDon=g.MaChiTietDon WHERE c.MaDonHang=@MaDonHang AND g.TrangThai=''DaBanGiao'')
 BEGIN ;THROW 50403,N''Don da ghi nhan xe ban giao, khong duoc huy.'',1; END;
 UPDATE t SET SoLuongGiu=t.SoLuongGiu-c.SoLuong FROM dbo.TonKho t
 JOIN dbo.ChiTietDonHang c ON c.MaBienThe=t.MaBienThe
 WHERE t.MaChiNhanh=@CN AND c.MaDonHang=@MaDonHang
 AND t.SoLuongTon>=t.SoLuongGiu AND t.SoLuongGiu>=c.SoLuong;
 IF @@ROWCOUNT<>@SoDongTon
 BEGIN ;THROW 50407,N''Thieu dong ton kho hoac so luong giu khong hop le khi huy don.'',1; END;
 UPDATE dbo.ThanhToan SET TrangThai=''DaHoanTien'',NgayHoanTien=SYSUTCDATETIME()
 WHERE MaDonHang=@MaDonHang AND TrangThai=''ThanhCong'';
 DECLARE @LichSuHuy TABLE(MaXe int,SoKhung varchar(50),SoMay varchar(50));
 UPDATE g SET TrangThai=''VoHieuHoa''
 OUTPUT inserted.MaXeBanGiao,inserted.SoKhung,inserted.SoMay INTO @LichSuHuy
 FROM dbo.XeBanGiao g JOIN dbo.ChiTietDonHang c ON c.MaChiTietDon=g.MaChiTietDon
 WHERE c.MaDonHang=@MaDonHang AND g.TrangThai=''ChuanBi'';
 INSERT dbo.LichSuXeBanGiao(MaXeBanGiao,NguoiThucHien,ThaoTac,TrangThaiCu,TrangThaiMoi,SoKhungCu,SoKhungMoi,SoMayCu,SoMayMoi)
 SELECT MaXe,@NguoiThucHien,''VoHieuHoa'',''ChuanBi'',''VoHieuHoa'',SoKhung,SoKhung,SoMay,SoMay FROM @LichSuHuy;
 END;
 IF @TrangThaiMoi=''HoanTat''
 BEGIN
 IF NOT EXISTS(SELECT 1 FROM dbo.ThanhToan WHERE MaDonHang=@MaDonHang AND TrangThai=''ThanhCong'')
 BEGIN ;THROW 50404,N''Can thanh toan mo phong thanh cong truoc khi hoan tat.'',1; END;
 IF EXISTS(SELECT 1 FROM dbo.ChiTietDonHang c WHERE c.MaDonHang=@MaDonHang AND c.SoLuong<>
 (SELECT COUNT(*) FROM dbo.XeBanGiao g WHERE g.MaChiTietDon=c.MaChiTietDon AND g.TrangThai=''DaBanGiao''))
 BEGIN ;THROW 50405,N''Chua xac nhan ban giao du tung chiec xe.'',1; END;
 UPDATE t SET SoLuongTon=t.SoLuongTon-c.SoLuong,SoLuongGiu=t.SoLuongGiu-c.SoLuong
 FROM dbo.TonKho t JOIN dbo.ChiTietDonHang c ON c.MaBienThe=t.MaBienThe
 WHERE t.MaChiNhanh=@CN AND c.MaDonHang=@MaDonHang
 AND t.SoLuongTon>=t.SoLuongGiu AND t.SoLuongGiu>=c.SoLuong;
 IF @@ROWCOUNT<>@SoDongTon
 BEGIN ;THROW 50408,N''Thieu dong ton kho hoac so luong giu khong hop le khi hoan tat don.'',1; END;
 END;
 UPDATE dbo.DonHang SET TrangThai=@TrangThaiMoi,
 NgayHoanTat=CASE WHEN @TrangThaiMoi=''HoanTat'' THEN SYSUTCDATETIME() ELSE NULL END WHERE MaDonHang=@MaDonHang;
 INSERT dbo.LichSuDonHang(MaDonHang,TrangThaiCu,TrangThaiMoi,NguoiThucHien,LyDo)
 VALUES(@MaDonHang,@Cu,@TrangThaiMoi,@NguoiThucHien,@LyDo);
 COMMIT;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH;
END;';
GO
COMMIT;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'CREATE TRIGGER dbo.tr_BaoHanh_HopLe ON dbo.PhieuBaoHanh AFTER INSERT,UPDATE AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM inserted i JOIN dbo.XeBanGiao g ON g.MaXeBanGiao=i.MaXeBanGiao
 JOIN dbo.ChiTietDonHang c ON c.MaChiTietDon=g.MaChiTietDon
 JOIN dbo.DonHang d ON d.MaDonHang=c.MaDonHang
 WHERE d.TrangThai<>''HoanTat'' OR dbo.fn_CoQuyenChiNhanh(i.NguoiTiepNhan,i.MaChiNhanh)=0
 OR i.NgayTiepNhan<g.NgayBanGiao
 OR (i.TrangThai<>''TuChoi'' AND (g.HetHanBaoHanh IS NULL OR
 CONVERT(date,i.NgayTiepNhan)>g.HetHanBaoHanh OR
 (g.SoKmBaoHanh IS NOT NULL AND (i.SoKmHienTai IS NULL OR i.SoKmHienTai>g.SoKmBaoHanh)))))
 BEGIN ;THROW 50502,N''Xe chua hoan tat don, het han/qua km, hoac nguoi tiep nhan sai quyen. Phieu tu choi van duoc ghi de luu lich su.'',1; END;
END;';
IF OBJECT_ID(N'dbo.tr_BaoHanh_HopLe',N'TR') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE TRIGGER dbo.tr_BaoHanh_HopLe',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'/* Dong bang chi tiet sau khi dat: khong sua/xoa de tranh lech gia va ton kho.
   Chi insert trong usp_DatHang, truoc khi tao dong ThanhToan. */
CREATE TRIGGER dbo.tr_ChiTietDon_BatBien ON dbo.ChiTietDonHang AFTER INSERT,UPDATE,DELETE AS
BEGIN
 SET NOCOUNT ON;
 IF EXISTS(SELECT 1 FROM deleted) OR EXISTS(
 SELECT 1 FROM inserted i JOIN dbo.DonHang d ON d.MaDonHang=i.MaDonHang
 WHERE d.TrangThai<>''ChoXacNhan'' OR EXISTS(SELECT 1 FROM dbo.ThanhToan t WHERE t.MaDonHang=i.MaDonHang))
 BEGIN ;THROW 50503,N''Chi tiet don da dat khong duoc sua/xoa/them. Hay huy don va dat lai.'',1; END;
END;';
IF OBJECT_ID(N'dbo.tr_ChiTietDon_BatBien',N'TR') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE TRIGGER dbo.tr_ChiTietDon_BatBien',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- Dinh nghia dung chung: ALTER giu quyen hien co.
DECLARE @Module nvarchar(max)=N'CREATE PROCEDURE dbo.usp_DungTokenDatLaiMatKhau
 @TokenBam binary(32),@MatKhauBam varbinary(32),@Salt varbinary(16),@SoVongLap int AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @User int;
 IF @MatKhauBam IS NULL OR DATALENGTH(@MatKhauBam)<>32 OR @Salt IS NULL OR DATALENGTH(@Salt)<>16
 OR @SoVongLap IS NULL OR @SoVongLap<100000
 BEGIN ;THROW 50700,N''Thong tin bam mat khau khong hop le.'',1; END;
 SELECT @User=t.MaNguoiDung FROM dbo.TokenTaiKhoan t WITH(UPDLOCK,HOLDLOCK)
 JOIN dbo.NguoiDung n ON n.MaNguoiDung=t.MaNguoiDung
 WHERE t.TokenBam=@TokenBam AND t.LoaiToken=''DatLaiMatKhau'' AND t.DaDungLuc IS NULL
 AND t.HetHanLuc>SYSUTCDATETIME() AND n.HoatDong=1;
 IF @User IS NULL BEGIN ;THROW 50701,N''Token khong hop le hoac het han.'',1; END;
 UPDATE dbo.NguoiDung SET MatKhauBam=@MatKhauBam,Salt=@Salt,SoVongLap=@SoVongLap WHERE MaNguoiDung=@User;
 UPDATE dbo.TokenTaiKhoan SET DaDungLuc=SYSUTCDATETIME()
 WHERE MaNguoiDung=@User AND LoaiToken=''DatLaiMatKhau'' AND DaDungLuc IS NULL;
 COMMIT;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH;
END;';
IF OBJECT_ID(N'dbo.usp_DungTokenDatLaiMatKhau',N'P') IS NOT NULL
    SET @Module=STUFF(@Module,CHARINDEX(N'CREATE PROCEDURE dbo.usp_DungTokenDatLaiMatKhau',@Module),6,N'ALTER');
EXEC sys.sp_executesql @Module;
GO

-- KHOI_TAO - batch 21/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'-- 03_DanhMucXe.sql
-- ============================================================
USE QuanLyXeDien;';
END;
GO

-- KHOI_TAO - batch 22/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'SET XACT_ABORT ON;
IF EXISTS(SELECT 1 FROM dbo.Xe) OR EXISTS(SELECT 1 FROM dbo.VaiTro) BEGIN ;THROW 50600,N''Da co du lieu nen. Khong chay lai file 03.'',1; END;
BEGIN TRAN;
INSERT dbo.VaiTro(TenVaiTro) VALUES(''KhachHang''),(''NhanVien''),(''QuanTriVien'');
INSERT dbo.LoaiXe(TenLoaiXe) VALUES
 (N''Xe máy điện phổ thông''), (N''Xe máy điện trung cấp''),
 (N''Xe máy điện cao cấp''), (N''Xe đạp điện'');
-- Danh mục xe đạp điện để trống vì ZIP/SQL chưa xác nhận sản phẩm nào thuộc loại này.
INSERT dbo.MauSac(TenMau) VALUES(N''Đen''),(N''Đỏ đen''),(N''Trắng''),(N''Vàng cát''),(N''Xám xi măng''),(N''Đỏ Candy''),(N''Đỏ''),(N''Xanh Oliu''),(N''Xanh Rêu''),(N''Vàng''),(N''Xám''),(N''Xanh Ngọc''),(N''Cam''),(N''Xanh Lục''),(N''Bạc''),(N''Hồng''),(N''Tím''),(N''Xanh Tím'');
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''VIPER'',''viper'',45000000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 1,MaMau,''VF-01-01'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 1,MaMau,''VF-01-02'' FROM dbo.MauSac WHERE TenMau=N''Đỏ đen'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 1,MaMau,''VF-01-03'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 1,MaMau,''VF-01-04'' FROM dbo.MauSac WHERE TenMau=N''Vàng cát'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 1,MaMau,''VF-01-05'' FROM dbo.MauSac WHERE TenMau=N''Xám xi măng'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''FELIZ II'',''feliz-ii'',30500000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 2,MaMau,''VF-02-01'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 2,MaMau,''VF-02-02'' FROM dbo.MauSac WHERE TenMau=N''Đỏ Candy'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 2,MaMau,''VF-02-03'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''EVO'',''evo'',25600000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 3,MaMau,''VF-03-01'' FROM dbo.MauSac WHERE TenMau=N''Đỏ'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 3,MaMau,''VF-03-02'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 3,MaMau,''VF-03-03'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''FELIZ 2025'',''feliz-2025'',26900000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 4,MaMau,''VF-04-01'' FROM dbo.MauSac WHERE TenMau=N''Xanh Oliu'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 4,MaMau,''VF-04-02'' FROM dbo.MauSac WHERE TenMau=N''Xanh Rêu'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 4,MaMau,''VF-04-03'' FROM dbo.MauSac WHERE TenMau=N''Vàng'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''THEON S'',''theon-s'',66900000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 5,MaMau,''VF-05-01'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 5,MaMau,''VF-05-02'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 5,MaMau,''VF-05-03'' FROM dbo.MauSac WHERE TenMau=N''Đỏ'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''VENTO NEO'',''vento-neo'',39990000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 6,MaMau,''VF-06-01'' FROM dbo.MauSac WHERE TenMau=N''Xám'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 6,MaMau,''VF-06-02'' FROM dbo.MauSac WHERE TenMau=N''Vàng'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 6,MaMau,''VF-06-03'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''VENTO S'',''vento-s'',57900000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 7,MaMau,''VF-07-01'' FROM dbo.MauSac WHERE TenMau=N''Xanh Ngọc'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 7,MaMau,''VF-07-02'' FROM dbo.MauSac WHERE TenMau=N''Cam'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 7,MaMau,''VF-07-03'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''KLARA NEO'',''klara-neo'',33900000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 8,MaMau,''VF-08-01'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 8,MaMau,''VF-08-02'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 8,MaMau,''VF-08-03'' FROM dbo.MauSac WHERE TenMau=N''Đỏ'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''KLARA S2'',''klara-s2'',42900000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 9,MaMau,''VF-09-01'' FROM dbo.MauSac WHERE TenMau=N''Xanh Lục'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 9,MaMau,''VF-09-02'' FROM dbo.MauSac WHERE TenMau=N''Đỏ'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 9,MaMau,''VF-09-03'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''FELIZ NEO'',''feliz-neo'',28000000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all?page=2&view=grid'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 10,MaMau,''VF-10-01'' FROM dbo.MauSac WHERE TenMau=N''Xanh Rêu'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 10,MaMau,''VF-10-02'' FROM dbo.MauSac WHERE TenMau=N''Xám'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 10,MaMau,''VF-10-03'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''FELIZ S'',''feliz-s'',34900000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all?page=2&view=grid'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 11,MaMau,''VF-11-01'' FROM dbo.MauSac WHERE TenMau=N''Bạc'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 11,MaMau,''VF-11-02'' FROM dbo.MauSac WHERE TenMau=N''Đỏ'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 11,MaMau,''VF-11-03'' FROM dbo.MauSac WHERE TenMau=N''Xanh Rêu'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''MOTIO'',''motio'',14990000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all?page=2&view=grid'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 12,MaMau,''VF-12-01'' FROM dbo.MauSac WHERE TenMau=N''Hồng'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 12,MaMau,''VF-12-02'' FROM dbo.MauSac WHERE TenMau=N''Vàng'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 12,MaMau,''VF-12-03'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''EVO GRAND LITE'',''evo-grand-lite'',18900000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all?page=2&view=grid'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 13,MaMau,''VF-13-01'' FROM dbo.MauSac WHERE TenMau=N''Tím'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 13,MaMau,''VF-13-02'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 13,MaMau,''VF-13-03'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''EVO GRAND'',''evo-grand'',22800000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all?page=2&view=grid'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 14,MaMau,''VF-14-01'' FROM dbo.MauSac WHERE TenMau=N''Vàng'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 14,MaMau,''VF-14-02'' FROM dbo.MauSac WHERE TenMau=N''Xanh Oliu'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 14,MaMau,''VF-14-03'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''EVO LITE NEO'',''evo-lite-neo'',18000000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all?page=2&view=grid'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 15,MaMau,''VF-15-01'' FROM dbo.MauSac WHERE TenMau=N''Đỏ'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 15,MaMau,''VF-15-02'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 15,MaMau,''VF-15-03'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''EVO NEO'',''evo-neo'',20900000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all?page=2&view=grid'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 16,MaMau,''VF-16-01'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 16,MaMau,''VF-16-02'' FROM dbo.MauSac WHERE TenMau=N''Đỏ'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 16,MaMau,''VF-16-03'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''EVO 200 LITE'',''evo-200-lite'',25900000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all?page=2&view=grid'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 17,MaMau,''VF-17-01'' FROM dbo.MauSac WHERE TenMau=N''Xanh Tím'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 17,MaMau,''VF-17-02'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 17,MaMau,''VF-17-03'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.Xe(MaLoaiXe,TenXe,Slug,GiaNiemYet,MoTa,UrlNguon,NgayDoiChieu) VALUES(1,N''EVO 200'',''evo-200'',25900000,N''Xe điện mới VinFast. Thông số kỹ thuật cần đối chiếu trước khi công bố.'',N''https://vinfastgiaiphapviet.vn/collections/all?page=3&view=grid'',''20261030'');
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 18,MaMau,''VF-18-01'' FROM dbo.MauSac WHERE TenMau=N''Trắng'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 18,MaMau,''VF-18-02'' FROM dbo.MauSac WHERE TenMau=N''Đen'';
INSERT dbo.BienTheXe(MaXe,MaMau,SKU) SELECT 18,MaMau,''VF-18-03'' FROM dbo.MauSac WHERE TenMau=N''Đỏ'';

-- 03b. Danh mục tham khảo và ảnh xe lấy từ anh.zip (đường dẫn triển khai: ~/Content/Img/).
-- Đây là nhóm phân loại DEMO: xác nhận với Đăng trước khi chốt nội dung báo cáo.
-- Mẫu FELIZ II dùng tệp feliz-* và KLARA S2 dùng klaras-* theo tên gần nhất trong ZIP;
-- chưa có bằng chứng từ ZIP xác minh đời xe. Ảnh thiếu màu được bỏ trống, KHÔNG gán nhầm màu.
UPDATE dbo.Xe SET MaLoaiXe=(SELECT MaLoaiXe FROM dbo.LoaiXe WHERE TenLoaiXe=N''Xe máy điện trung cấp'') WHERE Slug IN (''feliz-ii'',''feliz-2025'',''klara-neo'',''klara-s2'',''feliz-neo'',''feliz-s'');
UPDATE dbo.Xe SET MaLoaiXe=(SELECT MaLoaiXe FROM dbo.LoaiXe WHERE TenLoaiXe=N''Xe máy điện cao cấp'') WHERE Slug IN (''viper'',''theon-s'',''vento-neo'',''vento-s'');
-- Bổ sung ảnh chính từng xe (không gắn màu); ảnh từng màu chỉ khi tên ảnh tương ứng rõ ràng.
-- Dùng JOIN theo Slug và TenMau, không dựa vào IDENTITY của phiên SQL Server.
DECLARE @DanhSachAnh TABLE(Slug varchar(160), TenMau nvarchar(60) NULL, TenFile nvarchar(200), AnhChinh bit);
INSERT INTO @DanhSachAnh(Slug,TenMau,TenFile,AnhChinh) VALUES
 (''viper'',NULL,N''viper-den.jpg'',1),
 (''viper'',N''Đen'',N''viper-den.jpg'',0),
 (''viper'',N''Đỏ đen'',N''viper-doden.jpg'',0),
 (''viper'',N''Trắng'',N''viper-trang.jpg'',0),
 (''viper'',N''Vàng cát'',N''viper-vangcatden.jpg'',0),
 (''viper'',N''Xám xi măng'',N''viper-xamximang.jpg'',0),
 (''feliz-ii'',NULL,N''feliz-den.jpg'',1),
 (''feliz-ii'',N''Đen'',N''feliz-den.jpg'',0),
 (''feliz-ii'',N''Đỏ Candy'',N''feliz-docandy.jpg'',0),
 (''evo'',NULL,N''evo-den.jpg'',1),
 (''evo'',N''Đỏ'',N''evo-do.jpg'',0),
 (''evo'',N''Đen'',N''evo-den.jpg'',0),
 (''feliz-2025'',NULL,N''feliz25-xanholiu.jpg'',1),
 (''feliz-2025'',N''Xanh Oliu'',N''feliz25-xanholiu.jpg'',0),
 (''feliz-2025'',N''Xanh Rêu'',N''feliz25-xanhreu.jpg'',0),
 (''feliz-2025'',N''Vàng'',N''feliz25-vang.jpg'',0),
 (''theon-s'',NULL,N''theons-trang.jpg'',1),
 (''theon-s'',N''Trắng'',N''theons-trang.jpg'',0),
 (''theon-s'',N''Đen'',N''theons-den.jpg'',0),
 (''theon-s'',N''Đỏ'',N''theons-do.jpg'',0),
 (''vento-neo'',NULL,N''ventoneo-xam.jpg'',1),
 (''vento-neo'',N''Xám'',N''ventoneo-xam.jpg'',0),
 (''vento-neo'',N''Vàng'',N''ventoneo-vang.jpg'',0),
 (''vento-neo'',N''Trắng'',N''ventoneo-trang.jpg'',0),
 (''vento-s'',NULL,N''ventos-xanhngoc.jpg'',1),
 (''vento-s'',N''Xanh Ngọc'',N''ventos-xanhngoc.jpg'',0),
 (''vento-s'',N''Cam'',N''ventos-cam.jpg'',0),
 (''vento-s'',N''Đen'',N''ventos-den.jpg'',0),
 (''klara-neo'',NULL,N''klaraneo-trang.jpg'',1),
 (''klara-neo'',N''Trắng'',N''klaraneo-trang.jpg'',0),
 (''klara-neo'',N''Đen'',N''klaraneo-den.jpg'',0),
 (''klara-neo'',N''Đỏ'',N''klaraneo-do.jpg'',0),
 (''klara-s2'',NULL,N''klaras-xanhluc.jpg'',1),
 (''klara-s2'',N''Xanh Lục'',N''klaras-xanhluc.jpg'',0),
 (''klara-s2'',N''Đỏ'',N''klaras-do.jpg'',0),
 (''klara-s2'',N''Đen'',N''klaras-den.jpg'',0),
 (''feliz-neo'',NULL,N''felizneo-xanhreu.jpg'',1),
 (''feliz-neo'',N''Xanh Rêu'',N''felizneo-xanhreu.jpg'',0),
 (''feliz-neo'',N''Xám'',N''felizneo-xam.jpg'',0),
 (''feliz-neo'',N''Trắng'',N''felizneo-trang.jpg'',0),
 (''feliz-s'',NULL,N''felizs-do.jpg'',1),
 (''feliz-s'',N''Đỏ'',N''felizs-do.jpg'',0),
 (''feliz-s'',N''Xanh Rêu'',N''felizs-xanhreu.jpg'',0),
 (''motio'',NULL,N''motio.jpg'',1),
 (''motio'',N''Vàng'',N''motio-vang.jpg'',0),
 (''motio'',N''Trắng'',N''motio-trang.jpg'',0),
 (''evo-grand-lite'',NULL,N''evograndlite-den.jpg'',1),
 (''evo-grand-lite'',N''Tím'',N''evograndlite-tim.jpg'',0),
 (''evo-grand-lite'',N''Trắng'',N''evograndlite-trang.jpg'',0),
 (''evo-grand-lite'',N''Đen'',N''evograndlite-den.jpg'',0),
 (''evo-grand'',NULL,N''evogrand-xanholiu.jpg'',1),
 (''evo-grand'',N''Xanh Oliu'',N''evogrand-xanholiu.jpg'',0),
 (''evo-grand'',N''Trắng'',N''evogrand-trang.jpg'',0),
 (''evo-lite-neo'',NULL,N''evoliteneo-do.jpg'',1),
 (''evo-lite-neo'',N''Đỏ'',N''evoliteneo-do.jpg'',0),
 (''evo-lite-neo'',N''Trắng'',N''evoliteneo-trang.jpg'',0),
 (''evo-lite-neo'',N''Đen'',N''evoliteneo-den.jpg'',0),
 (''evo-neo'',NULL,N''evoneo-den.jpg'',1),
 (''evo-neo'',N''Đen'',N''evoneo-den.jpg'',0),
 (''evo-neo'',N''Đỏ'',N''evoneo-do.jpg'',0),
 (''evo-neo'',N''Trắng'',N''evoneo-trang.jpg'',0),
 (''evo-200-lite'',NULL,N''evo200lite-xanhtim.jpg'',1),
 (''evo-200-lite'',N''Xanh Tím'',N''evo200lite-xanhtim.jpg'',0),
 (''evo-200-lite'',N''Trắng'',N''evo200lite-trang.jpg'',0),
 (''evo-200-lite'',N''Đen'',N''evo200lite-den.jpg'',0),
 (''evo-200'',NULL,N''evo200-trang.jpg'',1),
 (''evo-200'',N''Trắng'',N''evo200-trang.jpg'',0),
 (''evo-200'',N''Đen'',N''evo200-den.jpg'',0),
 (''evo-200'',N''Đỏ'',N''evo200-do.jpg'',0);
IF EXISTS (SELECT 1 FROM @DanhSachAnh a LEFT JOIN dbo.Xe x ON x.Slug=a.Slug LEFT JOIN dbo.MauSac m ON m.TenMau=a.TenMau WHERE x.MaXe IS NULL OR (a.TenMau IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.BienTheXe b WHERE b.MaXe=x.MaXe AND b.MaMau=m.MaMau)))
    THROW 50603, N''Ánh xạ xe/màu không hợp lệ; dừng nhập ảnh.'', 1;
INSERT dbo.AnhXe(MaXe,MaBienThe,DuongDan,MoTaAnh,ThuTu,AnhChinh)
SELECT x.MaXe,b.MaBienThe,N''~/Content/Img/''+a.TenFile,
  CASE WHEN a.TenMau IS NULL THEN N''Ảnh đại diện sản phẩm'' ELSE N''Ảnh màu ''+a.TenMau END,
  CASE WHEN a.AnhChinh=1 THEN 0 ELSE 1 END,a.AnhChinh
FROM @DanhSachAnh a JOIN dbo.Xe x ON x.Slug=a.Slug
LEFT JOIN dbo.MauSac m ON m.TenMau=a.TenMau
LEFT JOIN dbo.BienTheXe b ON b.MaXe=x.MaXe AND b.MaMau=m.MaMau;
-- Những biến thể chưa có ảnh chính xác vẫn có ảnh đại diện không màu của xe.
-- Các màu chưa có tệp tương ứng rõ ràng: FELIZ II/Trắng, EVO/Trắng,
-- FELIZ S/Bạc, MOTIO/Hồng, EVO GRAND/Vàng.
COMMIT;';
END;
GO

-- KHOI_TAO - batch 23/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'PRINT N''Da them 18 mau xe, 4 danh muc, 69 anh. Chua tao ton kho, don hang hay tai khoan.'';';
END;
GO

-- KHOI_TAO - batch 24/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'-- 04_DuLieuDemo.sql
-- ============================================================
USE QuanLyXeDien;';
END;
GO

-- KHOI_TAO - batch 25/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'SET XACT_ABORT ON;
IF NOT EXISTS(SELECT 1 FROM dbo.Xe) BEGIN ;THROW 50601,N''Can chay file 03 truoc.'',1; END;
IF EXISTS(SELECT 1 FROM dbo.ChiNhanh) OR EXISTS(SELECT 1 FROM dbo.NguoiDung) BEGIN ;THROW 50602,N''Da co chi nhanh/tai khoan. Khong chay lai demo.'',1; END;
BEGIN TRAN;
INSERT dbo.ChiNhanh(TenChiNhanh,DiaChi,DienThoai,PhiGiaoHang) VALUES(N''Chi nhánh Demo A'',N''Địa chỉ giả lập A, TP.HCM'',''0900000001'',150000),(N''Chi nhánh Demo B'',N''Địa chỉ giả lập B, TP.HCM'',''0900000002'',200000),(N''Chi nhánh Demo C'',N''Địa chỉ giả lập C, TP.HCM'',''0900000003'',100000);
INSERT dbo.NhaCungCap(TenNhaCungCap,DiaChi) VALUES(N''Nhà cung cấp DEMO'',N''Dữ liệu giả lập phục vụ đồ án'');
INSERT dbo.NguoiDung(MaVaiTro,MaChiNhanh,HoTen,Email,MatKhauBam,Salt,SoVongLap,EmailDaXacMinh) VALUES(3,NULL,N''Quản trị DEMO'',''admin.demo@example.test'',0x284a9d5744d58d003bf5399568e2fc4798dbad81523009d6fd62b672aa5b2bf5,0x05719285bf839c1cdbdd6c54f637dd29,600000,1);
INSERT dbo.NguoiDung(MaVaiTro,MaChiNhanh,HoTen,Email,MatKhauBam,Salt,SoVongLap,EmailDaXacMinh) VALUES(2,1,N''Nhân viên DEMO A'',''nv.a@example.test'',0xd6fe7db4976c7008a10774bc58b0c0ef07dce625b4175d8acab77918305d8dd2,0x091ee669c4f8c6c6615f4a31ba0655f2,600000,1);
INSERT dbo.NguoiDung(MaVaiTro,MaChiNhanh,HoTen,Email,MatKhauBam,Salt,SoVongLap,EmailDaXacMinh) VALUES(2,2,N''Nhân viên DEMO B'',''nv.b@example.test'',0x56c8d66eca3d3dcc9f593b72b76d7428615403784f8f5507e53e999c8ce8404a,0x3884aa64e7d5e04303f0e318801d252c,600000,1);
INSERT dbo.NguoiDung(MaVaiTro,MaChiNhanh,HoTen,Email,MatKhauBam,Salt,SoVongLap,EmailDaXacMinh) VALUES(1,NULL,N''Khách hàng DEMO'',''khach.demo@example.test'',0xd6a118cf8cb296ac9e852d734901f80f91ed300d308ec94c1a0821300ca20cc7,0x8e770269d56950d0587d10ffc425ad6d,600000,1);
INSERT dbo.ChinhSachBaoHanh(MaXe,TenChinhSach,SoThang,NoiDung) SELECT MaXe,N''Bảo hành DEMO 12 tháng'',12,N''Chính sách giả lập phục vụ đồ án, không phải chính sách VinFast.'' FROM dbo.Xe;
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',4140000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''viper'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',3440000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''feliz-ii'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',3048000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''evo'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',16828000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''theon-s'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',10830000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''vento-neo'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',14604000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''vento-s'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',8556000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''klara-neo'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',10780000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''klara-s2'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',8288000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''feliz-neo'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',5200000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''feliz-s'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',4430000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''motio'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',3600000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''evo-lite-neo'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',3100000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''evo-neo'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',1900000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''evo-200-lite'';
INSERT dbo.KhuyenMai(MaXe,TenKhuyenMai,KieuGiam,GiaTri,BatDau,KetThuc) SELECT MaXe,N''Giảm giá DEMO theo giá đối chiếu'',''SoTien'',1900000,DATEADD(day,-1,SYSUTCDATETIME()),DATEADD(day,60,SYSUTCDATETIME()) FROM dbo.Xe WHERE Slug=''evo-200'';
DECLARE @CN int=1,@P int;
WHILE @CN<=3 BEGIN
 INSERT dbo.PhieuNhap(MaChiNhanh,MaNhaCungCap,NguoiLap,GhiChu) VALUES(@CN,1,1,N''Nhập xe DEMO ban đầu'');
 SET @P=CONVERT(int,SCOPE_IDENTITY());
 INSERT dbo.ChiTietPhieuNhap(MaPhieuNhap,MaBienThe,SoLuong,DonGiaNhap) SELECT @P,b.MaBienThe,10,ROUND(x.GiaNiemYet*0.6,0) FROM dbo.BienTheXe b JOIN dbo.Xe x ON x.MaXe=b.MaXe;
 EXEC dbo.usp_NhapKho @P,1; SET @CN=@CN+1; END;
INSERT dbo.GioHang(MaNguoiDung,MaChiNhanh) VALUES(4,1);
DECLARE @Result TABLE(MaDonHang int); DECLARE @Don int,@CT int,@GioXacNhan xml,@PhiGiao decimal(18,0);
INSERT dbo.ChiTietGioHang(MaGioHang,MaBienThe,SoLuong) VALUES(1,1,2);
SELECT @GioXacNhan=(
 SELECT c.MaBienThe AS [@MaBienThe],c.SoLuong AS [@SoLuong],v.GiaBan AS [@DonGia]
 FROM dbo.ChiTietGioHang c JOIN dbo.BienTheXe b ON b.MaBienThe=c.MaBienThe
 JOIN dbo.v_GiaXeHienTai v ON v.MaXe=b.MaXe WHERE c.MaGioHang=1
 FOR XML PATH(''Dong''),ROOT(''GioHang''),TYPE);
SET @PhiGiao=0;
INSERT @Result EXEC dbo.usp_DatHang 4,N''Khách DEMO'',''0900000004'',''TaiCuaHang'',NULL,NULL,1,@PhiGiao,@GioXacNhan;
SELECT @Don=MaDonHang FROM @Result; DELETE @Result;
EXEC dbo.usp_ThanhToanMoPhong @Don,2; EXEC dbo.usp_DoiTrangThaiDon @Don,2,''DaXacNhan'';
SELECT @CT=MaChiTietDon FROM dbo.ChiTietDonHang WHERE MaDonHang=@Don;
EXEC dbo.usp_GhiXeBanGiao @CT,1,''DEMO-KHUNG-001'',''DEMO-MAY-001'',2;
EXEC dbo.usp_GhiXeBanGiao @CT,2,''DEMO-KHUNG-002'',NULL,2;
EXEC dbo.usp_XacNhanBanGiao @Don,2;
EXEC dbo.usp_DoiTrangThaiDon @Don,2,''HoanTat'';
INSERT dbo.DanhGia(MaKhachHang,MaXe,SoSao,NoiDung) VALUES(4,1,5,N''Đánh giá DEMO để kiểm tra giao diện.'');
INSERT dbo.PhieuBaoHanh(MaXeBanGiao,MaChiNhanh,NguoiTiepNhan,SoKmHienTai,MoTaLoi) SELECT MaXeBanGiao,1,2,100,N''Lỗi DEMO để kiểm tra tiếp nhận'' FROM dbo.XeBanGiao WHERE SoKhung=''DEMO-KHUNG-001'';
INSERT dbo.ChiTietGioHang(MaGioHang,MaBienThe,SoLuong) VALUES(1,2,1);
SELECT @GioXacNhan=(
 SELECT c.MaBienThe AS [@MaBienThe],c.SoLuong AS [@SoLuong],v.GiaBan AS [@DonGia]
 FROM dbo.ChiTietGioHang c JOIN dbo.BienTheXe b ON b.MaBienThe=c.MaBienThe
 JOIN dbo.v_GiaXeHienTai v ON v.MaXe=b.MaXe WHERE c.MaGioHang=1
 FOR XML PATH(''Dong''),ROOT(''GioHang''),TYPE);
SET @PhiGiao=(SELECT PhiGiaoHang FROM dbo.ChiNhanh WHERE MaChiNhanh=1);
INSERT @Result EXEC dbo.usp_DatHang 4,N''Khách DEMO'',''0900000004'',''GiaoTanNoi'',N''Địa chỉ giao DEMO'',NULL,1,@PhiGiao,@GioXacNhan;
SELECT @Don=MaDonHang FROM @Result; DELETE @Result;
EXEC dbo.usp_ThanhToanMoPhong @Don,2; EXEC dbo.usp_DoiTrangThaiDon @Don,4,''DaHuy'',N''Hủy đơn DEMO'';
INSERT dbo.ChiTietGioHang(MaGioHang,MaBienThe,SoLuong) VALUES(1,3,1);
SELECT @GioXacNhan=(
 SELECT c.MaBienThe AS [@MaBienThe],c.SoLuong AS [@SoLuong],v.GiaBan AS [@DonGia]
 FROM dbo.ChiTietGioHang c JOIN dbo.BienTheXe b ON b.MaBienThe=c.MaBienThe
 JOIN dbo.v_GiaXeHienTai v ON v.MaXe=b.MaXe WHERE c.MaGioHang=1
 FOR XML PATH(''Dong''),ROOT(''GioHang''),TYPE);
SET @PhiGiao=(SELECT PhiGiaoHang FROM dbo.ChiNhanh WHERE MaChiNhanh=1);
INSERT @Result EXEC dbo.usp_DatHang 4,N''Khách DEMO'',''0900000004'',''GiaoTanNoi'',N''Địa chỉ giao DEMO'',NULL,1,@PhiGiao,@GioXacNhan;
SELECT @Don=MaDonHang FROM @Result; DELETE @Result;
EXEC dbo.usp_DoiTrangThaiDon @Don,2,''DaXacNhan''; EXEC dbo.usp_DoiTrangThaiDon @Don,2,''DangGiao'';
INSERT dbo.ChiTietGioHang(MaGioHang,MaBienThe,SoLuong) VALUES(1,4,1);
SELECT @GioXacNhan=(
 SELECT c.MaBienThe AS [@MaBienThe],c.SoLuong AS [@SoLuong],v.GiaBan AS [@DonGia]
 FROM dbo.ChiTietGioHang c JOIN dbo.BienTheXe b ON b.MaBienThe=c.MaBienThe
 JOIN dbo.v_GiaXeHienTai v ON v.MaXe=b.MaXe WHERE c.MaGioHang=1
 FOR XML PATH(''Dong''),ROOT(''GioHang''),TYPE);
SET @PhiGiao=0;
INSERT @Result EXEC dbo.usp_DatHang 4,N''Khách DEMO'',''0900000004'',''TaiCuaHang'',NULL,NULL,1,@PhiGiao,@GioXacNhan;
COMMIT;';
END;
GO

-- KHOI_TAO - batch 26/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'SELECT * FROM dbo.v_DoanhThuNgay;
PRINT N''Du lieu DEMO da tao: 3 chi nhanh, 4 tai khoan, 4 don (hoan tat, huy, dang giao, cho xac nhan).'';';
END;
GO

-- KHOI_TAO - batch 27/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'-- 05_KiemTra.sql
-- ============================================================
USE QuanLyXeDien;';
END;
GO

-- KHOI_TAO - batch 28/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'/* Chi doc: moi dong ket qua loi phai rong. */
SELECT @@VERSION AS PhienBanSQLServer,DB_NAME() AS DatabaseHienTai;
SELECT COUNT(*) AS SoBang FROM sys.tables WHERE schema_id=SCHEMA_ID(''dbo'');
SELECT * FROM dbo.v_GiaXeHienTai ORDER BY MaXe;
SELECT * FROM dbo.v_DoanhThuNgay ORDER BY NgayVietNam,MaChiNhanh;
SELECT lx.TenLoaiXe,COUNT(x.MaXe) AS SoXe FROM dbo.LoaiXe lx
 LEFT JOIN dbo.Xe x ON x.MaLoaiXe=lx.MaLoaiXe GROUP BY lx.TenLoaiXe ORDER BY lx.TenLoaiXe;
SELECT x.TenXe,COUNT(a.MaAnh) AS SoAnh,
 SUM(CASE WHEN a.AnhChinh=1 THEN 1 ELSE 0 END) AS SoAnhChinh
 FROM dbo.Xe x LEFT JOIN dbo.AnhXe a ON a.MaXe=x.MaXe
 GROUP BY x.TenXe HAVING SUM(CASE WHEN a.AnhChinh=1 THEN 1 ELSE 0 END)<>1;
SELECT x.TenXe,m.TenMau AS MauChuaCoAnh
 FROM dbo.BienTheXe b JOIN dbo.Xe x ON b.MaXe=x.MaXe
 JOIN dbo.MauSac m ON m.MaMau=b.MaMau
 WHERE NOT EXISTS (SELECT 1 FROM dbo.AnhXe a WHERE a.MaBienThe=b.MaBienThe)
 ORDER BY x.TenXe,m.TenMau;
-- SQL Server KHÔNG thể xác minh file có thật trên ổ đĩa của máy chủ IIS.
-- Kiểm tra đường dẫn vật lý ~/Content/Img/ sau khi giải nén/copy ảnh vào dự án.

SELECT * FROM dbo.TonKho WHERE SoLuongTon<0 OR SoLuongGiu<0 OR SoLuongGiu>SoLuongTon;
SELECT d.MaDonHang,d.TienHang,SUM(c.ThanhTien) AS TongChiTiet
 FROM dbo.DonHang d LEFT JOIN dbo.ChiTietDonHang c ON c.MaDonHang=d.MaDonHang
 GROUP BY d.MaDonHang,d.TienHang HAVING d.TienHang<>COALESCE(SUM(c.ThanhTien),0);
SELECT t.MaTonKho,t.SoLuongGiu,COALESCE(h.SoGiuDung,0) AS SoGiuDung
 FROM dbo.TonKho t LEFT JOIN (
 SELECT d.MaChiNhanh,c.MaBienThe,SUM(c.SoLuong) AS SoGiuDung
 FROM dbo.DonHang d JOIN dbo.ChiTietDonHang c ON c.MaDonHang=d.MaDonHang
 WHERE d.TrangThai IN (''ChoXacNhan'',''DaXacNhan'',''DangGiao'') GROUP BY d.MaChiNhanh,c.MaBienThe
 ) h ON h.MaChiNhanh=t.MaChiNhanh AND h.MaBienThe=t.MaBienThe
 WHERE t.SoLuongGiu<>COALESCE(h.SoGiuDung,0);
SELECT t.* FROM dbo.ThanhToan t JOIN dbo.DonHang d ON d.MaDonHang=t.MaDonHang
 WHERE t.SoTien<>d.TongThanhToan OR (d.TrangThai=''HoanTat'' AND t.TrangThai<>''ThanhCong'');
SELECT c.MaChiTietDon,c.SoLuong,COUNT(g.MaXeBanGiao) AS SoXeGiao
 FROM dbo.ChiTietDonHang c JOIN dbo.DonHang d ON d.MaDonHang=c.MaDonHang
 LEFT JOIN dbo.XeBanGiao g ON g.MaChiTietDon=c.MaChiTietDon
 WHERE d.TrangThai=''HoanTat'' GROUP BY c.MaChiTietDon,c.SoLuong
 HAVING c.SoLuong<>COUNT(g.MaXeBanGiao);
SELECT a.MaKhuyenMai,b.MaKhuyenMai FROM dbo.KhuyenMai a JOIN dbo.KhuyenMai b
 ON a.MaXe=b.MaXe AND a.MaKhuyenMai<b.MaKhuyenMai
 AND a.BatDau<b.KetThuc AND b.BatDau<a.KetThuc
 WHERE a.HoatDong=1 AND b.HoatDong=1;
/* Reconcile ton kho trong pham vi khong dieu chinh/chuyen kho/tra hang. */
SELECT t.MaTonKho,t.SoLuongTon,COALESCE(n.SoNhap,0)-COALESCE(b.SoBan,0) AS TonDung
FROM dbo.TonKho t LEFT JOIN(
 SELECT p.MaChiNhanh,c.MaBienThe,SUM(c.SoLuong) AS SoNhap FROM dbo.PhieuNhap p
 JOIN dbo.ChiTietPhieuNhap c ON c.MaPhieuNhap=p.MaPhieuNhap WHERE p.TrangThai=''DaNhap''
 GROUP BY p.MaChiNhanh,c.MaBienThe
) n ON n.MaChiNhanh=t.MaChiNhanh AND n.MaBienThe=t.MaBienThe LEFT JOIN(
 SELECT d.MaChiNhanh,c.MaBienThe,SUM(c.SoLuong) AS SoBan FROM dbo.DonHang d
 JOIN dbo.ChiTietDonHang c ON c.MaDonHang=d.MaDonHang WHERE d.TrangThai=''HoanTat''
 GROUP BY d.MaChiNhanh,c.MaBienThe
) b ON b.MaChiNhanh=t.MaChiNhanh AND b.MaBienThe=t.MaBienThe
WHERE t.SoLuongTon<>COALESCE(n.SoNhap,0)-COALESCE(b.SoBan,0);
DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS;';
END;
GO

-- KHOI_TAO - batch 29/29
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'KHOI_TAO')
BEGIN
    EXEC sys.sp_executesql N'PRINT N''Hoan tat cac phan khoi tao. Xem cac ket qua kiem tra du lieu phia tren.'';';
END;
GO

-- ========================================================
-- PHAN B: BO SUNG (CHI CHAY NEU DB DA CO SCHEMA DAY DU)
-- ========================================================
-- BO_SUNG - batch 1/2
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'BO_SUNG')
BEGIN
    EXEC sys.sp_executesql N'SET XACT_ABORT ON;
BEGIN TRY
 BEGIN TRAN;
 IF OBJECT_ID(''dbo.Xe'',''U'') IS NULL OR OBJECT_ID(''dbo.AnhXe'',''U'') IS NULL OR OBJECT_ID(''dbo.BienTheXe'',''U'') IS NULL OR OBJECT_ID(''dbo.LoaiXe'',''U'') IS NULL
  THROW 50780,N''Chua co schema QuanLyXeDien; hay khoi tao database truoc.'',1;
 IF (SELECT COUNT(*) FROM dbo.Xe WHERE Slug IN (''viper'',''feliz-ii'',''evo'',''feliz-2025'',''theon-s'',''vento-neo'',''vento-s'',''klara-neo'',''klara-s2'',''feliz-neo'',''feliz-s'',''motio'',''evo-grand-lite'',''evo-grand'',''evo-lite-neo'',''evo-neo'',''evo-200-lite'',''evo-200''))<>18
  THROW 50781,N''Khong tim du 18 xe demo; dung de kiem tra truoc khi cap nhat.'',1;
 IF NOT EXISTS(SELECT 1 FROM dbo.LoaiXe WHERE TenLoaiXe=N''Xe máy điện phổ thông'') INSERT dbo.LoaiXe(TenLoaiXe) VALUES(N''Xe máy điện phổ thông'');
 IF NOT EXISTS(SELECT 1 FROM dbo.LoaiXe WHERE TenLoaiXe=N''Xe máy điện trung cấp'') INSERT dbo.LoaiXe(TenLoaiXe) VALUES(N''Xe máy điện trung cấp'');
 IF NOT EXISTS(SELECT 1 FROM dbo.LoaiXe WHERE TenLoaiXe=N''Xe máy điện cao cấp'') INSERT dbo.LoaiXe(TenLoaiXe) VALUES(N''Xe máy điện cao cấp'');
 IF NOT EXISTS(SELECT 1 FROM dbo.LoaiXe WHERE TenLoaiXe=N''Xe đạp điện'') INSERT dbo.LoaiXe(TenLoaiXe) VALUES(N''Xe đạp điện'');
 -- Phan loai demo dua vao nhom ten/model; can duoc ca nhom thong nhat truoc khi chot.
 UPDATE x SET MaLoaiXe=l.MaLoaiXe FROM dbo.Xe x CROSS JOIN dbo.LoaiXe l WHERE x.MaLoaiXe<>l.MaLoaiXe AND l.TenLoaiXe=N''Xe máy điện phổ thông'' AND x.Slug IN (''evo'',''motio'',''evo-grand-lite'',''evo-grand'',''evo-lite-neo'',''evo-neo'',''evo-200-lite'',''evo-200'');
 UPDATE x SET MaLoaiXe=l.MaLoaiXe FROM dbo.Xe x CROSS JOIN dbo.LoaiXe l WHERE x.MaLoaiXe<>l.MaLoaiXe AND l.TenLoaiXe=N''Xe máy điện trung cấp'' AND x.Slug IN (''feliz-ii'',''feliz-2025'',''klara-neo'',''klara-s2'',''feliz-neo'',''feliz-s'');
 UPDATE x SET MaLoaiXe=l.MaLoaiXe FROM dbo.Xe x CROSS JOIN dbo.LoaiXe l WHERE x.MaLoaiXe<>l.MaLoaiXe AND l.TenLoaiXe=N''Xe máy điện cao cấp'' AND x.Slug IN (''viper'',''theon-s'',''vento-neo'',''vento-s'');
DECLARE @DanhSachAnh TABLE(Slug varchar(160), TenMau nvarchar(60) NULL, TenFile nvarchar(200), AnhChinh bit);
INSERT INTO @DanhSachAnh(Slug,TenMau,TenFile,AnhChinh) VALUES
 (''viper'',NULL,N''viper-den.jpg'',1),
 (''viper'',N''Đen'',N''viper-den.jpg'',0),
 (''viper'',N''Đỏ đen'',N''viper-doden.jpg'',0),
 (''viper'',N''Trắng'',N''viper-trang.jpg'',0),
 (''viper'',N''Vàng cát'',N''viper-vangcatden.jpg'',0),
 (''viper'',N''Xám xi măng'',N''viper-xamximang.jpg'',0),
 (''feliz-ii'',NULL,N''feliz-den.jpg'',1),
 (''feliz-ii'',N''Đen'',N''feliz-den.jpg'',0),
 (''feliz-ii'',N''Đỏ Candy'',N''feliz-docandy.jpg'',0),
 (''evo'',NULL,N''evo-den.jpg'',1),
 (''evo'',N''Đỏ'',N''evo-do.jpg'',0),
 (''evo'',N''Đen'',N''evo-den.jpg'',0),
 (''feliz-2025'',NULL,N''feliz25-xanholiu.jpg'',1),
 (''feliz-2025'',N''Xanh Oliu'',N''feliz25-xanholiu.jpg'',0),
 (''feliz-2025'',N''Xanh Rêu'',N''feliz25-xanhreu.jpg'',0),
 (''feliz-2025'',N''Vàng'',N''feliz25-vang.jpg'',0),
 (''theon-s'',NULL,N''theons-trang.jpg'',1),
 (''theon-s'',N''Trắng'',N''theons-trang.jpg'',0),
 (''theon-s'',N''Đen'',N''theons-den.jpg'',0),
 (''theon-s'',N''Đỏ'',N''theons-do.jpg'',0),
 (''vento-neo'',NULL,N''ventoneo-xam.jpg'',1),
 (''vento-neo'',N''Xám'',N''ventoneo-xam.jpg'',0),
 (''vento-neo'',N''Vàng'',N''ventoneo-vang.jpg'',0),
 (''vento-neo'',N''Trắng'',N''ventoneo-trang.jpg'',0),
 (''vento-s'',NULL,N''ventos-xanhngoc.jpg'',1),
 (''vento-s'',N''Xanh Ngọc'',N''ventos-xanhngoc.jpg'',0),
 (''vento-s'',N''Cam'',N''ventos-cam.jpg'',0),
 (''vento-s'',N''Đen'',N''ventos-den.jpg'',0),
 (''klara-neo'',NULL,N''klaraneo-trang.jpg'',1),
 (''klara-neo'',N''Trắng'',N''klaraneo-trang.jpg'',0),
 (''klara-neo'',N''Đen'',N''klaraneo-den.jpg'',0),
 (''klara-neo'',N''Đỏ'',N''klaraneo-do.jpg'',0),
 (''klara-s2'',NULL,N''klaras-xanhluc.jpg'',1),
 (''klara-s2'',N''Xanh Lục'',N''klaras-xanhluc.jpg'',0),
 (''klara-s2'',N''Đỏ'',N''klaras-do.jpg'',0),
 (''klara-s2'',N''Đen'',N''klaras-den.jpg'',0),
 (''feliz-neo'',NULL,N''felizneo-xanhreu.jpg'',1),
 (''feliz-neo'',N''Xanh Rêu'',N''felizneo-xanhreu.jpg'',0),
 (''feliz-neo'',N''Xám'',N''felizneo-xam.jpg'',0),
 (''feliz-neo'',N''Trắng'',N''felizneo-trang.jpg'',0),
 (''feliz-s'',NULL,N''felizs-do.jpg'',1),
 (''feliz-s'',N''Đỏ'',N''felizs-do.jpg'',0),
 (''feliz-s'',N''Xanh Rêu'',N''felizs-xanhreu.jpg'',0),
 (''motio'',NULL,N''motio.jpg'',1),
 (''motio'',N''Vàng'',N''motio-vang.jpg'',0),
 (''motio'',N''Trắng'',N''motio-trang.jpg'',0),
 (''evo-grand-lite'',NULL,N''evograndlite-den.jpg'',1),
 (''evo-grand-lite'',N''Tím'',N''evograndlite-tim.jpg'',0),
 (''evo-grand-lite'',N''Trắng'',N''evograndlite-trang.jpg'',0),
 (''evo-grand-lite'',N''Đen'',N''evograndlite-den.jpg'',0),
 (''evo-grand'',NULL,N''evogrand-xanholiu.jpg'',1),
 (''evo-grand'',N''Xanh Oliu'',N''evogrand-xanholiu.jpg'',0),
 (''evo-grand'',N''Trắng'',N''evogrand-trang.jpg'',0),
 (''evo-lite-neo'',NULL,N''evoliteneo-do.jpg'',1),
 (''evo-lite-neo'',N''Đỏ'',N''evoliteneo-do.jpg'',0),
 (''evo-lite-neo'',N''Trắng'',N''evoliteneo-trang.jpg'',0),
 (''evo-lite-neo'',N''Đen'',N''evoliteneo-den.jpg'',0),
 (''evo-neo'',NULL,N''evoneo-den.jpg'',1),
 (''evo-neo'',N''Đen'',N''evoneo-den.jpg'',0),
 (''evo-neo'',N''Đỏ'',N''evoneo-do.jpg'',0),
 (''evo-neo'',N''Trắng'',N''evoneo-trang.jpg'',0),
 (''evo-200-lite'',NULL,N''evo200lite-xanhtim.jpg'',1),
 (''evo-200-lite'',N''Xanh Tím'',N''evo200lite-xanhtim.jpg'',0),
 (''evo-200-lite'',N''Trắng'',N''evo200lite-trang.jpg'',0),
 (''evo-200-lite'',N''Đen'',N''evo200lite-den.jpg'',0),
 (''evo-200'',NULL,N''evo200-trang.jpg'',1),
 (''evo-200'',N''Trắng'',N''evo200-trang.jpg'',0),
 (''evo-200'',N''Đen'',N''evo200-den.jpg'',0),
 (''evo-200'',N''Đỏ'',N''evo200-do.jpg'',0);
IF EXISTS (SELECT 1 FROM @DanhSachAnh a LEFT JOIN dbo.Xe x ON x.Slug=a.Slug LEFT JOIN dbo.MauSac m ON m.TenMau=a.TenMau WHERE x.MaXe IS NULL OR (a.TenMau IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.BienTheXe b WHERE b.MaXe=x.MaXe AND b.MaMau=m.MaMau)))
    THROW 50603, N''Ánh xạ xe/màu không hợp lệ; dừng nhập ảnh.'', 1;

 -- Khong ghi de cac anh da duoc them bang tay. Chi bo sung ban ghi chua ton tai.
 INSERT dbo.AnhXe(MaXe,MaBienThe,DuongDan,MoTaAnh,ThuTu,AnhChinh)
 SELECT x.MaXe,b.MaBienThe,N''~/Content/Img/''+a.TenFile,
 CASE WHEN a.TenMau IS NULL THEN N''Ảnh đại diện sản phẩm'' ELSE N''Ảnh màu ''+a.TenMau END,
 CASE WHEN a.AnhChinh=1 THEN 0 ELSE 1 END,
 CASE WHEN a.AnhChinh=1 AND NOT EXISTS (SELECT 1 FROM dbo.AnhXe old WHERE old.MaXe=x.MaXe AND old.AnhChinh=1) THEN CONVERT(bit,1) ELSE CONVERT(bit,0) END
 FROM @DanhSachAnh a JOIN dbo.Xe x ON x.Slug=a.Slug
 LEFT JOIN dbo.MauSac m ON m.TenMau=a.TenMau
 LEFT JOIN dbo.BienTheXe b ON b.MaXe=x.MaXe AND b.MaMau=m.MaMau
 WHERE NOT EXISTS(SELECT 1 FROM dbo.AnhXe old WHERE old.MaXe=x.MaXe
     AND old.DuongDan=N''~/Content/Img/''+a.TenFile
     AND ((a.TenMau IS NULL AND old.MaBienThe IS NULL) OR old.MaBienThe=b.MaBienThe))
 AND (a.AnhChinh=1 OR NOT EXISTS(SELECT 1 FROM dbo.AnhXe old WHERE old.MaBienThe=b.MaBienThe));
 COMMIT;
END TRY
BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK;
 THROW;
END CATCH;';
END;
GO

-- BO_SUNG - batch 2/2
IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'BO_SUNG')
BEGIN
    EXEC sys.sp_executesql N'SELECT l.TenLoaiXe,COUNT(x.MaXe) AS SoXe FROM dbo.LoaiXe l LEFT JOIN dbo.Xe x ON x.MaLoaiXe=l.MaLoaiXe GROUP BY l.TenLoaiXe;
SELECT x.TenXe,m.TenMau AS MauChuaCoAnh FROM dbo.BienTheXe b JOIN dbo.Xe x ON x.MaXe=b.MaXe JOIN dbo.MauSac m ON m.MaMau=b.MaMau WHERE NOT EXISTS(SELECT 1 FROM dbo.AnhXe a WHERE a.MaBienThe=b.MaBienThe) ORDER BY x.TenXe,m.TenMau;
SELECT x.TenXe,COUNT(a.MaAnh) AS SoAnh FROM dbo.Xe x LEFT JOIN dbo.AnhXe a ON a.MaXe=x.MaXe GROUP BY x.TenXe ORDER BY x.TenXe;
-- CHUA XAC MINH: FELIZ II dung anh feliz-*; KLARA S2 dung anh klaras-*.
-- CHUA CO ANH MAU DUOC DOI CHIEU: FELIZ II/Trang, EVO/Trang, FELIZ S/Bac, MOTIO/Hong, EVO GRAND/Vang.
-- KHONG tu y doi mau/model va KHONG reset database hay test voi du lieu that.';
END;
GO

-- Quyen runtime theo doi tuong; DBA gan database user sau khi doi chieu danh tinh.
IF DATABASE_PRINCIPAL_ID(N'WebQuanLyXeDien') IS NULL
    CREATE ROLE WebQuanLyXeDien AUTHORIZATION dbo;
ELSE IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name=N'WebQuanLyXeDien' AND type='R')
    THROW 50803,N'Ten WebQuanLyXeDien da duoc dung cho principal khac.',1;
GRANT SELECT ON OBJECT::dbo.NguoiDung TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.VaiTro TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.ChiNhanh TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.LoaiXe TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.Xe TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.BienTheXe TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.MauSac TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.AnhXe TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.KhuyenMai TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.GioHang TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.ChiTietGioHang TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.DonHang TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.ChiTietDonHang TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.ThanhToan TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.LichSuDonHang TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.XeBanGiao TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.DanhGia TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.ChinhSachBaoHanh TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.v_GiaXeHienTai TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.v_TonKhoKhaDung TO WebQuanLyXeDien;
GRANT SELECT ON OBJECT::dbo.v_DoanhThuNgay TO WebQuanLyXeDien;
GRANT EXECUTE ON OBJECT::dbo.usp_DatHang TO WebQuanLyXeDien;
GRANT EXECUTE ON OBJECT::dbo.usp_DoiTrangThaiDon TO WebQuanLyXeDien;
GRANT EXECUTE ON OBJECT::dbo.usp_ThanhToanMoPhong TO WebQuanLyXeDien;
GRANT EXECUTE ON OBJECT::dbo.usp_GhiXeBanGiao TO WebQuanLyXeDien;
GRANT EXECUTE ON OBJECT::dbo.usp_XacNhanBanGiao TO WebQuanLyXeDien;
GRANT INSERT ON OBJECT::dbo.NguoiDung TO WebQuanLyXeDien;
GRANT INSERT ON OBJECT::dbo.GioHang TO WebQuanLyXeDien;
GRANT INSERT, DELETE ON OBJECT::dbo.ChiTietGioHang TO WebQuanLyXeDien;
GRANT INSERT, DELETE ON OBJECT::dbo.Xe TO WebQuanLyXeDien;
GRANT INSERT, DELETE ON OBJECT::dbo.LoaiXe TO WebQuanLyXeDien;
GRANT INSERT, DELETE ON OBJECT::dbo.KhuyenMai TO WebQuanLyXeDien;
GRANT INSERT, DELETE ON OBJECT::dbo.AnhXe TO WebQuanLyXeDien;
GRANT UPDATE ON OBJECT::dbo.NguoiDung (MatKhauBam,Salt,SoVongLap) TO WebQuanLyXeDien;
GRANT UPDATE ON OBJECT::dbo.GioHang (MaChiNhanh) TO WebQuanLyXeDien;
GRANT UPDATE ON OBJECT::dbo.ChiTietGioHang (SoLuong) TO WebQuanLyXeDien;
GRANT UPDATE ON OBJECT::dbo.Xe (MaLoaiXe,TenXe,Slug,ThuongHieu,GiaNiemYet,MoTa,ThongSo,HoatDong,NoiBat) TO WebQuanLyXeDien;
GRANT UPDATE ON OBJECT::dbo.LoaiXe (TenLoaiXe,HoatDong) TO WebQuanLyXeDien;
GRANT UPDATE ON OBJECT::dbo.KhuyenMai (MaXe,KieuGiam,GiaTri,BatDau,KetThuc,HoatDong) TO WebQuanLyXeDien;
GRANT UPDATE ON OBJECT::dbo.AnhXe (DuongDan) TO WebQuanLyXeDien;
GRANT INSERT ON OBJECT::dbo.MauSac TO WebQuanLyXeDien;
GRANT INSERT ON OBJECT::dbo.BienTheXe TO WebQuanLyXeDien;
GRANT UPDATE ON OBJECT::dbo.BienTheXe (MaMau) TO WebQuanLyXeDien;
GRANT SELECT, INSERT ON OBJECT::dbo.TonKho TO WebQuanLyXeDien;
GRANT UPDATE ON OBJECT::dbo.TonKho (SoLuongTon) TO WebQuanLyXeDien;
GRANT UPDATE ON OBJECT::dbo.KhuyenMai (TenKhuyenMai) TO WebQuanLyXeDien;

IF NOT EXISTS (SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'QuanLyXeDienSchemaVersion')
    EXEC sys.sp_addextendedproperty @name=N'QuanLyXeDienSchemaVersion',@value=N'QA04';
ELSE IF EXISTS (SELECT 1 FROM sys.extended_properties WHERE class=0 AND name=N'QuanLyXeDienSchemaVersion' AND CONVERT(nvarchar(128),value)<>N'QA04')
    THROW 50804,N'Catalog co phien ban schema khac. Kiem tra goi nang cap phu hop.',1;

IF EXISTS (SELECT 1 FROM #QuanLyXeDien_CheDo WHERE CheDo = 'BO_SUNG')
    COMMIT;
GO

PRINT N'Hoan tat SQL mot file. Kiem tra cac bang, danh muc va duong dan anh trong ket qua phia tren.';
SELECT CheDo AS CheDoDaChay FROM #QuanLyXeDien_CheDo;
SELECT CONVERT(nvarchar(128),value) AS PhienBanSchema
FROM sys.extended_properties WHERE class=0 AND name=N'QuanLyXeDienSchemaVersion';
DROP TABLE #QuanLyXeDien_CheDo;
GO
