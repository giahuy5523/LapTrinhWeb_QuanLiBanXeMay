using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Linq;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class HomeProduct
    {
        public int MaXe { get; set; }
        public string TenXe { get; set; }
        public decimal GiaNiemYet { get; set; }
        public decimal GiaBan { get; set; }
        public string Image { get; set; }
        public string Slug { get; set; }
        public string ThuongHieu { get; set; }
        public int MaLoaiXe { get; set; }
        public bool NoiBat { get; set; }
        public string TenKhuyenMai { get; set; }
        public DateTime? KetThucKhuyenMai { get; set; }
        public List<HomeColor> Colors { get; set; }
        public int KhaDung { get; set; }
    }
    public class VehicleSearchPage
    {
        public string Keyword { get; set; }
        public int? CategoryId { get; set; }
        public string PriceBand { get; set; }
        public List<SearchCategory> Categories { get; set; }
        public List<HomeProduct> Results { get; set; }
    }
    public class SearchCategory
    {
        public int Id { get; set; }
        public string Name { get; set; }
    }
    public class HomeColor
    {
        public int MaBienThe { get; set; }
        public string TenMau { get; set; }
        public string Image { get; set; }
    }
    public class VehicleDetailPage
    {
        public int MaXe { get; set; }
        public string Slug { get; set; }
        public string TenXe { get; set; }
        public string ThuongHieu { get; set; }
        public decimal GiaNiemYet { get; set; }
        public decimal GiaBan { get; set; }
        public string MoTa { get; set; }
        public string ThongSo { get; set; }
        public string AnhChinh { get; set; }
        public string TenKhuyenMai { get; set; }
        public DateTime? KetThucKhuyenMai { get; set; }
        public int? MaBienTheDaChon { get; set; }
        public string TenChiNhanhTonKho { get; set; }
        public int? MaChiNhanh { get; set; }
        public int? MaChiNhanhGioHang { get; set; }
        public string TenChiNhanhGioHang { get; set; }
        public List<ChiNhanh> ChiNhanh { get; set; }
        public bool YeuCauXacNhanDoiChiNhanh { get; set; }
        public string ThongBaoChiNhanh { get; set; }
        public string ThongBaoBienThe { get; set; }
        public List<VehicleColorOption> MauSac { get; set; }
        public List<RelatedVehicle> XeLienQuan { get; set; }
    }
    public class VehicleColorOption
    {
        public int MaBienThe { get; set; }
        public int? KhaDung { get; set; }
        public bool CoBanGhiTonKho { get; set; }
        public string TenMau { get; set; }
        public string MaHex { get; set; }
        public string HinhAnh { get; set; }
        public int SoLuongCoTheBan { get; set; }
    }
    public class RelatedVehicle
    {
        public int MaXe { get; set; }
        public string Slug { get; set; }
        public string TenXe { get; set; }
        public decimal GiaNiemYet { get; set; }
        public decimal GiaBan { get; set; }
        public string HinhAnh { get; set; }
    }
    public class CartLine
    {
        public string HinhAnh { get; set; }
        public int MaXe { get; set; }
        public int MaBienThe { get; set; }
        public string TenXe { get; set; }
        public string TenMau { get; set; }
        public int SoLuong { get; set; }
        public decimal GiaBan { get; set; }
        public int KhaDung { get; set; }
        public decimal ThanhTien { get { return GiaBan * SoLuong; } }
    }
    public class CartPage
    {
        public int? MaChiNhanh { get; set; }
        public List<ChiNhanh> ChiNhanh { get; set; }
        public List<CartLine> Lines { get; set; }
        public List<CartLine> Choices { get; set; }
        public decimal Tong { get { return Lines.Sum(x => x.ThanhTien); } }
    }
    // Model nhận thông tin từ form; kiểm tra dữ liệu trong action DatHang.
    public class CheckoutInput
    {
        [Display(Name = "Tên người nhận")]
        public string TenNguoiNhan { get; set; }

        [Display(Name = "Điện thoại")]
        public string DienThoai { get; set; }

        public string HinhThucNhan { get; set; }

        [Display(Name = "Địa chỉ giao xe")]
        public string DiaChi { get; set; }

        [Display(Name = "Ghi chú")]
        public string GhiChu { get; set; }

        public string Nonce { get; set; }
        public bool XacNhan { get; set; }
    }
    public sealed class OrderListPage
    {
        public List<DonHang> Orders { get; set; }
        public Dictionary<int, string> PaymentStates { get; set; }
        public DateTime? NowUtc { get; set; }
        public DateTime? WarningCutoffUtc { get; set; }
        public int WarningHours { get; set; }
        public bool PendingWarningOnly { get; set; }
    }

    public class OrderPage
    {
        public DonHang Don { get; set; }
        public List<ChiTietDonHang> Lines { get; set; }
        public List<LichSuDonHang> History { get; set; }
        public List<HandoverVehicle> Vehicles { get; set; }
        public ThanhToan Payment { get; set; }
        public bool Staff { get; set; }
        public string[] NextStates { get; set; }
    }
    public class RevenuePage
    {
        public DateTime TuNgay { get; set; }
        public DateTime DenNgay { get; set; }
        public int? MaChiNhanh { get; set; }
        public List<ChiNhanh> Branches { get; set; }
        public bool TheoThang { get; set; }
        public List<RevenueRow> Rows { get; set; }
    }
    public class RevenueRow
    {
        public DateTime Ky { get; set; }
        public int MaChiNhanh { get; set; }
        public long SoDon { get; set; }
        public decimal DoanhThuXe { get; set; }
        public decimal PhiGiaoHang { get; set; }
        public decimal TongThu { get; set; }
    }
    public sealed class HandoverVehicle
    {
        public int MaChiTietDon { get; set; }
        public int SoThuTu { get; set; }
        public string SoKhung { get; set; }
        public string SoMay { get; set; }
        public string TrangThai { get; set; }
        public DateTime? NgayBanGiao { get; set; }
        public byte[] PhienBan { get; set; }
    }

    public static class OrderRules
    {
        public static bool CanConfirmHandover(DonHang order)
        {
            return (order.HinhThucNhan == "TaiCuaHang" && order.TrangThai == "DaXacNhan") ||
                (order.HinhThucNhan == "GiaoTanNoi" && order.TrangThai == "DangGiao");
        }

        public static bool CanPay(DonHang order, ThanhToan payment)
        {
            return payment != null && payment.TrangThai == "ChuaThanhToan" &&
                (order.TrangThai == "ChoXacNhan" || order.TrangThai == "DaXacNhan" || order.TrangThai == "DangGiao");
        }

        public static bool CanComplete(ThanhToan payment, IEnumerable<ChiTietDonHang> lines, IEnumerable<HandoverVehicle> vehicles)
        {
            if (payment == null || payment.TrangThai != "ThanhCong" || lines == null || vehicles == null) return false;
            var orderLines = lines.ToList();
            if (!orderLines.Any()) return false;
            var handedOverCounts = vehicles.Where(vehicle => vehicle.TrangThai == "DaBanGiao")
                .GroupBy(vehicle => vehicle.MaChiTietDon)
                .ToDictionary(group => group.Key, group => group.Count());
            return orderLines.All(line => handedOverCounts.ContainsKey(line.MaChiTietDon) &&
                handedOverCounts[line.MaChiTietDon] == line.SoLuong);
        }

        public static readonly string[] States = { "ChoXacNhan", "DaXacNhan", "DangGiao", "HoanTat", "DaHuy" };
        public static string Label(string state)
        {
            switch (state) {
                case "ChoXacNhan": return "Chờ xác nhận";
                case "DaXacNhan": return "Đã xác nhận";
                case "DangGiao": return "Đang giao";
                case "HoanTat": return "Hoàn tất";
                case "DaHuy": return "Đã hủy";
                default: return state;
            }
        }
        public static string[] Next(DonHang order, bool staff, bool canComplete)
        {
            if (!staff) return order.TrangThai == "ChoXacNhan" ? new[] { "DaHuy" } : new string[0];
            if (order.TrangThai == "ChoXacNhan") return new[] { "DaXacNhan", "DaHuy" };
            if (order.TrangThai == "DaXacNhan")
            {
                if (order.HinhThucNhan == "GiaoTanNoi") return new[] { "DangGiao", "DaHuy" };
                return canComplete ? new[] { "HoanTat", "DaHuy" } : new[] { "DaHuy" };
            }
            if (order.TrangThai == "DangGiao" && canComplete) return new[] { "HoanTat" };
            return new string[0];
        }

        public static string[] Next(DonHang order, bool staff)
        {
            return Next(order, staff, false);
        }
    }
}
