using System;
using System.Data;
using System.Data.SqlClient;
using System.Linq;
using System.Transactions;
using System.Web.Mvc;
using System.Xml.Linq;
using LapTrinhWeb_QuanLiBanXeMay.Models;

namespace LapTrinhWeb_QuanLiBanXeMay.Controllers
{
    public class Bai1Controller : Controller
    {
        protected readonly QuanLyXeDienEntities Db = new QuanLyXeDienEntities();
        protected NguoiDung Current;
        protected string Role;
        protected bool Staff { get { return Role == "NhanVien" || Role == "QuanTriVien"; } }

        protected override void OnActionExecuting(ActionExecutingContext context)
        {
            var action = context.ActionDescriptor.ActionName;
            if ((action == "Index" || action == "ChiTietXe" || action == "Search") && Session["MaNguoiDung"] == null) return;
            // Đạt sets the numeric user id in this server-side session after successful login.
            int id;
            if (!int.TryParse(Convert.ToString(Session["MaNguoiDung"]), out id)) {
                context.Result = RedirectToRoute("AuthAccount", new { action = "Login", returnUrl = LoginReturnUrl() }); return;
            }
            Current = Db.NguoiDung.SingleOrDefault(x => x.MaNguoiDung == id && x.HoatDong);
            if (Current == null) { context.Result = RedirectToRoute("AuthAccount", new { action = "Login", returnUrl = LoginReturnUrl() }); return; }
            Role = Db.VaiTro.Where(x => x.MaVaiTro == Current.MaVaiTro).Select(x => x.TenVaiTro).Single();
            ViewBag.GiaHuyRole = Role;
            base.OnActionExecuting(context);
            if (context.Result == null && Role == "KhachHang")
                ViewBag.CartQuantity = (from c in Db.ChiTietGioHang join g in Db.GioHang on c.MaGioHang equals g.MaGioHang where g.MaNguoiDung == Current.MaNguoiDung select (int?)c.SoLuong).Sum() ?? 0;
            var cartActions = new[] { "GioHang", "ChiNhanh", "Them", "Sua", "Xoa", "XoaTatCa", "DatHang" };
            if (context.Result == null && cartActions.Contains(context.ActionDescriptor.ActionName) && Role != "KhachHang")
                context.Result = new HttpStatusCodeResult(403);
        }
        private string LoginReturnUrl()
        {
            if (string.Equals(Request.HttpMethod, "POST", StringComparison.OrdinalIgnoreCase))
            {
                string postedReturnUrl = Request.Form["returnUrl"];
                if (Url.IsLocalUrl(postedReturnUrl)) return postedReturnUrl;

                var referrer = Request.UrlReferrer;
                if (referrer != null && Request.Url != null &&
                    string.Equals(referrer.Authority, Request.Url.Authority, StringComparison.OrdinalIgnoreCase))
                    return referrer.PathAndQuery;
            }

            return Request.RawUrl;
        }

        private IQueryable<HomeProduct> CatalogPrices()
        {
            return from x in Db.Xe.AsNoTracking()
                   join p in Db.v_GiaXeHienTai.AsNoTracking() on x.MaXe equals p.MaXe
                   join k in Db.KhuyenMai.AsNoTracking() on p.MaKhuyenMai equals (int?)k.MaKhuyenMai into offers
                   from k in offers.DefaultIfEmpty()
                   where x.HoatDong
                   select new HomeProduct
                   {
                       MaXe = x.MaXe, Slug = x.Slug, TenXe = x.TenXe, ThuongHieu = x.ThuongHieu,
                       MaLoaiXe = x.MaLoaiXe, NoiBat = x.NoiBat,
                       GiaNiemYet = x.GiaNiemYet, GiaBan = p.GiaBan ?? x.GiaNiemYet,
                       TenKhuyenMai = k.TenKhuyenMai, KetThucKhuyenMai = (DateTime?)k.KetThuc
                   };
        }

        public ActionResult Index()
        {
            var products = (from x in CatalogPrices()
                            join l in Db.LoaiXe.AsNoTracking() on x.MaLoaiXe equals l.MaLoaiXe
                            where l.HoatDong
                            orderby (x.GiaBan < x.GiaNiemYet) descending, x.NoiBat descending, x.MaXe
                            select x).Take(4).ToList();
            var ids = products.Select(x => x.MaXe).ToArray();
            var images = VehicleImages(ids).ToLookup(a => a.MaXe);
            var variants = (from b in Db.BienTheXe.AsNoTracking()
                            join m in Db.MauSac.AsNoTracking() on b.MaMau equals m.MaMau
                            where ids.Contains(b.MaXe) && b.HoatDong
                            orderby b.MaBienThe
                            select new { b.MaXe, b.MaBienThe, m.TenMau }).ToList().ToLookup(b => b.MaXe);
            var stock = (from t in Db.v_TonKhoKhaDung.AsNoTracking()
                         join b in Db.BienTheXe.AsNoTracking() on t.MaBienThe equals b.MaBienThe
                         join c in Db.ChiNhanh.AsNoTracking() on t.MaChiNhanh equals c.MaChiNhanh
                         where ids.Contains(t.MaXe) && b.HoatDong && c.HoatDong
                         group t by t.MaXe into g
                         select new { MaXe = g.Key, Available = g.Sum(t => t.SoLuongCoTheBan) ?? 0 })
                        .ToDictionary(t => t.MaXe, t => t.Available);
            foreach (var product in products)
            {
                product.Image = RepresentativeImage(images[product.MaXe]);
                product.Colors = variants[product.MaXe].Select(b => new HomeColor
                {
                    MaBienThe = b.MaBienThe, TenMau = b.TenMau,
                    Image = VariantImage(images[product.MaXe], b.MaBienThe) ?? product.Image
                }).ToList();
                int available;
                stock.TryGetValue(product.MaXe, out available);
                product.KhaDung = available;
            }
            var end = products.Where(p => p.GiaBan < p.GiaNiemYet).Min(p => p.KetThucKhuyenMai);
            ViewBag.SaleEnd = end.HasValue ? DateTime.SpecifyKind(end.Value, DateTimeKind.Utc).ToString("o") : null;
            return View(products);
        }

        private System.Collections.Generic.List<AnhXe> VehicleImages(int[] ids)
        {
            return Db.AnhXe.AsNoTracking().Where(a => ids.Contains(a.MaXe) && a.DuongDan.Trim() != "")
                .OrderByDescending(a => a.AnhChinh).ThenBy(a => a.ThuTu).ThenBy(a => a.MaAnh).ToList();
        }

        private static string RepresentativeImage(System.Collections.Generic.IEnumerable<AnhXe> images)
        {
            var image = images.FirstOrDefault(a => a.AnhChinh) ?? images.FirstOrDefault(a => !a.MaBienThe.HasValue);
            return image == null ? null : image.DuongDan;
        }

        private static string VariantImage(System.Collections.Generic.IEnumerable<AnhXe> images, int variantId)
        {
            return images.Where(a => a.MaBienThe == variantId).Select(a => a.DuongDan).FirstOrDefault();
        }

        [HttpGet]
        public ActionResult Search(string keyword, int? loaiXe, string mucGia)
        {
            string displayKeyword = (keyword ?? "").Trim();
            if (displayKeyword.Length > 100) displayKeyword = displayKeyword.Substring(0, 100);
            string term = displayKeyword.ToLowerInvariant();
            string priceBand = new[] { "under15", "15to25", "25to35", "over35" }.Contains(mucGia) ? mucGia : null;
            decimal? minimumPrice = priceBand == "15to25" ? 15000000m : priceBand == "25to35" ? 25000000m : priceBand == "over35" ? 35000000m : (decimal?)null;
            decimal? maximumPrice = priceBand == "under15" ? 15000000m : priceBand == "15to25" ? 25000000m : priceBand == "25to35" ? 35000000m : (decimal?)null;
            var results = new System.Collections.Generic.List<HomeProduct>();

            {
                results = (from x in Db.Xe.AsNoTracking()
                    join priceRow in Db.v_GiaXeHienTai.AsNoTracking() on x.MaXe equals priceRow.MaXe into priceRows
                    from price in priceRows.DefaultIfEmpty()
                    let salePrice = price == null || !price.GiaBan.HasValue ? x.GiaNiemYet : price.GiaBan.Value
                    where x.HoatDong && x.LoaiXe.HoatDong &&
                        (!loaiXe.HasValue || x.MaLoaiXe == loaiXe.Value) &&
                        (!minimumPrice.HasValue || salePrice >= minimumPrice.Value) &&
                        (!maximumPrice.HasValue || salePrice < maximumPrice.Value) &&
                        (term.Length == 0 || x.TenXe.ToLower().Contains(term) ||
                         (x.MoTa != null && x.MoTa.ToLower().Contains(term)))
                    orderby x.TenXe
                    select new HomeProduct
                    {
                        MaXe = x.MaXe,
                        TenXe = x.TenXe,
                        GiaNiemYet = x.GiaNiemYet,
                        GiaBan = salePrice
                    }).ToList();

                var ids = results.Select(x => x.MaXe).ToList();
                var images = Db.AnhXe.AsNoTracking().Where(a => ids.Contains(a.MaXe))
                    .OrderByDescending(a => a.AnhChinh).ThenBy(a => a.ThuTu).ToList();
                var imagesById = images.GroupBy(a => a.MaXe)
                    .ToDictionary(g => g.Key, g => g.First().DuongDan);

                foreach (var item in results)
                {
                    string image;
                    item.Image = imagesById.TryGetValue(item.MaXe, out image) ? image : null;
                }
            }

            return View(new VehicleSearchPage
            {
                Keyword = displayKeyword,
                CategoryId = loaiXe,
                PriceBand = priceBand,
                Categories = Db.LoaiXe.AsNoTracking().Where(x => x.HoatDong).OrderBy(x => x.TenLoaiXe)
                    .Select(x => new SearchCategory { Id = x.MaLoaiXe, Name = x.TenLoaiXe }).ToList(),
                Results = results
            });
        }

        // Trang chi tiết hỗ trợ truy cập bằng ID hoặc slug; ưu tiên ID nếu truyền cả hai.
        public ActionResult ChiTietXe(int? id, string slug, int? maBienThe = null, int? maChiNhanh = null)
        {
            if (!id.HasValue && string.IsNullOrWhiteSpace(slug))
                return new HttpStatusCodeResult(400, "Cần truyền id hoặc slug của xe.");

            var vehicle = id.HasValue
                ? Db.Xe.AsNoTracking().SingleOrDefault(x => x.MaXe == id.Value && x.HoatDong && x.LoaiXe.HoatDong)
                : Db.Xe.AsNoTracking().SingleOrDefault(x => x.Slug == slug && x.HoatDong && x.LoaiXe.HoatDong);
            if (vehicle == null) return HttpNotFound("Không tìm thấy xe.");

            var offer = CatalogPrices().FirstOrDefault(x => x.MaXe == vehicle.MaXe);
            var vehicleImages = VehicleImages(new[] { vehicle.MaXe });
            string mainImage = RepresentativeImage(vehicleImages);

            var colors = (from variant in Db.BienTheXe.AsNoTracking()
                          join color in Db.MauSac.AsNoTracking() on variant.MaMau equals color.MaMau
                          where variant.MaXe == vehicle.MaXe && variant.HoatDong
                          orderby variant.MaBienThe
                          select new VehicleColorOption
                          {
                              MaBienThe = variant.MaBienThe,
                              TenMau = color.TenMau,
                              MaHex = color.MaHex
                          }).ToList();
            foreach (var color in colors)
            {
                color.HinhAnh = VariantImage(vehicleImages, color.MaBienThe);
            }
            var branches = Db.ChiNhanh.AsNoTracking().Where(x => x.HoatDong).OrderBy(x => x.TenChiNhanh).ToList();
            var selectedBranch = branches.FirstOrDefault(x => x.MaChiNhanh == maChiNhanh) ?? branches.FirstOrDefault();
            int? selectedBranchId = selectedBranch == null ? (int?)null : selectedBranch.MaChiNhanh;
            var stockByVariant = (from stock in Db.v_TonKhoKhaDung.AsNoTracking()
                                  join branch in Db.ChiNhanh.AsNoTracking() on stock.MaChiNhanh equals branch.MaChiNhanh
                                  where stock.MaXe == vehicle.MaXe && branch.HoatDong && selectedBranchId.HasValue && stock.MaChiNhanh == selectedBranchId.Value
                                  select new { stock.MaBienThe, Available = stock.SoLuongCoTheBan ?? 0 })
                                 .ToDictionary(item => item.MaBienThe, item => item.Available);
            foreach (var color in colors)
            {
                int available;
                if (stockByVariant.TryGetValue(color.MaBienThe, out available)) color.SoLuongCoTheBan = available;
            }
            var selectedColor = colors.FirstOrDefault(c => c.MaBienThe == maBienThe) ?? colors.FirstOrDefault();

            var relatedVehicles = Db.Xe.AsNoTracking()
                .Where(other => other.HoatDong && other.LoaiXe.HoatDong && other.MaLoaiXe == vehicle.MaLoaiXe && other.MaXe != vehicle.MaXe)
                .OrderByDescending(other => other.NoiBat).ThenBy(other => other.MaXe).Take(4).ToList();
            var relatedIds = relatedVehicles.Select(other => other.MaXe).ToList();
            var relatedPrices = Db.v_GiaXeHienTai.AsNoTracking().Where(p => relatedIds.Contains(p.MaXe)).ToList()
                .GroupBy(p => p.MaXe).ToDictionary(group => group.Key, group => group.First().GiaBan);
            var relatedImages = Db.AnhXe.AsNoTracking().Where(a => relatedIds.Contains(a.MaXe))
                .OrderByDescending(a => a.AnhChinh).ThenBy(a => a.ThuTu).ToList()
                .GroupBy(a => a.MaXe).ToDictionary(group => group.Key, group => group.First().DuongDan);
            var related = relatedVehicles.Select(other => new RelatedVehicle
            {
                MaXe = other.MaXe,
                Slug = other.Slug,
                TenXe = other.TenXe,
                GiaNiemYet = other.GiaNiemYet,
                GiaBan = relatedPrices.ContainsKey(other.MaXe) && relatedPrices[other.MaXe].HasValue
                    ? relatedPrices[other.MaXe].Value : other.GiaNiemYet,
                HinhAnh = relatedImages.ContainsKey(other.MaXe) ? relatedImages[other.MaXe] : null
            }).ToList();

            return View("ChiTietXe", new VehicleDetailPage
            {
                MaXe = vehicle.MaXe,
                Slug = vehicle.Slug,
                TenXe = vehicle.TenXe,
                ThuongHieu = vehicle.ThuongHieu,
                GiaNiemYet = vehicle.GiaNiemYet,
                GiaBan = offer == null ? vehicle.GiaNiemYet : offer.GiaBan,
                TenKhuyenMai = offer == null ? null : offer.TenKhuyenMai,
                KetThucKhuyenMai = offer == null ? null : offer.KetThucKhuyenMai,
                MoTa = vehicle.MoTa,
                ThongSo = vehicle.ThongSo,
                AnhChinh = mainImage,
                MaBienTheDaChon = selectedColor == null ? (int?)null : selectedColor.MaBienThe,
                MaChiNhanhDaChon = selectedBranchId,
                ChiNhanh = branches,
                MauSac = colors,
                XeLienQuan = related
            });
        }

        private CartPage Page()
        {
            var cart = Db.GioHang.SingleOrDefault(x => x.MaNguoiDung == Current.MaNguoiDung);
            var branches = Db.ChiNhanh.Where(x => x.HoatDong).OrderBy(x => x.TenChiNhanh).ToList();
            int branch = cart == null ? (branches.Select(x => x.MaChiNhanh).FirstOrDefault()) : cart.MaChiNhanh;
            var choices = (from b in Db.BienTheXe join x in Db.Xe on b.MaXe equals x.MaXe
                           join l in Db.LoaiXe on x.MaLoaiXe equals l.MaLoaiXe
                           join m in Db.MauSac on b.MaMau equals m.MaMau
                           join p in Db.v_GiaXeHienTai on x.MaXe equals p.MaXe
                           join t in Db.v_TonKhoKhaDung on b.MaBienThe equals t.MaBienThe
                           join cn in Db.ChiNhanh on t.MaChiNhanh equals cn.MaChiNhanh
                           where b.HoatDong && x.HoatDong && l.HoatDong && cn.HoatDong && t.MaChiNhanh == branch
                           select new CartLine { MaXe=x.MaXe, MaBienThe=b.MaBienThe, TenXe=x.TenXe, TenMau=m.TenMau,
                               GiaBan=p.GiaBan ?? 0, KhaDung=t.SoLuongCoTheBan ?? 0 }).ToList();
            var lines = cart == null ? new System.Collections.Generic.List<CartLine>() :
                (from c in Db.ChiTietGioHang join b in Db.BienTheXe on c.MaBienThe equals b.MaBienThe
                 join x in Db.Xe on b.MaXe equals x.MaXe join m in Db.MauSac on b.MaMau equals m.MaMau
                 join p in Db.v_GiaXeHienTai on x.MaXe equals p.MaXe
                 where c.MaGioHang == cart.MaGioHang
                 select new CartLine { MaXe=x.MaXe, MaBienThe=c.MaBienThe, TenXe=x.TenXe, TenMau=m.TenMau,
                     SoLuong=c.SoLuong, GiaBan=p.GiaBan ?? 0 }).ToList();
            foreach (var line in lines) line.KhaDung = choices.Where(x => x.MaBienThe == line.MaBienThe).Select(x => x.KhaDung).FirstOrDefault();
            return new CartPage { MaChiNhanh=branch, ChiNhanh=branches, Lines=lines, Choices=choices };
        }
        public ActionResult GioHang(int? maXe = null, int? maBienThe = null)
        {
            var cart=Page();
            ViewBag.SelectedBienThe=cart.Choices.Where(x=>x.MaBienThe==maBienThe).Select(x=>(int?)x.MaBienThe).FirstOrDefault()
                ?? cart.Choices.Where(x=>x.MaXe==maXe).Select(x=>(int?)x.MaBienThe).FirstOrDefault();
            return View("GioHang", cart);
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult ChiNhanh(int maChiNhanh)
        {
            Mutate(cart => {
                if (!Db.ChiNhanh.Any(x => x.MaChiNhanh == maChiNhanh && x.HoatDong)) throw new InvalidOperationException("Chi nhánh không hợp lệ.");
                if (cart == null) Db.GioHang.Add(new GioHang { MaNguoiDung=Current.MaNguoiDung, MaChiNhanh=maChiNhanh });
                else {
                    if (Db.ChiTietGioHang.Any(x => x.MaGioHang == cart.MaGioHang)) throw new InvalidOperationException("Xóa hết xe trước khi đổi chi nhánh.");
                    cart.MaChiNhanh=maChiNhanh;
                }
            });
            return RedirectToAction("GioHang");
        }
        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Them(int maBienThe, int soLuong, int? maChiNhanh = null)
        {
            Mutate(cart => {
                if (cart == null) {
                    int selectedBranch = maChiNhanh ?? Db.ChiNhanh.Where(x => x.HoatDong)
                        .OrderBy(x => x.TenChiNhanh).Select(x => (int?)x.MaChiNhanh).FirstOrDefault() ?? 0;
                    if (!Db.ChiNhanh.Any(x => x.MaChiNhanh == selectedBranch && x.HoatDong)) throw new InvalidOperationException("Chọn chi nhánh đang hoạt động.");
                    cart = new GioHang { MaNguoiDung=Current.MaNguoiDung, MaChiNhanh=selectedBranch };
                    Db.GioHang.Add(cart); Db.SaveChanges();
                }
                if (maChiNhanh.HasValue && cart.MaChiNhanh != maChiNhanh.Value)
                {
                    if (!Db.ChiNhanh.Any(x => x.MaChiNhanh == maChiNhanh.Value && x.HoatDong))
                        throw new InvalidOperationException("Chi nhánh không hợp lệ.");
                    if (Db.ChiTietGioHang.Any(x => x.MaGioHang == cart.MaGioHang))
                        throw new InvalidOperationException("Giỏ hàng đang có xe ở chi nhánh khác. Hãy xóa hết xe hoặc đổi chi nhánh trong giỏ hàng.");
                    cart.MaChiNhanh = maChiNhanh.Value;
                }
                var line = Db.ChiTietGioHang.SingleOrDefault(x => x.MaGioHang == cart.MaGioHang && x.MaBienThe == maBienThe);
                long total = (long)(line == null ? 0 : line.SoLuong) + soLuong;
                if (soLuong < 1 || total > int.MaxValue) throw new InvalidOperationException("Số lượng không hợp lệ.");
                CheckStock(cart.MaChiNhanh, maBienThe, (int)total);
                if (line == null) Db.ChiTietGioHang.Add(new ChiTietGioHang { MaGioHang=cart.MaGioHang, MaBienThe=maBienThe, SoLuong=(int)total });
                else line.SoLuong=(int)total;
            });
            return RedirectToAction("GioHang");
        }
        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Sua(int maBienThe, int soLuong)
        {
            Mutate(cart => {
                if (cart == null) throw new InvalidOperationException("Giỏ hàng rỗng.");
                var line=Db.ChiTietGioHang.SingleOrDefault(x => x.MaGioHang == cart.MaGioHang && x.MaBienThe == maBienThe);
                if (line == null) throw new InvalidOperationException("Xe không có trong giỏ.");
                CheckStock(cart.MaChiNhanh, maBienThe, soLuong); line.SoLuong=soLuong;
            });
            return RedirectToAction("GioHang");
        }
        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Xoa(int maBienThe)
        {
            Mutate(cart => {
                if (cart == null) return;
                var line=Db.ChiTietGioHang.SingleOrDefault(x => x.MaGioHang == cart.MaGioHang && x.MaBienThe == maBienThe);
                if (line != null) Db.ChiTietGioHang.Remove(line);
            });
            return RedirectToAction("GioHang");
        }
        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult XoaTatCa()
        {
            Mutate(cart => {
                if (cart == null) return;
                var lines = Db.ChiTietGioHang.Where(x => x.MaGioHang == cart.MaGioHang).ToList();
                foreach (var line in lines) Db.ChiTietGioHang.Remove(line);
            });
            return RedirectToAction("GioHang");
        }
        private void CheckStock(int branch, int variant, int quantity)
        {
            var available=(from t in Db.v_TonKhoKhaDung join b in Db.BienTheXe on t.MaBienThe equals b.MaBienThe
                join x in Db.Xe on b.MaXe equals x.MaXe join l in Db.LoaiXe on x.MaLoaiXe equals l.MaLoaiXe
                join c in Db.ChiNhanh on t.MaChiNhanh equals c.MaChiNhanh
                where t.MaChiNhanh == branch && t.MaBienThe == variant && b.HoatDong && x.HoatDong && l.HoatDong && c.HoatDong
                select t.SoLuongCoTheBan).FirstOrDefault() ?? 0;
            if (quantity < 1 || quantity > available) throw new InvalidOperationException("Số lượng phải lớn hơn 0 và không vượt tồn khả dụng (" + available + ").");
        }
        private void Mutate(Action<GioHang> action)
        {
            try {
                TryWrite(() => {
                    using (var tx=new TransactionScope(TransactionScopeOption.Required, new TransactionOptions { IsolationLevel=System.Transactions.IsolationLevel.Serializable })) {
                        // Same customer lock as checkout: serialize creation and edits of the cart.
                        Db.Database.ExecuteSqlCommand("SELECT MaNguoiDung FROM dbo.NguoiDung WITH(UPDLOCK,HOLDLOCK) WHERE MaNguoiDung=@id", new SqlParameter("@id", Current.MaNguoiDung));
                        var cart=Db.GioHang.SingleOrDefault(x => x.MaNguoiDung == Current.MaNguoiDung);
                        action(cart); Db.SaveChanges(); tx.Complete();
                    }
                });
            } catch (InvalidOperationException ex) { TempData["Error"]=ex.Message; }
        }
        private string Stamp(CartPage page)
        {
            return page.MaChiNhanh + ":" + string.Join("|", page.Lines.OrderBy(x => x.MaBienThe).Select(x => x.MaBienThe + ":" + x.SoLuong + ":" + x.GiaBan.ToString(System.Globalization.CultureInfo.InvariantCulture)))
                + ":" + page.ChiNhanh.Where(x => x.MaChiNhanh == page.MaChiNhanh).Select(x => x.PhiGiaoHang).FirstOrDefault();
        }
        public ActionResult DatHang()
        {
            var page=Page(); if (!page.Lines.Any()) return RedirectToAction("GioHang");
            var nonce=Guid.NewGuid().ToString("N"); Session["CheckoutNonce"]=nonce; Session["CheckoutStamp"]=Stamp(page);
            ViewBag.Cart=page;
            return View(new CheckoutInput { TenNguoiNhan=Current.HoTen, DienThoai=Current.DienThoai, DiaChi=Current.DiaChi, HinhThucNhan="TaiCuaHang", Nonce=nonce });
        }
        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult DatHang(CheckoutInput input)
        {
            var page = Page();
            ViewBag.Cart = page;

            // Kiểm tra trên server theo cách if + ModelState trong bài thực hành.
            if (input == null)
            {
                input = new CheckoutInput();
            }
            if (string.IsNullOrWhiteSpace(input.TenNguoiNhan) || input.TenNguoiNhan.Length > 100)
            {
                ModelState.AddModelError("TenNguoiNhan", "Nhập tên người nhận, tối đa 100 ký tự.");
            }
            if (string.IsNullOrWhiteSpace(input.DienThoai) ||
                !System.Text.RegularExpressions.Regex.IsMatch(input.DienThoai, @"\A[0-9+(). \-]{8,20}\z"))
            {
                ModelState.AddModelError("DienThoai", "Điện thoại phải có 8–20 ký tự hợp lệ.");
            }
            if (input.HinhThucNhan != "TaiCuaHang" && input.HinhThucNhan != "GiaoTanNoi")
            {
                ModelState.AddModelError("HinhThucNhan", "Chọn hình thức nhận xe hợp lệ.");
            }
            if (input.HinhThucNhan == "GiaoTanNoi" && string.IsNullOrWhiteSpace(input.DiaChi))
            {
                ModelState.AddModelError("DiaChi", "Nhập địa chỉ khi giao tận nơi.");
            }
            if (input.DiaChi != null && input.DiaChi.Length > 300)
            {
                ModelState.AddModelError("DiaChi", "Địa chỉ tối đa 300 ký tự.");
            }
            if (input.GhiChu != null && input.GhiChu.Length > 500)
            {
                ModelState.AddModelError("GhiChu", "Ghi chú tối đa 500 ký tự.");
            }
            if (!input.XacNhan)
            {
                ModelState.AddModelError("XacNhan", "Vui lòng xác nhận thông tin và giá hiện tại.");
            }

            if (input.Nonce != Convert.ToString(Session["CheckoutNonce"]) || string.IsNullOrEmpty(input.Nonce)) ModelState.AddModelError("", "Phiên xác nhận đã hết hạn. Mở lại trang đặt hàng.");
            if (Stamp(page) != Convert.ToString(Session["CheckoutStamp"])) ModelState.AddModelError("", "Giỏ hoặc giá đã thay đổi. Mở lại trang đặt hàng để xác nhận.");
            if (!page.Lines.Any() || page.Lines.Any(x => x.SoLuong > x.KhaDung)) ModelState.AddModelError("", "Giỏ rỗng hoặc không đủ tồn kho. Vui lòng kiểm tra giỏ.");
            if (!ModelState.IsValid) return View(input);

            var confirmedLines = new XElement("GioHang", page.Lines.Select(line =>
                new XElement("Dong",
                    new XAttribute("MaBienThe", line.MaBienThe),
                    new XAttribute("SoLuong", line.SoLuong),
                    new XAttribute("DonGia", line.GiaBan))));
            var confirmedDeliveryFee = input.HinhThucNhan == "TaiCuaHang" ? 0m :
                page.ChiNhanh.Single(branch => branch.MaChiNhanh == page.MaChiNhanh).PhiGiaoHang;
            int order=0;
            if (!TryWrite(() => {
                order=Db.Database.SqlQuery<int>("EXEC dbo.usp_DatHang @MaKhachHang,@TenNguoiNhan,@DienThoai,@HinhThucNhan,@DiaChi,@GhiChu,@MaChiNhanhXacNhan,@PhiGiaoXacNhan,@GioXacNhan",
                    new SqlParameter("@MaKhachHang", Current.MaNguoiDung),
                    new SqlParameter("@TenNguoiNhan", SqlDbType.NVarChar,100) { Value=input.TenNguoiNhan.Trim() },
                    new SqlParameter("@DienThoai", SqlDbType.VarChar,20) { Value=input.DienThoai.Trim() },
                    new SqlParameter("@HinhThucNhan", SqlDbType.VarChar,15) { Value=input.HinhThucNhan },
                    new SqlParameter("@DiaChi", SqlDbType.NVarChar,300) { Value=(object)input.DiaChi ?? DBNull.Value },
                    new SqlParameter("@GhiChu", SqlDbType.NVarChar,500) { Value=(object)input.GhiChu ?? DBNull.Value },
                    new SqlParameter("@MaChiNhanhXacNhan", SqlDbType.Int) { Value=page.MaChiNhanh },
                    new SqlParameter("@PhiGiaoXacNhan", SqlDbType.Decimal) { Precision=18, Scale=0, Value=confirmedDeliveryFee },
                    new SqlParameter("@GioXacNhan", SqlDbType.Xml) { Value=confirmedLines.ToString(SaveOptions.DisableFormatting) }).Single();
            })) return RedirectToAction("DatHang");
            Session.Remove("CheckoutNonce"); Session.Remove("CheckoutStamp");
            TempData["Success"]="Đặt hàng thành công. Giá và tồn kho đã được xác nhận tại lúc lưu đơn.";
            return RedirectToAction("ChiTiet", "Bai1", new { id=order });
        }

        public ActionResult DonHang(string trangThai, int? maDonHang, int page=1)
        {
            var query=Db.DonHang.AsQueryable();
            if (Role == "KhachHang") query=query.Where(x => x.MaKhachHang == Current.MaNguoiDung);
            else if (Role == "NhanVien") query=query.Where(x => x.MaChiNhanh == Current.MaChiNhanh);
            else if (Role != "QuanTriVien") return new HttpStatusCodeResult(403);
            if (!string.IsNullOrEmpty(trangThai)) query=query.Where(x => x.TrangThai == trangThai);
            if (maDonHang.HasValue) query=query.Where(x => x.MaDonHang == maDonHang.Value);
            int count=query.Count(); page=Math.Max(1,Math.Min(page,Math.Max(1,(count+19)/20)));
            ViewBag.Page=page; ViewBag.Pages=(count+19)/20; ViewBag.State=trangThai; ViewBag.Order=maDonHang; ViewBag.Staff=Staff;
            return View("DonHang", query.OrderByDescending(x => x.NgayDat).ThenByDescending(x => x.MaDonHang).Skip((page-1)*20).Take(20).ToList());
        }
        public ActionResult ChiTiet(int id)
        {
            var order=Db.DonHang.SingleOrDefault(x => x.MaDonHang == id);
            if (!CanRead(order)) return HttpNotFound();
            var lines = Db.ChiTietDonHang.Where(x => x.MaDonHang == id).ToList();
            var vehicles = (from g in Db.XeBanGiao join c in Db.ChiTietDonHang on g.MaChiTietDon equals c.MaChiTietDon where c.MaDonHang == id select g).ToList();
            var payment = Db.ThanhToan.SingleOrDefault(x => x.MaDonHang == id);
            bool canComplete = OrderRules.CanComplete(payment, lines, vehicles);
            return View(new OrderPage { Don=order, Staff=Staff,
                Lines=lines,
                History=Db.LichSuDonHang.Where(x => x.MaDonHang == id).OrderBy(x => x.ThoiDiem).ThenBy(x => x.MaLichSu).ToList(),
                Vehicles=vehicles,
                Payment=payment,
                NextStates=OrderRules.Next(order, Staff, canComplete) });
        }
        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult TrangThai(int id, string trangThaiMoi, string lyDo)
        {
            var order=Db.DonHang.SingleOrDefault(x => x.MaDonHang == id);
            if (!CanRead(order)) return HttpNotFound();
            bool canComplete = false;
            if (trangThaiMoi == "HoanTat")
            {
                var payment = Db.ThanhToan.SingleOrDefault(x => x.MaDonHang == id);
                var lines = Db.ChiTietDonHang.Where(x => x.MaDonHang == id).ToList();
                var vehicles = (from item in Db.XeBanGiao
                                join line in Db.ChiTietDonHang on item.MaChiTietDon equals line.MaChiTietDon
                                where line.MaDonHang == id
                                select item).ToList();
                canComplete = OrderRules.CanComplete(payment, lines, vehicles);
            }
            if (!OrderRules.Next(order, Staff, canComplete).Contains(trangThaiMoi) || (lyDo != null && lyDo.Length > 500) ||
                (trangThaiMoi == "DaHuy" && string.IsNullOrWhiteSpace(lyDo))) {
                TempData["Error"]="Trạng thái hoặc lý do hủy không hợp lệ.";
            } else if (TryWrite(() => Db.Database.ExecuteSqlCommand("EXEC dbo.usp_DoiTrangThaiDon @MaDonHang,@NguoiThucHien,@TrangThaiMoi,@LyDo",
                new SqlParameter("@MaDonHang",id),new SqlParameter("@NguoiThucHien",Current.MaNguoiDung),
                new SqlParameter("@TrangThaiMoi",SqlDbType.VarChar,15) { Value=trangThaiMoi },
                new SqlParameter("@LyDo",SqlDbType.NVarChar,500) { Value=(object)lyDo ?? DBNull.Value }))) TempData["Success"]="Đã cập nhật trạng thái đơn.";
            return RedirectToAction("ChiTiet",new { id });
        }
        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult ThanhToan(int id)
        {
            if (!Staff) return new HttpStatusCodeResult(403);
            var order=Db.DonHang.SingleOrDefault(x => x.MaDonHang == id);
            if (!CanRead(order)) return HttpNotFound();
            var payment = Db.ThanhToan.SingleOrDefault(x => x.MaDonHang == id);
            if (!OrderRules.CanPay(order, payment))
            {
                TempData["Error"] = "Đơn hàng hiện không thể thanh toán.";
                return RedirectToAction("ChiTiet", new { id });
            }
            if (TryWrite(() => Db.Database.ExecuteSqlCommand("EXEC dbo.usp_ThanhToanMoPhong @MaDonHang,@NguoiThucHien",new SqlParameter("@MaDonHang",id),new SqlParameter("@NguoiThucHien",Current.MaNguoiDung))))
                TempData["Success"]="Đã ghi nhận thanh toán mô phỏng, không thu tiền thật.";
            return RedirectToAction("ChiTiet",new { id });
        }
        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult BanGiao(int id, int maChiTietDon, int soThuTu, string soKhung, string soMay)
        {
            var order=Db.DonHang.SingleOrDefault(x => x.MaDonHang == id);
            if (!Staff || !CanRead(order)) return HttpNotFound();
            var line=Db.ChiTietDonHang.SingleOrDefault(x => x.MaDonHang == id && x.MaChiTietDon == maChiTietDon);
            if (line == null || soThuTu < 1 || soThuTu > line.SoLuong || string.IsNullOrWhiteSpace(soKhung) || soKhung.Length > 50 ||
                (soMay != null && soMay.Length > 50) || !System.Text.RegularExpressions.Regex.IsMatch(soKhung,@"^[A-Za-z0-9 -]+$") ||
                (!string.IsNullOrWhiteSpace(soMay) && !System.Text.RegularExpressions.Regex.IsMatch(soMay,@"^[A-Za-z0-9 -]+$"))) TempData["Error"]="Kiểm tra chi tiết đơn, số thứ tự, số khung/số máy (tối đa 50 ký tự ASCII).";
            else if (TryWrite(() => Db.Database.ExecuteSqlCommand("EXEC dbo.usp_GhiXeBanGiao @MaChiTietDon,@SoThuTu,@SoKhung,@SoMay,@NguoiThucHien",
                new SqlParameter("@MaChiTietDon",maChiTietDon),new SqlParameter("@SoThuTu",soThuTu),
                new SqlParameter("@SoKhung",SqlDbType.VarChar,50) { Value=soKhung.Trim() },
                new SqlParameter("@SoMay",SqlDbType.VarChar,50) { Value=(object)soMay ?? DBNull.Value },
                new SqlParameter("@NguoiThucHien",Current.MaNguoiDung)))) TempData["Success"]="Đã lưu xe bàn giao.";
            return RedirectToAction("ChiTiet",new { id });
        }

        public ActionResult DoanhThu(DateTime? tuNgay, DateTime? denNgay, int? maChiNhanh, bool theoThang = false)
        {
            if (!Staff) return new HttpStatusCodeResult(403);
            var today=DateTime.UtcNow.AddHours(7).Date;
            var from=(tuNgay ?? new DateTime(today.Year,today.Month,1)).Date;
            var to=(denNgay ?? today).Date;
            if (!ModelState.IsValid || from > to || (to-from).TotalDays > 3660) {
                ModelState.AddModelError("", "Chọn khoảng ngày hợp lệ, tối đa 10 năm."); from=new DateTime(today.Year,today.Month,1); to=today;
            }
            if (Role == "NhanVien") {
                if (!Current.MaChiNhanh.HasValue) return new HttpStatusCodeResult(403);
                maChiNhanh=Current.MaChiNhanh;
            }
            var branches=Db.ChiNhanh.AsQueryable();
            if (Role == "NhanVien") branches=branches.Where(x => x.MaChiNhanh == Current.MaChiNhanh);
            // View gom theo chi nhánh + ngày; không dùng identity cache theo khóa suy đoán của EF.
            var query=Db.v_DoanhThuNgay.AsNoTracking().Where(x => x.NgayVietNam >= from && x.NgayVietNam <= to);
            if (maChiNhanh.HasValue) query=query.Where(x => x.MaChiNhanh == maChiNhanh.Value);
            var rows = query.ToList().GroupBy(x => new
            {
                x.MaChiNhanh,
                Ky = theoThang ? new DateTime(x.NgayVietNam.Value.Year, x.NgayVietNam.Value.Month, 1) : x.NgayVietNam.Value
            }).Select(group => new RevenueRow
            {
                MaChiNhanh = group.Key.MaChiNhanh,
                Ky = group.Key.Ky,
                SoDon = group.Sum(x => x.SoDon ?? 0),
                DoanhThuXe = group.Sum(x => x.DoanhThuXe ?? 0),
                PhiGiaoHang = group.Sum(x => x.PhiGiaoHang ?? 0),
                TongThu = group.Sum(x => x.TongThu ?? 0)
            }).OrderByDescending(x => x.Ky).ThenBy(x => x.MaChiNhanh).ToList();
            return View("DoanhThu", new RevenuePage
            {
                TuNgay = from, DenNgay = to, MaChiNhanh = maChiNhanh, TheoThang = theoThang,
                Branches = branches.OrderBy(x => x.TenChiNhanh).ToList(), Rows = rows
            });
        }

        protected bool CanRead(DonHang order)
        {
            return order != null && (Role == "QuanTriVien" ||
                (Role == "NhanVien" && Current.MaChiNhanh == order.MaChiNhanh) ||
                (Role == "KhachHang" && Current.MaNguoiDung == order.MaKhachHang));
        }
        protected bool TryWrite(Action action)
        {
            try { action(); return true; }
            catch (Exception ex) {
                var sql = ex as SqlException ?? ex.GetBaseException() as SqlException;
                if (sql == null) throw;
                if (sql.Number >= 50000 && sql.Number < 51000) TempData["Error"] = sql.Message;
                else if (sql.Number == 8144 || sql.Number == 201) TempData["Error"] = "Cơ sở dữ liệu chưa cập nhật thủ tục đặt hàng. Hãy chạy tools/CapNhatThuTucDatHang.sql bằng SSMS rồi thử lại.";
                else if (sql.Number == 2601 || sql.Number == 2627) TempData["Error"] = "Dữ liệu đã tồn tại. Vui lòng tải lại và kiểm tra.";
                else { System.Diagnostics.Trace.TraceError(ex.ToString()); TempData["Error"] = "Chưa lưu được dữ liệu. Vui lòng thử lại."; }
                return false;
            }
        }
        protected override void OnException(ExceptionContext context)
        {
            if (context.Exception is HttpAntiForgeryException) {
                context.ExceptionHandled = true;
                context.Result = new HttpStatusCodeResult(400, "Phien form khong hop le. Vui long tai lai trang.");
                return;
            }
            base.OnException(context);
        }
        protected override void Dispose(bool disposing) { if (disposing) Db.Dispose(); base.Dispose(disposing); }
    }
}
