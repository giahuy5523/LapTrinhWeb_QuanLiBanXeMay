using System;
using System.Data.Entity;
using System.Linq;
using System.Net;
using System.Web.Mvc;
using LapTrinhWeb_QuanLiBanXeMay.Models;

namespace LapTrinhWeb_QuanLiBanXeMay.Controllers
{
    // TODO: thêm [Authorize(Roles = "Admin")] khi nhóm làm xong đăng nhập
    public class KhuyenMaiController : Controller
    {
        private DbXeMay db = new DbXeMay();

        public ActionResult Index()
        {
            return View(db.KhuyenMais.Include(k => k.XeMays)
                          .OrderByDescending(k => k.NgayBatDau).ToList());
        }

        public ActionResult Create()
        {
            var km = new KhuyenMai
            {
                NgayBatDau = DateTime.Today,
                NgayKetThuc = DateTime.Today.AddMonths(1),
                TrangThai = true
            };
            NapDanhSachXe(new int[0]);
            return View(km);
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Create(KhuyenMai km, int[] xeIds)
        {
            KiemTra(km);
            if (!ModelState.IsValid)
            {
                NapDanhSachXe(xeIds);
                return View(km);
            }
            db.KhuyenMais.Add(km);
            db.SaveChanges();
            GanXe(km.Id, xeIds);
            TempData["ThongBao"] = "Thêm khuyến mãi thành công";
            return RedirectToAction("Index");
        }

        public ActionResult Edit(int? id)
        {
            if (id == null) return new HttpStatusCodeResult(HttpStatusCode.BadRequest);
            var km = db.KhuyenMais.Include(k => k.XeMays).FirstOrDefault(k => k.Id == id);
            if (km == null) return HttpNotFound();
            NapDanhSachXe(km.XeMays.Select(x => x.Id).ToArray());
            return View(km);
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Edit(KhuyenMai km, int[] xeIds)
        {
            KiemTra(km);
            if (!ModelState.IsValid)
            {
                NapDanhSachXe(xeIds);
                return View(km);
            }
            db.Entry(km).State = EntityState.Modified;
            db.SaveChanges();
            GanXe(km.Id, xeIds);
            TempData["ThongBao"] = "Cập nhật khuyến mãi thành công";
            return RedirectToAction("Index");
        }

        public ActionResult Delete(int? id)
        {
            if (id == null) return new HttpStatusCodeResult(HttpStatusCode.BadRequest);
            var km = db.KhuyenMais.Include(k => k.XeMays).FirstOrDefault(k => k.Id == id);
            if (km == null) return HttpNotFound();
            return View(km);
        }

        [HttpPost, ActionName("Delete"), ValidateAntiForgeryToken]
        public ActionResult DeleteConfirmed(int id)
        {
            // gỡ khuyến mãi khỏi các xe trước khi xoá
            foreach (var xe in db.XeMays.Where(x => x.KhuyenMaiId == id))
                xe.KhuyenMaiId = null;
            var km = db.KhuyenMais.Find(id);
            db.KhuyenMais.Remove(km);
            db.SaveChanges();
            TempData["ThongBao"] = "Đã xoá khuyến mãi";
            return RedirectToAction("Index");
        }

        // ---------- hàm phụ ----------
        private void KiemTra(KhuyenMai km)
        {
            if (km.NgayKetThuc < km.NgayBatDau)
                ModelState.AddModelError("NgayKetThuc", "Ngày kết thúc phải sau ngày bắt đầu");
        }

        private void NapDanhSachXe(int[] daChon)
        {
            ViewBag.Xes = db.XeMays.OrderBy(x => x.TenXe).ToList();
            ViewBag.XeDaChon = daChon ?? new int[0];
        }

        // xe được tick thì gán vào khuyến mãi này (xe đang ở KM khác sẽ chuyển sang), xe bỏ tick thì gỡ ra
        private void GanXe(int kmId, int[] xeIds)
        {
            xeIds = xeIds ?? new int[0];
            foreach (var xe in db.XeMays.Where(x => x.KhuyenMaiId == kmId && !xeIds.Contains(x.Id)))
                xe.KhuyenMaiId = null;
            foreach (var xe in db.XeMays.Where(x => xeIds.Contains(x.Id)))
                xe.KhuyenMaiId = kmId;
            db.SaveChanges();
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) db.Dispose();
            base.Dispose(disposing);
        }
    }
}