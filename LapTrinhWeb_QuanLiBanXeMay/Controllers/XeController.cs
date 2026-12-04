using System;
using System.Collections.Generic;
using System.Linq;
using System.Web.Mvc;
using LapTrinhWeb_QuanLiBanXeMay.Models;

namespace LapTrinhWeb_QuanLiBanXeMay.Controllers
{
    // Trang công khai: danh sách xe, lọc theo loại / mức giá, sắp xếp, phân trang
    public class XeController : Controller
    {
        private const int PageSize = 9;
        private readonly QuanLyXeDienEntities db = new QuanLyXeDienEntities();

        // 6 khoảng giá khớp với 6 checkbox: [min, max)
        private static readonly decimal[,] KhoangGia =
        {
            { 0, 10000000 }, { 10000000, 20000000 }, { 20000000, 30000000 },
            { 30000000, 40000000 }, { 40000000, 50000000 }, { 50000000, decimal.MaxValue }
        };

        // Để layout hiện đúng tên vai trò và số lượng giỏ hàng khi đã đăng nhập
        protected override void OnActionExecuting(ActionExecutingContext context)
        {
            base.OnActionExecuting(context);
            if (context.IsChildAction) return;

            int userId;
            if (!int.TryParse(Convert.ToString(Session["MaNguoiDung"]), out userId)) return;

            string role = (from u in db.NguoiDung
                           join r in db.VaiTro on u.MaVaiTro equals r.MaVaiTro
                           where u.MaNguoiDung == userId && u.HoatDong
                           select r.TenVaiTro).SingleOrDefault();
            if (role == null) return;

            ViewBag.GiaHuyRole = role;
            if (role == "KhachHang")
                ViewBag.CartQuantity = (from c in db.ChiTietGioHang
                                        join g in db.GioHang on c.MaGioHang equals g.MaGioHang
                                        where g.MaNguoiDung == userId
                                        select (int?)c.SoLuong).Sum() ?? 0;
        }

        public ActionResult Index(int? loaiXeId, int[] mucGia, string sapXep, int trang = 1)
        {
            mucGia = mucGia ?? new int[0];

            var loaiXes = db.LoaiXe.AsNoTracking().Where(l => l.HoatDong)
                .OrderBy(l => l.MaLoaiXe).ToList();

            var query = db.Xe.AsNoTracking()
                .Where(x => x.HoatDong && db.LoaiXe.Any(l => l.MaLoaiXe == x.MaLoaiXe && l.HoatDong));
            if (loaiXeId.HasValue)
                query = query.Where(x => x.MaLoaiXe == loaiXeId.Value);

            var rows = query.Select(x => new { x.MaXe, x.Slug, x.TenXe, x.ThuongHieu, x.GiaNiemYet, x.NoiBat }).ToList();
            var ids = rows.Select(r => r.MaXe).ToList();

            // Giá bán hiện tại (đã trừ khuyến mãi đang chạy) lấy từ view v_GiaXeHienTai
            var prices = db.v_GiaXeHienTai.AsNoTracking().Where(p => ids.Contains(p.MaXe)).ToList()
                .GroupBy(p => p.MaXe).ToDictionary(g => g.Key, g => g.First().GiaBan);

            var items = rows.Select(r => new VehicleListItem
            {
                MaXe = r.MaXe,
                Slug = r.Slug,
                TenXe = r.TenXe,
                ThuongHieu = r.ThuongHieu,
                GiaNiemYet = r.GiaNiemYet,
                GiaBan = prices.ContainsKey(r.MaXe) && prices[r.MaXe].HasValue ? prices[r.MaXe].Value : r.GiaNiemYet,
                NoiBat = r.NoiBat
            }).ToList();

            // Giá bán tính sau khi lấy khuyến mãi nên lọc giá làm trên List
            if (mucGia.Length > 0)
                items = items.Where(x => mucGia.Any(i => i >= 0 && i < 6
                                && x.GiaBan >= KhoangGia[i, 0] && x.GiaBan < KhoangGia[i, 1])).ToList();

            switch (sapXep)
            {
                case "ten_az": items = items.OrderBy(x => x.TenXe).ToList(); break;
                case "ten_za": items = items.OrderByDescending(x => x.TenXe).ToList(); break;
                case "gia_tang": items = items.OrderBy(x => x.GiaBan).ToList(); break;
                case "gia_giam": items = items.OrderByDescending(x => x.GiaBan).ToList(); break;
                case "moi": items = items.OrderByDescending(x => x.MaXe).ToList(); break;
                default: items = items.OrderBy(x => x.MaXe).ToList(); break;
            }

            int tongSo = items.Count;
            int tongTrang = Math.Max(1, (int)Math.Ceiling(tongSo / (double)PageSize));
            trang = Math.Max(1, Math.Min(trang, tongTrang));
            var pageItems = items.Skip((trang - 1) * PageSize).Take(PageSize).ToList();

            // Ảnh thứ 1 = ảnh mặc định, ảnh thứ 2 = ảnh hiện khi rê chuột
            var pageIds = pageItems.Select(x => x.MaXe).ToList();
            var images = db.AnhXe.AsNoTracking().Where(a => pageIds.Contains(a.MaXe))
                .OrderByDescending(a => a.AnhChinh).ThenBy(a => a.ThuTu).ToList()
                .GroupBy(a => a.MaXe).ToDictionary(g => g.Key, g => g.Select(a => a.DuongDan).ToList());
            foreach (var item in pageItems)
            {
                List<string> list;
                if (!images.TryGetValue(item.MaXe, out list)) continue;
                item.Anh = list.FirstOrDefault();
                item.AnhHover = list.Skip(1).FirstOrDefault();
            }

            var selected = loaiXeId.HasValue ? loaiXes.FirstOrDefault(l => l.MaLoaiXe == loaiXeId.Value) : null;
            return View(new VehicleListPage
            {
                Xes = pageItems,
                LoaiXes = loaiXes,
                MaLoaiXe = loaiXeId,
                MucGia = mucGia,
                SapXep = sapXep,
                Trang = trang,
                TongTrang = tongTrang,
                TongSo = tongSo,
                TieuDe = selected != null ? selected.TenLoaiXe.ToUpper() : "TẤT CẢ SẢN PHẨM"
            });
        }

        // Menu "Sản phẩm" cấp 2, lấy loại xe thật từ DB
        [ChildActionOnly]
        public PartialViewResult MenuLoaiXe()
        {
            var list = db.LoaiXe.AsNoTracking().Where(l => l.HoatDong).OrderBy(l => l.MaLoaiXe).ToList();
            return PartialView("_MenuLoaiXe", list);
        }

        // 4 thẻ "Danh mục sản phẩm" ở trang chủ
        [ChildActionOnly]
        public PartialViewResult DanhMucTrangChu()
        {
            var list = db.LoaiXe.AsNoTracking().Where(l => l.HoatDong).OrderBy(l => l.MaLoaiXe).ToList();
            return PartialView("_DanhMucTrangChu", list);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) db.Dispose();
            base.Dispose(disposing);
        }
    }
}