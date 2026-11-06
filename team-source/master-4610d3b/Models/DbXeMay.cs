using System;
using System.Collections.Generic;
using System.Data.Entity;
using System.Linq;

namespace LapTrinhWeb_QuanLiBanXeMay.Models
{
    public class DbXeMay : DbContext
    {
        public DbXeMay() : base(@"Data Source=ShinX\SQLEXPRESS;Initial Catalog=VinFastShop;Integrated Security=True") { }

        public DbSet<LoaiXe> LoaiXes { get; set; }
        public DbSet<XeMay> XeMays { get; set; }
        public DbSet<AnhXe> AnhXes { get; set; }
        public DbSet<KhuyenMai> KhuyenMais { get; set; }
    }

    // Sửa model là DB bị xoá tạo lại. Dùng chung DB cả nhóm thì đổi sang CreateDatabaseIfNotExists.
    public class XeMayInitializer : DropCreateDatabaseIfModelChanges<DbXeMay>
    {
        protected override void Seed(DbXeMay db)
        {
            var phoThong = new LoaiXe { TenLoai = "Dòng phổ thông", HinhAnh = "xe_pho_thong.png", ThuTu = 1, HienThi = true };
            var trungCap = new LoaiXe { TenLoai = "Dòng trung cấp", HinhAnh = "dong_trung_cap.png", ThuTu = 2, HienThi = true };
            var caoCap = new LoaiXe { TenLoai = "Dòng cao cấp", HinhAnh = "dong_cao_cap.png", ThuTu = 3, HienThi = true };
            var xeDap = new LoaiXe { TenLoai = "Dòng xe đạp điện", HinhAnh = "dong_xe_dap_dien.png", ThuTu = 4, HienThi = true };
            db.LoaiXes.AddRange(new[] { phoThong, trungCap, caoCap, xeDap });

            // mỗi mức % giảm = 1 khuyến mãi dùng chung
            var kms = new Dictionary<int, KhuyenMai>();
            Func<int, KhuyenMai> km = p =>
            {
                if (p == 0) return null;
                if (!kms.ContainsKey(p))
                    kms[p] = new KhuyenMai
                    {
                        TenKhuyenMai = "Giảm " + p + "%",
                        MoTa = "Nhập ngay quà tặng khi mua hàng online",
                        PhanTramGiam = p,
                        NgayBatDau = DateTime.Today.AddDays(-1),
                        NgayKetThuc = DateTime.Today.AddYears(1),
                        TrangThai = true
                    };
                return kms[p];
            };

            // ảnh đầu = ảnh mặc định, ảnh thứ 2 = ảnh khi hover
            Func<string, LoaiXe, decimal, int, bool, string[], XeMay> xe =
                (ten, loai, giaGoc, pt, noiBat, anh) => new XeMay
                {
                    TenXe = ten,
                    LoaiXe = loai,
                    GiaGoc = giaGoc,
                    KhuyenMai = km(pt),
                    NoiBat = noiBat,
                    NgayTao = DateTime.Now,
                    AnhXes = anh.Select(a => new AnhXe { DuongDan = a }).ToList()
                };

            db.XeMays.AddRange(new[]
            {
                xe("VIPER", caoCap, 45000000, 10, false, new[]{"viper-trang.jpg","viper-doden.jpg","viper-den.jpg","viper-vangcatden.jpg"}),
                xe("THEON S", caoCap, 66900000, 25, false, new[]{"theons-trang.jpg","theons-do.jpg","theons-den.jpg"}),
                xe("VENTO NEO", caoCap, 39990000, 28, false, new[]{"ventoneo-trang.jpg","ventoneo-xam.jpg","ventoneo-vang.jpg","ventoneo-den.jpg"}),
                xe("VENTO S", caoCap, 57900000, 26, false, new[]{"ventos-den.jpg","ventos-xanhngoc.jpg","ventos-vang.jpg","ventos-do.jpg"}),

                xe("FELIZ 2025", trungCap, 26900000, 0, false, new[]{"feliz25-xanholiu.jpg","feliz25-xanhreu.jpg","feliz25-vang.jpg"}),
                xe("FELIZ II", trungCap, 30500000, 12, false, new[]{"feliz-den.jpg","feliz-docandy.jpg","feliz-trangxanhlamkimloai.jpg"}),
                xe("FELIZ NEO", trungCap, 28000000, 30, true, new[]{"felizneo-xanhreu.jpg","felizneo-xam.jpg","felizneo-trang.jpg"}),
                xe("FELIZ S", trungCap, 34900000, 15, false, new[]{"felizs-xam.jpg","felizs-do.jpg","felizs-xanhreu.jpg"}),

                xe("EVO", phoThong, 25600000, 12, false, new[]{"evo-do.jpg","evo-den.jpg","evo-trangxanhlamkimloai.jpg"}),
                xe("EVO 200", phoThong, 25900000, 8, false, new[]{"evo200-trang.jpg","evo200lite-den.jpg","evo200lite-do.jpg"}),
                xe("EVO 200 LITE", phoThong, 25900000, 8, false, new[]{"evo200lite-xanhtim.jpg","evo200lite-trang.jpg","evo200lite-den.jpg"}),
                xe("EVO GRAND", phoThong, 22800000, 0, false, new[]{"evogrand-vangcat.jpg","evogrand-xanholiu.jpg","evogrand-trang.jpg"}),
                xe("EVO GRAND LITE", phoThong, 18900000, 0, false, new[]{"evograndlite-tim.jpg","evograndlite-trang.jpg","evograndlite-den.jpg"}),
                xe("EVO LITE NEO", phoThong, 18000000, 20, true, new[]{"evoliteneo-do.jpg","evoliteneo-trang.jpg","evoliteneo-den.jpg"}),
                xe("EVO NEO", phoThong, 20900000, 15, true, new[]{"evoneo-den.jpg","evoneo-do.jpg","evoneo-trang.jpg"}),
                xe("MOTIO", phoThong, 14990000, 30, true, new[]{"motio-trang.jpg","motio-do.jpg","motio-vang.jpg","motio-den.jpg"}),
            });

            db.SaveChanges();
        }
    }
}