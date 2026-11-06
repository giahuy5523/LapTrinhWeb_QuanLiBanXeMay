using System; using System.Collections.Generic; using System.Data.Entity; using System.Data.Entity.Infrastructure;
namespace LapTrinhWeb_QuanLiBanXeMay.Models {
public partial class QuanLyXeDienEntities : DbContext {
static QuanLyXeDienEntities() { Database.SetInitializer<QuanLyXeDienEntities>(null); }
public QuanLyXeDienEntities() : base("name=QuanLyXeDienEntities") { Configuration.LazyLoadingEnabled = false; Configuration.ProxyCreationEnabled = false; }
public QuanLyXeDienEntities(string connection) : base(connection) { Configuration.LazyLoadingEnabled = false; Configuration.ProxyCreationEnabled = false; }
protected override void OnModelCreating(DbModelBuilder builder) { throw new UnintentionalCodeFirstException(); }
public DbSet<AnhXe> AnhXe { get; set; }
public DbSet<BienTheXe> BienTheXe { get; set; }
public DbSet<ChiNhanh> ChiNhanh { get; set; }
public DbSet<ChinhSachBaoHanh> ChinhSachBaoHanh { get; set; }
public DbSet<ChiTietDonHang> ChiTietDonHang { get; set; }
public DbSet<ChiTietGioHang> ChiTietGioHang { get; set; }
public DbSet<ChiTietPhieuNhap> ChiTietPhieuNhap { get; set; }
public DbSet<DangNhapNgoai> DangNhapNgoai { get; set; }
public DbSet<DanhGia> DanhGia { get; set; }
public DbSet<DonHang> DonHang { get; set; }
public DbSet<GioHang> GioHang { get; set; }
public DbSet<KhuyenMai> KhuyenMai { get; set; }
public DbSet<LichSuDonHang> LichSuDonHang { get; set; }
public DbSet<LoaiXe> LoaiXe { get; set; }
public DbSet<MauSac> MauSac { get; set; }
public DbSet<NguoiDung> NguoiDung { get; set; }
public DbSet<NhaCungCap> NhaCungCap { get; set; }
public DbSet<PhieuBaoHanh> PhieuBaoHanh { get; set; }
public DbSet<PhieuNhap> PhieuNhap { get; set; }
public DbSet<ThanhToan> ThanhToan { get; set; }
public DbSet<TokenTaiKhoan> TokenTaiKhoan { get; set; }
public DbSet<TonKho> TonKho { get; set; }
public DbSet<VaiTro> VaiTro { get; set; }
public DbSet<Xe> Xe { get; set; }
public DbSet<XeBanGiao> XeBanGiao { get; set; }
public DbSet<v_DoanhThuNgay> v_DoanhThuNgay { get; set; }
public DbSet<v_GiaXeHienTai> v_GiaXeHienTai { get; set; }
public DbSet<v_TonKhoKhaDung> v_TonKhoKhaDung { get; set; }
}
public partial class AnhXe {
public int MaAnh { get; set; }
public int MaXe { get; set; }
public int? MaBienThe { get; set; }
public string DuongDan { get; set; }
public string MoTaAnh { get; set; }
public int ThuTu { get; set; }
public bool AnhChinh { get; set; }
public virtual Xe Xe { get; set; }
}
public partial class BienTheXe {
public int MaBienThe { get; set; }
public int MaXe { get; set; }
public int MaMau { get; set; }
public string SKU { get; set; }
public bool HoatDong { get; set; }
public virtual MauSac MauSac { get; set; }
public virtual Xe Xe { get; set; }
public virtual ICollection<ChiTietDonHang> ChiTietDonHang { get; set; } = new HashSet<ChiTietDonHang>();
public virtual ICollection<ChiTietGioHang> ChiTietGioHang { get; set; } = new HashSet<ChiTietGioHang>();
public virtual ICollection<ChiTietPhieuNhap> ChiTietPhieuNhap { get; set; } = new HashSet<ChiTietPhieuNhap>();
public virtual ICollection<TonKho> TonKho { get; set; } = new HashSet<TonKho>();
}
public partial class ChiNhanh {
public int MaChiNhanh { get; set; }
public string TenChiNhanh { get; set; }
public string DiaChi { get; set; }
public string DienThoai { get; set; }
public decimal PhiGiaoHang { get; set; }
public bool HoatDong { get; set; }
public virtual ICollection<DonHang> DonHang { get; set; } = new HashSet<DonHang>();
public virtual ICollection<GioHang> GioHang { get; set; } = new HashSet<GioHang>();
public virtual ICollection<NguoiDung> NguoiDung { get; set; } = new HashSet<NguoiDung>();
public virtual ICollection<PhieuBaoHanh> PhieuBaoHanh { get; set; } = new HashSet<PhieuBaoHanh>();
public virtual ICollection<PhieuNhap> PhieuNhap { get; set; } = new HashSet<PhieuNhap>();
public virtual ICollection<TonKho> TonKho { get; set; } = new HashSet<TonKho>();
}
public partial class ChinhSachBaoHanh {
public int MaChinhSach { get; set; }
public int MaXe { get; set; }
public string TenChinhSach { get; set; }
public int SoThang { get; set; }
public int? SoKmToiDa { get; set; }
public string NoiDung { get; set; }
public bool HoatDong { get; set; }
public virtual Xe Xe { get; set; }
public virtual ICollection<XeBanGiao> XeBanGiao { get; set; } = new HashSet<XeBanGiao>();
}
public partial class ChiTietDonHang {
public int MaChiTietDon { get; set; }
public int MaDonHang { get; set; }
public int MaBienThe { get; set; }
public int? MaKhuyenMai { get; set; }
public string TenXeLucMua { get; set; }
public string MauLucMua { get; set; }
public int SoLuong { get; set; }
public decimal GiaGoc { get; set; }
public decimal GiamMoiXe { get; set; }
public decimal? DonGia { get; set; }
public decimal? ThanhTien { get; set; }
public virtual BienTheXe BienTheXe { get; set; }
public virtual DonHang DonHang { get; set; }
public virtual KhuyenMai KhuyenMai { get; set; }
public virtual ICollection<XeBanGiao> XeBanGiao { get; set; } = new HashSet<XeBanGiao>();
}
public partial class ChiTietGioHang {
public int MaChiTietGio { get; set; }
public int MaGioHang { get; set; }
public int MaBienThe { get; set; }
public int SoLuong { get; set; }
public virtual BienTheXe BienTheXe { get; set; }
public virtual GioHang GioHang { get; set; }
}
public partial class ChiTietPhieuNhap {
public int MaChiTietNhap { get; set; }
public int MaPhieuNhap { get; set; }
public int MaBienThe { get; set; }
public int SoLuong { get; set; }
public decimal DonGiaNhap { get; set; }
public decimal? ThanhTien { get; set; }
public virtual BienTheXe BienTheXe { get; set; }
public virtual PhieuNhap PhieuNhap { get; set; }
}
public partial class DangNhapNgoai {
public int MaDangNhapNgoai { get; set; }
public int MaNguoiDung { get; set; }
public string NhaCungCap { get; set; }
public string DinhDanhNgoai { get; set; }
public virtual NguoiDung NguoiDung { get; set; }
}
public partial class DanhGia {
public int MaDanhGia { get; set; }
public int MaKhachHang { get; set; }
public int MaXe { get; set; }
public int SoSao { get; set; }
public string NoiDung { get; set; }
public bool HienThi { get; set; }
public DateTime NgayDanhGia { get; set; }
public virtual NguoiDung NguoiDung { get; set; }
public virtual Xe Xe { get; set; }
}
public partial class DonHang {
public int MaDonHang { get; set; }
public int MaKhachHang { get; set; }
public int MaChiNhanh { get; set; }
public string TenNguoiNhan { get; set; }
public string DienThoaiNhan { get; set; }
public string HinhThucNhan { get; set; }
public string DiaChiNhan { get; set; }
public string TrangThai { get; set; }
public decimal TienHang { get; set; }
public decimal PhiGiaoHang { get; set; }
public decimal? TongThanhToan { get; set; }
public DateTime NgayDat { get; set; }
public DateTime? NgayHoanTat { get; set; }
public string GhiChu { get; set; }
public byte[] PhienBan { get; set; }
public virtual ChiNhanh ChiNhanh { get; set; }
public virtual ICollection<ChiTietDonHang> ChiTietDonHang { get; set; } = new HashSet<ChiTietDonHang>();
public virtual NguoiDung NguoiDung { get; set; }
public virtual ICollection<LichSuDonHang> LichSuDonHang { get; set; } = new HashSet<LichSuDonHang>();
public virtual ICollection<ThanhToan> ThanhToan { get; set; } = new HashSet<ThanhToan>();
}
public partial class GioHang {
public int MaGioHang { get; set; }
public int MaNguoiDung { get; set; }
public int MaChiNhanh { get; set; }
public virtual ChiNhanh ChiNhanh { get; set; }
public virtual ICollection<ChiTietGioHang> ChiTietGioHang { get; set; } = new HashSet<ChiTietGioHang>();
public virtual NguoiDung NguoiDung { get; set; }
}
public partial class KhuyenMai {
public int MaKhuyenMai { get; set; }
public int MaXe { get; set; }
public string TenKhuyenMai { get; set; }
public string KieuGiam { get; set; }
public decimal GiaTri { get; set; }
public DateTime BatDau { get; set; }
public DateTime KetThuc { get; set; }
public bool HoatDong { get; set; }
public virtual ICollection<ChiTietDonHang> ChiTietDonHang { get; set; } = new HashSet<ChiTietDonHang>();
public virtual Xe Xe { get; set; }
}
public partial class LichSuDonHang {
public int MaLichSu { get; set; }
public int MaDonHang { get; set; }
public string TrangThaiCu { get; set; }
public string TrangThaiMoi { get; set; }
public int NguoiThucHien { get; set; }
public DateTime ThoiDiem { get; set; }
public string LyDo { get; set; }
public virtual DonHang DonHang { get; set; }
public virtual NguoiDung NguoiDung { get; set; }
}
public partial class LoaiXe {
public int MaLoaiXe { get; set; }
public string TenLoaiXe { get; set; }
public bool HoatDong { get; set; }
public virtual ICollection<Xe> Xe { get; set; } = new HashSet<Xe>();
}
public partial class MauSac {
public int MaMau { get; set; }
public string TenMau { get; set; }
public string MaHex { get; set; }
public virtual ICollection<BienTheXe> BienTheXe { get; set; } = new HashSet<BienTheXe>();
}
public partial class NguoiDung {
public int MaNguoiDung { get; set; }
public int MaVaiTro { get; set; }
public int? MaChiNhanh { get; set; }
public string HoTen { get; set; }
public string Email { get; set; }
public string EmailChuan { get; set; }
public string DienThoai { get; set; }
public string DiaChi { get; set; }
public byte[] MatKhauBam { get; set; }
public byte[] Salt { get; set; }
public int? SoVongLap { get; set; }
public bool EmailDaXacMinh { get; set; }
public bool HoatDong { get; set; }
public DateTime NgayTao { get; set; }
public byte[] PhienBan { get; set; }
public virtual ChiNhanh ChiNhanh { get; set; }
public virtual ICollection<DangNhapNgoai> DangNhapNgoai { get; set; } = new HashSet<DangNhapNgoai>();
public virtual ICollection<DanhGia> DanhGia { get; set; } = new HashSet<DanhGia>();
public virtual ICollection<DonHang> DonHang { get; set; } = new HashSet<DonHang>();
public virtual ICollection<GioHang> GioHang { get; set; } = new HashSet<GioHang>();
public virtual ICollection<LichSuDonHang> LichSuDonHang { get; set; } = new HashSet<LichSuDonHang>();
public virtual VaiTro VaiTro { get; set; }
public virtual ICollection<PhieuBaoHanh> PhieuBaoHanh { get; set; } = new HashSet<PhieuBaoHanh>();
public virtual ICollection<PhieuNhap> PhieuNhap { get; set; } = new HashSet<PhieuNhap>();
public virtual ICollection<TokenTaiKhoan> TokenTaiKhoan { get; set; } = new HashSet<TokenTaiKhoan>();
public virtual ICollection<XeBanGiao> XeBanGiao { get; set; } = new HashSet<XeBanGiao>();
}
public partial class NhaCungCap {
public int MaNhaCungCap { get; set; }
public string TenNhaCungCap { get; set; }
public string DiaChi { get; set; }
public string DienThoai { get; set; }
public string Email { get; set; }
public bool HoatDong { get; set; }
public virtual ICollection<PhieuNhap> PhieuNhap { get; set; } = new HashSet<PhieuNhap>();
}
public partial class PhieuBaoHanh {
public int MaPhieuBaoHanh { get; set; }
public int MaXeBanGiao { get; set; }
public int MaChiNhanh { get; set; }
public int NguoiTiepNhan { get; set; }
public DateTime NgayTiepNhan { get; set; }
public int? SoKmHienTai { get; set; }
public string MoTaLoi { get; set; }
public string TrangThai { get; set; }
public string KetQua { get; set; }
public DateTime? NgayKetThuc { get; set; }
public virtual ChiNhanh ChiNhanh { get; set; }
public virtual NguoiDung NguoiDung { get; set; }
public virtual XeBanGiao XeBanGiao { get; set; }
}
public partial class PhieuNhap {
public int MaPhieuNhap { get; set; }
public int MaChiNhanh { get; set; }
public int MaNhaCungCap { get; set; }
public int NguoiLap { get; set; }
public string TrangThai { get; set; }
public DateTime NgayLap { get; set; }
public DateTime? NgayNhap { get; set; }
public string GhiChu { get; set; }
public virtual ChiNhanh ChiNhanh { get; set; }
public virtual ICollection<ChiTietPhieuNhap> ChiTietPhieuNhap { get; set; } = new HashSet<ChiTietPhieuNhap>();
public virtual NguoiDung NguoiDung { get; set; }
public virtual NhaCungCap NhaCungCap { get; set; }
}
public partial class ThanhToan {
public int MaThanhToan { get; set; }
public int MaDonHang { get; set; }
public string TrangThai { get; set; }
public decimal SoTien { get; set; }
public DateTime? NgayThanhToan { get; set; }
public DateTime? NgayHoanTien { get; set; }
public bool LaMoPhong { get; set; }
public virtual DonHang DonHang { get; set; }
}
public partial class TokenTaiKhoan {
public int MaToken { get; set; }
public int MaNguoiDung { get; set; }
public string LoaiToken { get; set; }
public byte[] TokenBam { get; set; }
public DateTime HetHanLuc { get; set; }
public DateTime? DaDungLuc { get; set; }
public DateTime NgayTao { get; set; }
public virtual NguoiDung NguoiDung { get; set; }
}
public partial class TonKho {
public int MaTonKho { get; set; }
public int MaChiNhanh { get; set; }
public int MaBienThe { get; set; }
public int SoLuongTon { get; set; }
public int SoLuongGiu { get; set; }
public byte[] PhienBan { get; set; }
public virtual BienTheXe BienTheXe { get; set; }
public virtual ChiNhanh ChiNhanh { get; set; }
}
public partial class VaiTro {
public int MaVaiTro { get; set; }
public string TenVaiTro { get; set; }
public virtual ICollection<NguoiDung> NguoiDung { get; set; } = new HashSet<NguoiDung>();
}
public partial class Xe {
public int MaXe { get; set; }
public int MaLoaiXe { get; set; }
public string TenXe { get; set; }
public string Slug { get; set; }
public string ThuongHieu { get; set; }
public decimal GiaNiemYet { get; set; }
public string MoTa { get; set; }
public string ThongSo { get; set; }
public string UrlNguon { get; set; }
public DateTime? NgayDoiChieu { get; set; }
public bool HoatDong { get; set; }
public bool NoiBat { get; set; }
public DateTime NgayTao { get; set; }
public byte[] PhienBan { get; set; }
public virtual ICollection<AnhXe> AnhXe { get; set; } = new HashSet<AnhXe>();
public virtual ICollection<BienTheXe> BienTheXe { get; set; } = new HashSet<BienTheXe>();
public virtual ICollection<ChinhSachBaoHanh> ChinhSachBaoHanh { get; set; } = new HashSet<ChinhSachBaoHanh>();
public virtual ICollection<DanhGia> DanhGia { get; set; } = new HashSet<DanhGia>();
public virtual ICollection<KhuyenMai> KhuyenMai { get; set; } = new HashSet<KhuyenMai>();
public virtual LoaiXe LoaiXe { get; set; }
}
public partial class XeBanGiao {
public int MaXeBanGiao { get; set; }
public int MaChiTietDon { get; set; }
public int SoThuTu { get; set; }
public string SoKhung { get; set; }
public string SoMay { get; set; }
public DateTime NgayBanGiao { get; set; }
public int NguoiBanGiao { get; set; }
public int? MaChinhSach { get; set; }
public string TenChinhSachLucGiao { get; set; }
public int? SoThangBaoHanh { get; set; }
public int? SoKmBaoHanh { get; set; }
public string NoiDungBaoHanhLucGiao { get; set; }
public DateTime? HetHanBaoHanh { get; set; }
public virtual ChinhSachBaoHanh ChinhSachBaoHanh { get; set; }
public virtual ChiTietDonHang ChiTietDonHang { get; set; }
public virtual NguoiDung NguoiDung { get; set; }
public virtual ICollection<PhieuBaoHanh> PhieuBaoHanh { get; set; } = new HashSet<PhieuBaoHanh>();
}
public partial class v_DoanhThuNgay {
public int MaChiNhanh { get; set; }
public DateTime? NgayVietNam { get; set; }
public long? SoDon { get; set; }
public decimal? DoanhThuXe { get; set; }
public decimal? PhiGiaoHang { get; set; }
public decimal? TongThu { get; set; }
}
public partial class v_GiaXeHienTai {
public int MaXe { get; set; }
public string TenXe { get; set; }
public decimal GiaNiemYet { get; set; }
public int? MaKhuyenMai { get; set; }
public decimal? GiaBan { get; set; }
}
public partial class v_TonKhoKhaDung {
public int MaTonKho { get; set; }
public int MaChiNhanh { get; set; }
public int MaBienThe { get; set; }
public int MaXe { get; set; }
public int MaMau { get; set; }
public int SoLuongTon { get; set; }
public int SoLuongGiu { get; set; }
public int? SoLuongCoTheBan { get; set; }
}
}
