using System.Linq;
using System.Web.Mvc;
using LapTrinhWeb_QuanLiBanXeMay.Filters;
using LapTrinhWeb_QuanLiBanXeMay.Models;

namespace LapTrinhWeb_QuanLiBanXeMay.Controllers
{
    [SessionRole("QuanTriVien")]
    public class LoaiXeController : Controller
    {
        private readonly QuanLyXeDienEntities db = new QuanLyXeDienEntities();

        public ActionResult Index()
        {
            var model = db.LoaiXe.OrderBy(x => x.TenLoaiXe).Select(x => new AdminVehicleCategoryRow
            {
                MaLoaiXe = x.MaLoaiXe,
                TenLoaiXe = x.TenLoaiXe,
                HoatDong = x.HoatDong,
                SoXe = x.Xe.Count()
            }).ToList();
            return View(model);
        }

        [HttpGet]
        public ActionResult Create()
        {
            return View("Form", new AdminVehicleCategoryForm { HoatDong = true });
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Create(AdminVehicleCategoryForm model)
        {
            ValidateName(model.TenLoaiXe, null);
            if (!ModelState.IsValid) return View("Form", model);

            db.LoaiXe.Add(new LoaiXe { TenLoaiXe = model.TenLoaiXe.Trim(), HoatDong = model.HoatDong });
            db.SaveChanges();
            TempData["Success"] = "Đã thêm loại xe.";
            return RedirectToAction("Index");
        }

        [HttpGet]
        public ActionResult Edit(int id)
        {
            var category = db.LoaiXe.SingleOrDefault(x => x.MaLoaiXe == id);
            if (category == null) return HttpNotFound();
            return View("Form", new AdminVehicleCategoryForm
            {
                MaLoaiXe = category.MaLoaiXe,
                TenLoaiXe = category.TenLoaiXe,
                HoatDong = category.HoatDong
            });
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Edit(int id, AdminVehicleCategoryForm model)
        {
            var category = db.LoaiXe.SingleOrDefault(x => x.MaLoaiXe == id);
            if (category == null) return HttpNotFound();
            model.MaLoaiXe = id;
            ValidateName(model.TenLoaiXe, id);
            if (!ModelState.IsValid) return View("Form", model);

            category.TenLoaiXe = model.TenLoaiXe.Trim();
            category.HoatDong = model.HoatDong;
            db.SaveChanges();
            TempData["Success"] = "Đã cập nhật loại xe.";
            return RedirectToAction("Index");
        }

        [HttpGet]
        public ActionResult Delete(int id)
        {
            var category = db.LoaiXe.SingleOrDefault(x => x.MaLoaiXe == id);
            if (category == null) return HttpNotFound();
            int vehicleCount = db.Xe.Count(x => x.MaLoaiXe == id);
            return View(new AdminDeleteDependencyViewModel
            {
                Id = id,
                Ten = category.TenLoaiXe,
                HasDependencies = vehicleCount > 0,
                DependencyMessage = vehicleCount > 0
                    ? "Loại xe đang được sử dụng bởi " + vehicleCount + " xe. Hãy ngừng hoạt động loại xe để giữ nguyên liên kết."
                    : null
            });
        }

        [HttpPost, ActionName("Delete"), ValidateAntiForgeryToken]
        public ActionResult DeleteConfirmed(int id)
        {
            var category = db.LoaiXe.SingleOrDefault(x => x.MaLoaiXe == id);
            if (category == null) return HttpNotFound();
            if (db.Xe.Any(x => x.MaLoaiXe == id))
            {
                category.HoatDong = false;
                db.SaveChanges();
                TempData["Success"] = "Loại xe đã có xe liên kết nên được chuyển sang ngừng hoạt động.";
                return RedirectToAction("Index");
            }

            db.LoaiXe.Remove(category);
            db.SaveChanges();
            TempData["Success"] = "Đã xóa loại xe.";
            return RedirectToAction("Index");
        }

        private void ValidateName(string name, int? currentId)
        {
            string normalized = (name ?? "").Trim();
            if (normalized.Length > 0 && db.LoaiXe.Any(x => x.TenLoaiXe == normalized && (!currentId.HasValue || x.MaLoaiXe != currentId.Value)))
                ModelState.AddModelError("TenLoaiXe", "Tên loại xe này đã tồn tại.");
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) db.Dispose();
            base.Dispose(disposing);
        }
    }
}
