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
        public List<HomeColor> Colors { get; set; }
        public int KhaDung { get; set; }
    }
    public class HomeColor
    {
        public int MaBienThe { get; set; }
        public string TenMau { get; set; }
        public string Image { get; set; }
    }
    public class CartLine
    {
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
    public class OrderPage
    {
        public DonHang Don { get; set; }
        public List<ChiTietDonHang> Lines { get; set; }
        public List<LichSuDonHang> History { get; set; }
        public List<XeBanGiao> Vehicles { get; set; }
        public ThanhToan Payment { get; set; }
        public bool Staff { get; set; }
    }
    public class RevenuePage
    {
        public DateTime TuNgay { get; set; }
        public DateTime DenNgay { get; set; }
        public int? MaChiNhanh { get; set; }
        public List<ChiNhanh> Branches { get; set; }
        public List<v_DoanhThuNgay> Rows { get; set; }
    }
    public static class OrderRules
    {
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
        public static string[] Next(DonHang order, bool staff)
        {
            if (!staff) return order.TrangThai == "ChoXacNhan" ? new[] { "DaHuy" } : new string[0];
            if (order.TrangThai == "ChoXacNhan") return new[] { "DaXacNhan", "DaHuy" };
            if (order.TrangThai == "DaXacNhan") return new[] { order.HinhThucNhan == "GiaoTanNoi" ? "DangGiao" : "HoanTat", "DaHuy" };
            if (order.TrangThai == "DangGiao") return new[] { "HoanTat" };
            return new string[0];
        }
    }
}
