using System.Data.Entity;
using System.Linq;
using System.Net;
using System.Web.Mvc;
using LapTrinhWeb_QuanLiBanXeMay.Models;

namespace LapTrinhWeb_QuanLiBanXeMay.Controllers
{
    // TODO: thêm [Authorize(Roles = "Admin")] khi nhóm làm xong đăng nhập
    public class LoaiXeController : Controller
    {
        private DbXeMay db = new DbXeMay();

        public ActionResult Index()
        {
            return View(db.LoaiXes.Include(l => l.XeMays).OrderBy(l => l.ThuTu).ToList());
        }

        public ActionResult Create()
        {
            return View(new LoaiXe { HienThi = true });
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Create(LoaiXe loaiXe)
        {
            if (db.LoaiXes.Any(l => l.TenLoai == loaiXe.TenLoai))
                ModelState.AddModelError("TenLoai", "Tên loại xe đã tồn tại");
            if (!ModelState.IsValid) return View(loaiXe);

            db.LoaiXes.Add(loaiXe);
            db.SaveChanges();
            TempData["ThongBao"] = "Thêm loại xe thành công";
            return RedirectToAction("Index");
        }

        public ActionResult Edit(int? id)
        {
            if (id == null) return new HttpStatusCodeResult(HttpStatusCode.BadRequest);
            var loaiXe = db.LoaiXes.Find(id);
            if (loaiXe == null) return HttpNotFound();
            return View(loaiXe);
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Edit(LoaiXe loaiXe)
        {
            if (db.LoaiXes.Any(l => l.TenLoai == loaiXe.TenLoai && l.Id != loaiXe.Id))
                ModelState.AddModelError("TenLoai", "Tên loại xe đã tồn tại");
            if (!ModelState.IsValid) return View(loaiXe);

            db.Entry(loaiXe).State = EntityState.Modified;
            db.SaveChanges();
            TempData["ThongBao"] = "Cập nhật loại xe thành công";
            return RedirectToAction("Index");
        }

        public ActionResult Delete(int? id)
        {
            if (id == null) return new HttpStatusCodeResult(HttpStatusCode.BadRequest);
            var loaiXe = db.LoaiXes.Include(l => l.XeMays).FirstOrDefault(l => l.Id == id);
            if (loaiXe == null) return HttpNotFound();
            return View(loaiXe);
        }

        [HttpPost, ActionName("Delete"), ValidateAntiForgeryToken]
        public ActionResult DeleteConfirmed(int id)
        {
            if (db.XeMays.Any(x => x.LoaiXeId == id))
            {
                TempData["Loi"] = "Loại xe này còn xe, không thể xoá. Hãy chuyển hoặc xoá xe trước.";
                return RedirectToAction("Index");
            }
            var loaiXe = db.LoaiXes.Find(id);
            db.LoaiXes.Remove(loaiXe);
            db.SaveChanges();
            TempData["ThongBao"] = "Đã xoá loại xe";
            return RedirectToAction("Index");
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) db.Dispose();
            base.Dispose(disposing);
        }
    }
}