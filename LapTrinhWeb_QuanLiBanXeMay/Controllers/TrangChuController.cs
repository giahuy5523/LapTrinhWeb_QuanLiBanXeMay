using System.Data.Entity;
using System.Linq;
using System.Web.Mvc;
using LapTrinhWeb_QuanLiBanXeMay.Models;

namespace LapTrinhWeb_QuanLiBanXeMay.Controllers
{
    public class TrangChuController : Controller
    {
        private DbXeMay db = new DbXeMay();

        public ActionResult Index()
        {
            var vm = new TrangChuVM
            {
                LoaiXes = db.LoaiXes.Where(l => l.HienThi).OrderBy(l => l.ThuTu).ToList(),
                XeNoiBat = db.XeMays.Include(x => x.AnhXes).Include(x => x.KhuyenMai)
                             .Where(x => x.NoiBat).OrderBy(x => x.Id).Take(4).ToList()
            };
            return View(vm);
        }

        [ChildActionOnly]   // chỉ được gọi từ @Html.Action trong layout
        public PartialViewResult MenuLoaiXe()
        {
            var ds = db.LoaiXes.Where(l => l.HienThi).OrderBy(l => l.ThuTu).ToList();
            return PartialView("_MenuLoaiXe", ds);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) db.Dispose();
            base.Dispose(disposing);
        }
    }
}