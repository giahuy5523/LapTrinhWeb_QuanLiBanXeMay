-- Update only the checkout procedure in the existing QuanLyXeDien database.
-- Run in SSMS against the same SQL Server instance used by the web app.
USE QuanLyXeDien;
GO
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
ALTER PROCEDURE dbo.usp_DatHang
 @MaKhachHang int,@TenNguoiNhan nvarchar(100),@DienThoai varchar(20),
 @HinhThucNhan varchar(15),@DiaChi nvarchar(300)=NULL,@GhiChu nvarchar(500)=NULL,
 @MaChiNhanhXacNhan int,@PhiGiaoXacNhan decimal(18,0),@GioXacNhan xml AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
 BEGIN TRAN;
 DECLARE @Gio int,@CN int,@Don int,@Phi decimal(18,0),@Ngay datetime2(0)=SYSUTCDATETIME();
 IF NOT EXISTS(SELECT 1 FROM dbo.NguoiDung n WITH(UPDLOCK,HOLDLOCK) JOIN dbo.VaiTro v ON v.MaVaiTro=n.MaVaiTro
 WHERE n.MaNguoiDung=@MaKhachHang AND n.HoatDong=1 AND v.TenVaiTro='KhachHang')
 BEGIN ;THROW 50200,N'Can tai khoan khach hang dang hoat dong.',1; END;
 SELECT @Gio=MaGioHang,@CN=MaChiNhanh FROM dbo.GioHang WITH(UPDLOCK,HOLDLOCK) WHERE MaNguoiDung=@MaKhachHang;
 IF @Gio IS NULL OR NOT EXISTS(SELECT 1 FROM dbo.ChiTietGioHang WITH(UPDLOCK,HOLDLOCK) WHERE MaGioHang=@Gio)
 BEGIN ;THROW 50201,N'Gio hang rong.',1; END;
 IF @HinhThucNhan IS NULL OR @HinhThucNhan NOT IN ('TaiCuaHang','GiaoTanNoi')
 OR @TenNguoiNhan IS NULL OR LEN(LTRIM(RTRIM(@TenNguoiNhan)))=0
 OR @DienThoai IS NULL OR LEN(LTRIM(RTRIM(@DienThoai)))<8
 OR (@HinhThucNhan='GiaoTanNoi' AND (@DiaChi IS NULL OR LEN(LTRIM(RTRIM(@DiaChi)))=0))
 BEGIN ;THROW 50202,N'Thong tin nhan xe khong hop le.',1; END;
 SELECT @Phi=CASE WHEN @HinhThucNhan='TaiCuaHang' THEN 0 ELSE PhiGiaoHang END
 FROM dbo.ChiNhanh WITH(HOLDLOCK) WHERE MaChiNhanh=@CN AND HoatDong=1;
 IF @Phi IS NULL BEGIN ;THROW 50203,N'Chi nhanh da ngung hoat dong.',1; END;
 DECLARE @Hang TABLE(MaBienThe int PRIMARY KEY,SL int,TenXe nvarchar(150),Mau nvarchar(60),Gia decimal(18,0),Giam decimal(18,0),KM int);
 INSERT @Hang SELECT c.MaBienThe,c.SoLuong,x.TenXe,m.TenMau,x.GiaNiemYet,
 CONVERT(decimal(18,0),CASE WHEN k.MaKhuyenMai IS NULL THEN 0
 WHEN k.KieuGiam='PhanTram' THEN ROUND(x.GiaNiemYet*k.GiaTri/100,0)
 WHEN k.GiaTri>x.GiaNiemYet THEN x.GiaNiemYet ELSE k.GiaTri END),k.MaKhuyenMai
 FROM dbo.ChiTietGioHang c WITH(UPDLOCK,HOLDLOCK)
 JOIN dbo.BienTheXe b WITH(HOLDLOCK) ON b.MaBienThe=c.MaBienThe AND b.HoatDong=1
 JOIN dbo.Xe x WITH(HOLDLOCK) ON x.MaXe=b.MaXe AND x.HoatDong=1
 JOIN dbo.LoaiXe l WITH(HOLDLOCK) ON l.MaLoaiXe=x.MaLoaiXe AND l.HoatDong=1
 JOIN dbo.MauSac m ON m.MaMau=b.MaMau
 LEFT JOIN dbo.KhuyenMai k WITH(HOLDLOCK) ON k.MaXe=x.MaXe AND k.HoatDong=1 AND k.BatDau<=@Ngay AND @Ngay<k.KetThuc
 WHERE c.MaGioHang=@Gio;
 IF (SELECT COUNT(*) FROM @Hang)<>(SELECT COUNT(*) FROM dbo.ChiTietGioHang WHERE MaGioHang=@Gio)
 BEGIN ;THROW 50204,N'Co xe hoac mau da ngung ban.',1; END;
 DECLARE @SoDong int=(SELECT COUNT(*) FROM @Hang);
 DECLARE @DaXacNhan TABLE(MaBienThe int,SL int,DonGia decimal(18,0));
 INSERT @DaXacNhan(MaBienThe,SL,DonGia)
 SELECT d.value('@MaBienThe','int'),d.value('@SoLuong','int'),d.value('@DonGia','decimal(18,0)')
 FROM @GioXacNhan.nodes('/GioHang/Dong') AS g(d);
 IF @MaChiNhanhXacNhan IS NULL OR @MaChiNhanhXacNhan<>@CN
 OR @PhiGiaoXacNhan IS NULL OR @PhiGiaoXacNhan<>@Phi
 OR (SELECT COUNT(*) FROM @DaXacNhan)<>@SoDong
 OR EXISTS(SELECT MaBienThe,SL,Gia-Giam FROM @Hang EXCEPT SELECT MaBienThe,SL,DonGia FROM @DaXacNhan)
 BEGIN ;THROW 50206,N'Giỏ hàng, giá hoặc phí giao đã thay đổi. Vui lòng kiểm tra và xác nhận lại.',1; END;
 UPDATE t WITH(UPDLOCK) SET SoLuongGiu=t.SoLuongGiu+h.SL FROM dbo.TonKho t
 JOIN @Hang h ON h.MaBienThe=t.MaBienThe
 WHERE t.MaChiNhanh=@CN AND t.SoLuongTon-t.SoLuongGiu>=h.SL;
 IF @@ROWCOUNT<>@SoDong BEGIN ;THROW 50205,N'Khong du xe tai chi nhanh da chon.',1; END;
 INSERT dbo.DonHang(MaKhachHang,MaChiNhanh,TenNguoiNhan,DienThoaiNhan,HinhThucNhan,DiaChiNhan,TienHang,PhiGiaoHang,NgayDat,GhiChu)
 SELECT @MaKhachHang,@CN,@TenNguoiNhan,@DienThoai,@HinhThucNhan,@DiaChi,SUM((Gia-Giam)*SL),@Phi,@Ngay,@GhiChu FROM @Hang;
 SET @Don=CONVERT(int,SCOPE_IDENTITY());
 INSERT dbo.ChiTietDonHang(MaDonHang,MaBienThe,MaKhuyenMai,TenXeLucMua,MauLucMua,SoLuong,GiaGoc,GiamMoiXe)
 SELECT @Don,MaBienThe,KM,TenXe,Mau,SL,Gia,Giam FROM @Hang;
 INSERT dbo.ThanhToan(MaDonHang,SoTien) SELECT @Don,TongThanhToan FROM dbo.DonHang WHERE MaDonHang=@Don;
 INSERT dbo.LichSuDonHang(MaDonHang,TrangThaiMoi,NguoiThucHien) VALUES(@Don,'ChoXacNhan',@MaKhachHang);
 DELETE dbo.ChiTietGioHang WHERE MaGioHang=@Gio;
 COMMIT;
 SELECT @Don AS MaDonHang;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK; THROW; END CATCH;
END;
GO
