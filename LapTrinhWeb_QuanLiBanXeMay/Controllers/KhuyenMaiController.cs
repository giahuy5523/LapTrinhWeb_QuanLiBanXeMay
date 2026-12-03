using System;
using System.Globalization;
using System.Linq;
using System.Data.Entity.Infrastructure;
using System.Data.SqlClient;
using System.Web.Mvc;
using LapTrinhWeb_QuanLiBanXeMay.Filters;
using LapTrinhWeb_QuanLiBanXeMay.Models;

namespace LapTrinhWeb_QuanLiBanXeMay.Controllers
{
    [SessionRole("QuanTriVien")]
    public class KhuyenMaiController : Controller
    {
        private const string Percentage = "PhanTram";
        private const string FixedAmount = "SoTien";
        private static readonly TimeZoneInfo VietnamTimeZone = TimeZoneInfo.FindSystemTimeZoneById("SE Asia Standard Time");
        private readonly QuanLyXeDienEntities db = new QuanLyXeDienEntities();

        public ActionResult Index()
        {
            var promotions = db.KhuyenMai.OrderByDescending(x => x.BatDau).Select(x => new AdminPromotionRow
            {
                MaKhuyenMai = x.MaKhuyenMai,
                TenKhuyenMai = x.TenKhuyenMai,
                TenXe = x.Xe.TenXe,
                KieuGiam = x.KieuGiam,
                GiaTri = x.GiaTri,
                BatDau = x.BatDau,
                KetThuc = x.KetThuc,
                HoatDong = x.HoatDong,
                SoChiTietDon = x.ChiTietDonHang.Count()
            }).ToList();
            foreach (var promotion in promotions)
            {
                promotion.BatDau = UtcToVietnam(promotion.BatDau);
                promotion.KetThuc = UtcToVietnam(promotion.KetThuc);
            }
            return View(new AdminPromotionPage { Promotions = promotions });
        }

        [HttpGet]
        public ActionResult Create()
        {
            DateTime nowVietnam = UtcToVietnam(DateTime.UtcNow);
            return View("Form", PrepareForm(new AdminPromotionForm
            {
                HoatDong = true,
                KieuGiam = Percentage,
                BatDau = nowVietnam,
                KetThuc = nowVietnam.AddDays(7)
            }));
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Create(AdminPromotionForm model)
        {
            ValidateForm(model, null);
            if (!ModelState.IsValid) return View("Form", PrepareForm(model));

            db.KhuyenMai.Add(new KhuyenMai
            {
                MaXe = model.MaXe.Value,
                TenKhuyenMai = model.TenKhuyenMai.Trim(),
                KieuGiam = model.KieuGiam,
                GiaTri = model.GiaTriDaPhanTich,
                BatDau = VietnamToUtc(model.BatDau),
                KetThuc = VietnamToUtc(model.KetThuc),
                HoatDong = model.HoatDong
            });
            try
            {
                db.SaveChanges();
            }
            catch (DbUpdateException ex)
            {
                if (!IsPromotionOverlapError(ex)) throw;
                ModelState.AddModelError("KetThuc", "Khuyến mãi đang hoạt động của xe này bị trùng khoảng thời gian. Vui lòng chọn khoảng thời gian khác.");
                return View("Form", PrepareForm(model));
            }
            TempData["Success"] = "Đã thêm khuyến mãi.";
            return RedirectToAction("Index");
        }

        [HttpGet]
        public ActionResult Edit(int id)
        {
            var promotion = db.KhuyenMai.SingleOrDefault(x => x.MaKhuyenMai == id);
            if (promotion == null) return HttpNotFound();
            return View("Form", PrepareForm(new AdminPromotionForm
            {
                MaKhuyenMai = promotion.MaKhuyenMai,
                MaXe = promotion.MaXe,
                TenKhuyenMai = promotion.TenKhuyenMai,
                KieuGiam = promotion.KieuGiam,
                GiaTri = promotion.GiaTri.ToString(CultureInfo.InvariantCulture),
                BatDau = UtcToVietnam(promotion.BatDau),
                KetThuc = UtcToVietnam(promotion.KetThuc),
                HoatDong = promotion.HoatDong
            }));
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Edit(int id, AdminPromotionForm model)
        {
            var promotion = db.KhuyenMai.SingleOrDefault(x => x.MaKhuyenMai == id);
            if (promotion == null) return HttpNotFound();
            model.MaKhuyenMai = id;
            ValidateForm(model, promotion);
            if (!ModelState.IsValid) return View("Form", PrepareForm(model));

            promotion.MaXe = model.MaXe.Value;
            promotion.TenKhuyenMai = model.TenKhuyenMai.Trim();
            promotion.KieuGiam = model.KieuGiam;
            promotion.GiaTri = model.GiaTriDaPhanTich;
            promotion.BatDau = VietnamToUtc(model.BatDau);
            promotion.KetThuc = VietnamToUtc(model.KetThuc);
            promotion.HoatDong = model.HoatDong;
            try
            {
                db.SaveChanges();
            }
            catch (DbUpdateException ex)
            {
                if (!IsPromotionOverlapError(ex)) throw;
                ModelState.AddModelError("KetThuc", "Khuyến mãi đang hoạt động của xe này bị trùng khoảng thời gian. Vui lòng chọn khoảng thời gian khác.");
                return View("Form", PrepareForm(model));
            }
            TempData["Success"] = "Đã cập nhật khuyến mãi.";
            return RedirectToAction("Index");
        }

        [HttpGet]
        public ActionResult Delete(int id)
        {
            var promotion = db.KhuyenMai.SingleOrDefault(x => x.MaKhuyenMai == id);
            if (promotion == null) return HttpNotFound();
            return View(new AdminDeleteDependencyViewModel
            {
                Id = id,
                Ten = promotion.TenKhuyenMai,
                HasDependencies = db.ChiTietDonHang.Any(x => x.MaKhuyenMai == id),
                DependencyMessage = db.ChiTietDonHang.Any(x => x.MaKhuyenMai == id)
                    ? "Khuyến mãi đã được dùng trong đơn hàng. Hệ thống sẽ ngừng áp dụng thay vì xóa lịch sử."
                    : null
            });
        }

        [HttpPost, ActionName("Delete"), ValidateAntiForgeryToken]
        public ActionResult DeleteConfirmed(int id)
        {
            var promotion = db.KhuyenMai.SingleOrDefault(x => x.MaKhuyenMai == id);
            if (promotion == null) return HttpNotFound();
            if (db.ChiTietDonHang.Any(x => x.MaKhuyenMai == id))
            {
                promotion.HoatDong = false;
                db.SaveChanges();
                TempData["Success"] = "Khuyến mãi đã được dùng trong đơn hàng nên được chuyển sang ngừng hoạt động.";
            }
            else
            {
                db.KhuyenMai.Remove(promotion);
                db.SaveChanges();
                TempData["Success"] = "Đã xóa khuyến mãi.";
            }
            return RedirectToAction("Index");
        }

        private AdminPromotionForm PrepareForm(AdminPromotionForm model)
        {
            var vehicles = db.Xe.Where(x => x.HoatDong || (model.MaXe.HasValue && x.MaXe == model.MaXe.Value))
                .OrderBy(x => x.TenXe).Select(x => new { x.MaXe, x.TenXe }).ToList();
            model.XeOptions = vehicles.Select(x => new SelectListItem
            {
                Value = x.MaXe.ToString(),
                Text = x.TenXe
            }).ToList();
            return model;
        }

        private void ValidateForm(AdminPromotionForm model, KhuyenMai current)
        {
            bool validVehicle = model.MaXe.HasValue && db.Xe.Any(x => x.MaXe == model.MaXe.Value && x.HoatDong);
            bool sameInactiveVehicle = current != null && model.MaXe == current.MaXe;
            if (!validVehicle && !sameInactiveVehicle)
                ModelState.AddModelError("MaXe", "Vui lòng chọn xe đang hoạt động.");

            decimal parsedValue;
            if (!TryParseDiscountValue(model.GiaTri, out parsedValue))
                ModelState.AddModelError("GiaTri", "Vui lòng nhập giá trị giảm hợp lệ, ví dụ 10 hoặc 10.5.");
            else
                model.GiaTriDaPhanTich = parsedValue;

            if (model.KieuGiam != Percentage && model.KieuGiam != FixedAmount)
                ModelState.AddModelError("KieuGiam", "Vui lòng chọn kiểu giảm hợp lệ.");
            else if (model.GiaTriDaPhanTich <= 0 || model.GiaTriDaPhanTich > 9999999999999999m)
                ModelState.AddModelError("GiaTri", "Giá trị giảm phải lớn hơn 0 và không vượt giới hạn cơ sở dữ liệu.");
            else if (model.KieuGiam == Percentage && model.GiaTriDaPhanTich > 100)
                ModelState.AddModelError("GiaTri", "Mức giảm phần trăm phải lớn hơn 0 và không quá 100%.");

            if (model.KetThuc <= model.BatDau)
                ModelState.AddModelError("KetThuc", "Thời điểm kết thúc phải sau thời điểm bắt đầu.");

            if (model.HoatDong && model.MaXe.HasValue && model.KetThuc > model.BatDau)
            {
                DateTime startUtc = VietnamToUtc(model.BatDau);
                DateTime endUtc = VietnamToUtc(model.KetThuc);
                bool hasCurrentPromotion = current != null;
                int currentPromotionId = hasCurrentPromotion ? current.MaKhuyenMai : 0;
                if (db.KhuyenMai.Any(x => x.HoatDong && x.MaXe == model.MaXe.Value &&
                    (!hasCurrentPromotion || x.MaKhuyenMai != currentPromotionId) &&
                    x.BatDau < endUtc && startUtc < x.KetThuc))
                    ModelState.AddModelError("KetThuc", "Khuyến mãi đang hoạt động của xe này bị trùng khoảng thời gian. Vui lòng chọn khoảng thời gian khác.");
            }
        }

        private static bool IsPromotionOverlapError(DbUpdateException exception)
        {
            for (Exception current = exception; current != null; current = current.InnerException)
            {
                var sqlException = current as SqlException;
                if (sqlException != null && sqlException.Errors.Cast<SqlError>().Any(error => error.Number == 50010))
                    return true;
            }
            return false;
        }

        private static bool TryParseDiscountValue(string input, out decimal value)
        {
            const NumberStyles styles = NumberStyles.AllowLeadingSign | NumberStyles.AllowDecimalPoint;
            if (decimal.TryParse(input, styles, CultureInfo.InvariantCulture, out value)) return true;
            return decimal.TryParse(input, styles, CultureInfo.GetCultureInfo("vi-VN"), out value);
        }

        private static DateTime UtcToVietnam(DateTime value)
        {
            return TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind(value, DateTimeKind.Utc), VietnamTimeZone);
        }

        private static DateTime VietnamToUtc(DateTime value)
        {
            return TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(value, DateTimeKind.Unspecified), VietnamTimeZone);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) db.Dispose();
            base.Dispose(disposing);
        }
    }
}
