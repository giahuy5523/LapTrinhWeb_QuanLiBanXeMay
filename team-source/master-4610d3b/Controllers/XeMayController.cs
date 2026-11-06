using System.Data.Entity;
using System.Linq;
using System.Web.Mvc;
using LapTrinhWeb_QuanLiBanXeMay.Models;

namespace LapTrinhWeb_QuanLiBanXeMay.Controllers
{
    public class XeMayController : Controller
    {
        private DbXeMay db = new DbXeMay();
        private const int SoXeMoiTrang = 6;

        // 6 khoảng giá khớp với 6 checkbox: [min, max)
        private static readonly decimal[,] KhoangGia =
        {
            { 0, 10000000 }, { 10000000, 20000000 }, { 20000000, 30000000 },
            { 30000000, 40000000 }, { 40000000, 50000000 }, { 50000000, decimal.MaxValue }
        };

        public ActionResult Index(int? loaiXeId, int[] mucGia, string sapXep, string tuKhoa, int trang = 1)
        {
            mucGia = mucGia ?? new int[0];

            var ds = db.XeMays.Include(x => x.AnhXes).Include(x => x.KhuyenMai).AsQueryable();

            if (loaiXeId.HasValue)
                ds = ds.Where(x => x.LoaiXeId == loaiXeId.Value);

            if (!string.IsNullOrWhiteSpace(tuKhoa))
            {
                var tk = tuKhoa.Trim();
                ds = ds.Where(x => x.TenXe.Contains(tk));
            }

            var list = ds.ToList();   // GiaBan tính trong C# nên lọc giá làm trên List

            if (mucGia.Length > 0)
                list = list.Where(x => mucGia.Any(i => i >= 0 && i < 6
                                    && x.GiaBan >= KhoangGia[i, 0] && x.GiaBan < KhoangGia[i, 1])).ToList();

            switch (sapXep)
            {
                case "ten_az": list = list.OrderBy(x => x.TenXe).ToList(); break;
                case "ten_za": list = list.OrderByDescending(x => x.TenXe).ToList(); break;
                case "gia_tang": list = list.OrderBy(x => x.GiaBan).ToList(); break;
                case "gia_giam": list = list.OrderByDescending(x => x.GiaBan).ToList(); break;
                case "moi": list = list.OrderByDescending(x => x.Id).ToList(); break;
                default: list = list.OrderBy(x => x.Id).ToList(); break;
            }

            int tongTrang = (int)System.Math.Ceiling(list.Count / (double)SoXeMoiTrang);
            if (trang > tongTrang) trang = tongTrang;
            if (trang < 1) trang = 1;

            var loaiXes = db.LoaiXes.Where(l => l.HienThi).OrderBy(l => l.ThuTu).ToList();
            var loaiDangChon = loaiXeId.HasValue ? loaiXes.FirstOrDefault(l => l.Id == loaiXeId.Value) : null;
            ViewBag.TieuDe = loaiDangChon != null ? loaiDangChon.TenLoai.ToUpper() : "TẤT CẢ SẢN PHẨM";

            var vm = new DanhSachXeVM
            {
                Xes = list.Skip((trang - 1) * SoXeMoiTrang).Take(SoXeMoiTrang).ToList(),
                LoaiXes = loaiXes,
                LoaiXeId = loaiXeId,
                MucGia = mucGia,
                SapXep = sapXep,
                TuKhoa = tuKhoa,
                Trang = trang,
                TongTrang = tongTrang
            };
            return View(vm);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) db.Dispose();
            base.Dispose(disposing);
        }
    }
}