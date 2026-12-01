using System;
using System.IO;
using System.Linq;
using System.Globalization;
using System.Text;
using System.Transactions;
using System.Web;
using System.Web.Mvc;
using LapTrinhWeb_QuanLiBanXeMay.Filters;
using LapTrinhWeb_QuanLiBanXeMay.Models;

namespace LapTrinhWeb_QuanLiBanXeMay.Controllers
{
    [SessionRole("QuanTriVien")]
    public class AdminXeController : Controller
    {
        private const int PageSize = 10;
        private const int MaxImageBytes = 5 * 1024 * 1024;
        private readonly QuanLyXeDienEntities db = new QuanLyXeDienEntities();

        public ActionResult Index(int page = 1)
        {
            int total = db.Xe.Count();
            int pageCount = Math.Max(1, (int)Math.Ceiling(total / (double)PageSize));
            page = Math.Max(1, Math.Min(page, pageCount));

            var vehicles = db.Xe.OrderByDescending(x => x.MaXe)
                .Skip((page - 1) * PageSize).Take(PageSize).ToList();
            var ids = vehicles.Select(x => x.MaXe).ToList();
            var categoryIds = vehicles.Select(x => x.MaLoaiXe).Distinct().ToList();
            var categoryNames = db.LoaiXe.Where(l => categoryIds.Contains(l.MaLoaiXe))
                .ToDictionary(l => l.MaLoaiXe, l => l.TenLoaiXe);
            var images = db.AnhXe.Where(a => ids.Contains(a.MaXe))
                .OrderByDescending(a => a.AnhChinh).ThenBy(a => a.ThuTu).ToList();

            var model = new AdminVehicleListPage
            {
                Page = page,
                PageCount = pageCount,
                TotalCount = total,
                Vehicles = vehicles.Select(x => new AdminVehicleListItem
                {
                    MaXe = x.MaXe,
                    TenXe = x.TenXe,
                    TenLoaiXe = categoryNames.ContainsKey(x.MaLoaiXe) ? categoryNames[x.MaLoaiXe] : "",
                    GiaNiemYet = x.GiaNiemYet,
                    HoatDong = x.HoatDong,
                    NoiBat = x.NoiBat,
                    Anh = images.Where(a => a.MaXe == x.MaXe).Select(a => a.DuongDan).FirstOrDefault()
                }).ToList()
            };

            return View(model);
        }

        [HttpGet]
        public ActionResult Create()
        {
            return View("Form", PrepareForm(new AdminVehicleFormViewModel { HoatDong = true }));
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Create(AdminVehicleFormViewModel model)
        {
            ValidateCategory(model);
            if (!ModelState.IsValid)
                return View("Form", PrepareForm(model));

            string imagePath = SaveUploadedImage(model.ImageFile);
            if (!ModelState.IsValid)
                return View("Form", PrepareForm(model));

            try
            {
                using (var transaction = new TransactionScope())
                {
                    var vehicle = new Xe
                    {
                        MaLoaiXe = model.MaLoaiXe.Value,
                        TenXe = model.TenXe.Trim(),
                        Slug = CreateUniqueSlug(model.TenXe, null),
                        ThuongHieu = model.ThuongHieu.Trim(),
                        GiaNiemYet = model.GiaNiemYet,
                        MoTa = model.MoTa,
                        ThongSo = model.ThongSo,
                        HoatDong = model.HoatDong,
                        NoiBat = model.NoiBat,
                        NgayTao = DateTime.UtcNow
                    };
                    db.Xe.Add(vehicle);
                    db.SaveChanges();

                    if (!string.IsNullOrEmpty(imagePath))
                    {
                        db.AnhXe.Add(new AnhXe { MaXe = vehicle.MaXe, DuongDan = imagePath, AnhChinh = true, ThuTu = 0 });
                        db.SaveChanges();
                    }
                    transaction.Complete();
                }

                TempData["Success"] = "Đã thêm xe mới.";
                return RedirectToAction("Index");
            }
            catch
            {
                DeleteManagedImage(imagePath);
                throw;
            }
        }

        [HttpGet]
        public ActionResult Edit(int id)
        {
            var vehicle = db.Xe.SingleOrDefault(x => x.MaXe == id);
            if (vehicle == null) return HttpNotFound();

            var image = db.AnhXe.Where(a => a.MaXe == id && a.AnhChinh)
                .Select(a => a.DuongDan).FirstOrDefault();
            var model = new AdminVehicleFormViewModel
            {
                MaXe = vehicle.MaXe,
                TenXe = vehicle.TenXe,
                ThuongHieu = vehicle.ThuongHieu,
                MaLoaiXe = vehicle.MaLoaiXe,
                GiaNiemYet = vehicle.GiaNiemYet,
                MoTa = vehicle.MoTa,
                ThongSo = vehicle.ThongSo,
                HoatDong = vehicle.HoatDong,
                NoiBat = vehicle.NoiBat,
                ExistingImage = image,
                ColorImages = PrepareColorImages(id)
            };
            return View("Form", PrepareForm(model));
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Edit(int id, AdminVehicleFormViewModel model)
        {
            var vehicle = db.Xe.SingleOrDefault(x => x.MaXe == id);
            if (vehicle == null) return HttpNotFound();
            model.MaXe = id;
            ValidateCategory(model);
            ValidateColorVariants(id, model);
            if (!ModelState.IsValid)
            {
                model.ExistingImage = db.AnhXe.Where(a => a.MaXe == id && a.AnhChinh)
                    .Select(a => a.DuongDan).FirstOrDefault();
                model.ColorImages = PrepareColorImages(id);
                return View("Form", PrepareForm(model));
            }

            string newImagePath = SaveUploadedImage(model.ImageFile);
            var newColorImages = new System.Collections.Generic.List<Tuple<int, string>>();
            for (int i = 0; model.ColorImages != null && i < model.ColorImages.Count; i++)
            {
                var colorImage = model.ColorImages[i];
                if (colorImage.ImageFile == null) continue;
                string uploadedPath = SaveUploadedImage(colorImage.ImageFile, "ColorImages[" + i + "].ImageFile");
                if (!string.IsNullOrEmpty(uploadedPath))
                    newColorImages.Add(Tuple.Create(colorImage.MaBienThe, uploadedPath));
            }
            if (!ModelState.IsValid)
            {
                DeleteManagedImage(newImagePath);
                foreach (var uploaded in newColorImages) DeleteManagedImage(uploaded.Item2);
                model.ExistingImage = db.AnhXe.Where(a => a.MaXe == id && a.AnhChinh)
                    .Select(a => a.DuongDan).FirstOrDefault();
                model.ColorImages = PrepareColorImages(id);
                return View("Form", PrepareForm(model));
            }

            var previousColorImagePaths = new System.Collections.Generic.List<string>();
            string previousImagePath = null;
            try
            {
                vehicle.MaLoaiXe = model.MaLoaiXe.Value;
                vehicle.TenXe = model.TenXe.Trim();
                vehicle.Slug = CreateUniqueSlug(model.TenXe, id);
                vehicle.ThuongHieu = model.ThuongHieu.Trim();
                vehicle.GiaNiemYet = model.GiaNiemYet;
                vehicle.MoTa = model.MoTa;
                vehicle.ThongSo = model.ThongSo;
                vehicle.HoatDong = model.HoatDong;
                vehicle.NoiBat = model.NoiBat;

                if (!string.IsNullOrEmpty(newImagePath))
                {
                    var mainImage = db.AnhXe.FirstOrDefault(a => a.MaXe == id && a.AnhChinh);
                    if (mainImage == null)
                        db.AnhXe.Add(new AnhXe { MaXe = id, DuongDan = newImagePath, AnhChinh = true, ThuTu = 0 });
                    else
                    {
                        previousImagePath = mainImage.DuongDan;
                        mainImage.DuongDan = newImagePath;
                    }
                }

                foreach (var uploaded in newColorImages)
                {
                    var colorImage = db.AnhXe.FirstOrDefault(a => a.MaXe == id && a.MaBienThe == uploaded.Item1);
                    if (colorImage == null)
                    {
                        db.AnhXe.Add(new AnhXe
                        {
                            MaXe = id,
                            MaBienThe = uploaded.Item1,
                            DuongDan = uploaded.Item2,
                            AnhChinh = false,
                            ThuTu = 1
                        });
                    }
                    else
                    {
                        previousColorImagePaths.Add(colorImage.DuongDan);
                        colorImage.DuongDan = uploaded.Item2;
                    }
                }

                db.SaveChanges();
            }
            catch
            {
                DeleteManagedImage(newImagePath);
                foreach (var uploaded in newColorImages) DeleteManagedImage(uploaded.Item2);
                throw;
            }

            if (!string.Equals(previousImagePath, newImagePath, StringComparison.OrdinalIgnoreCase))
                DeleteManagedImage(previousImagePath);
            foreach (string previousPath in previousColorImagePaths) DeleteManagedImage(previousPath);
            TempData["Success"] = "Đã cập nhật thông tin xe.";
            return RedirectToAction("Index");
        }

        [HttpGet]
        public ActionResult Delete(int id)
        {
            var vehicle = db.Xe.SingleOrDefault(x => x.MaXe == id);
            if (vehicle == null) return HttpNotFound();
            return View(BuildDeleteModel(vehicle));
        }

        [HttpPost, ActionName("Delete"), ValidateAntiForgeryToken]
        public ActionResult DeleteConfirmed(int id)
        {
            var vehicle = db.Xe.SingleOrDefault(x => x.MaXe == id);
            if (vehicle == null) return HttpNotFound();

            var model = BuildDeleteModel(vehicle);
            if (model.HasDependencies)
            {
                ModelState.AddModelError("", model.DependencyMessage + " Hãy tắt trạng thái Hoạt động thay vì xóa xe đã phát sinh dữ liệu.");
                return View("Delete", model);
            }

            var images = db.AnhXe.Where(a => a.MaXe == id).ToList();
            var imagePaths = images.Select(a => a.DuongDan).ToList();
            foreach (var image in images) db.AnhXe.Remove(image);
            db.Xe.Remove(vehicle);
            db.SaveChanges();
            foreach (string path in imagePaths) DeleteManagedImage(path);

            TempData["Success"] = "Đã xóa xe.";
            return RedirectToAction("Index");
        }

        private AdminVehicleDeleteViewModel BuildDeleteModel(Xe vehicle)
        {
            int variants = db.BienTheXe.Count(x => x.MaXe == vehicle.MaXe);
            int orderLines = (from line in db.ChiTietDonHang
                              join variant in db.BienTheXe on line.MaBienThe equals variant.MaBienThe
                              where variant.MaXe == vehicle.MaXe
                              select line.MaChiTietDon).Count();
            int promotions = db.KhuyenMai.Count(x => x.MaXe == vehicle.MaXe);
            int reviews = db.DanhGia.Count(x => x.MaXe == vehicle.MaXe);
            int warrantyPolicies = db.ChinhSachBaoHanh.Count(x => x.MaXe == vehicle.MaXe);
            var parts = new System.Collections.Generic.List<string>();
            if (variants > 0) parts.Add(variants + " biến thể");
            if (orderLines > 0) parts.Add(orderLines + " chi tiết đơn hàng");
            if (promotions > 0) parts.Add(promotions + " khuyến mãi");
            if (reviews > 0) parts.Add(reviews + " đánh giá");
            if (warrantyPolicies > 0) parts.Add(warrantyPolicies + " chính sách bảo hành");

            return new AdminVehicleDeleteViewModel
            {
                MaXe = vehicle.MaXe,
                TenXe = vehicle.TenXe,
                Anh = db.AnhXe.Where(a => a.MaXe == vehicle.MaXe && a.AnhChinh)
                    .Select(a => a.DuongDan).FirstOrDefault(),
                HasDependencies = parts.Count > 0,
                DependencyMessage = parts.Count == 0 ? null : "Không thể xóa vì xe đang được tham chiếu bởi: " + string.Join(", ", parts) + "."
            };
        }

        private void ValidateCategory(AdminVehicleFormViewModel model)
        {
            bool validActiveCategory = model.MaLoaiXe.HasValue &&
                db.LoaiXe.Any(x => x.MaLoaiXe == model.MaLoaiXe.Value && x.HoatDong);
            bool currentCategoryOnEdit = model.MaXe.HasValue && model.MaLoaiXe.HasValue &&
                db.Xe.Any(x => x.MaXe == model.MaXe.Value && x.MaLoaiXe == model.MaLoaiXe.Value);
            if (!validActiveCategory && !currentCategoryOnEdit)
                ModelState.AddModelError("MaLoaiXe", "Vui lòng chọn loại xe hợp lệ.");
        }

        private void ValidateColorVariants(int vehicleId, AdminVehicleFormViewModel model)
        {
            var submittedVariants = new System.Collections.Generic.HashSet<int>();
            for (int i = 0; model.ColorImages != null && i < model.ColorImages.Count; i++)
            {
                int variantId = model.ColorImages[i].MaBienThe;
                if (!submittedVariants.Add(variantId))
                {
                    ModelState.AddModelError("ColorImages[" + i + "].MaBienThe", "Biến thể màu bị lặp.");
                    continue;
                }
                if (!db.BienTheXe.Any(x => x.MaXe == vehicleId && x.MaBienThe == variantId && x.HoatDong))
                    ModelState.AddModelError("ColorImages[" + i + "].MaBienThe", "Biến thể màu không thuộc xe này.");
            }
        }

        private System.Collections.Generic.IList<AdminVehicleColorImageViewModel> PrepareColorImages(int vehicleId)
        {
            var variants = db.BienTheXe.Where(x => x.MaXe == vehicleId && x.HoatDong)
                .OrderBy(x => x.MaBienThe)
                .Select(x => new { x.MaBienThe, x.MauSac.TenMau })
                .ToList();
            var variantIds = variants.Select(x => x.MaBienThe).ToList();
            var images = db.AnhXe.Where(x => x.MaXe == vehicleId && x.MaBienThe.HasValue && variantIds.Contains(x.MaBienThe.Value))
                .OrderBy(x => x.ThuTu).ToList()
                .GroupBy(x => x.MaBienThe.Value)
                .ToDictionary(x => x.Key, x => x.First().DuongDan);

            return variants.Select(x => new AdminVehicleColorImageViewModel
            {
                MaBienThe = x.MaBienThe,
                TenMau = x.TenMau,
                ExistingImage = images.ContainsKey(x.MaBienThe) ? images[x.MaBienThe] : null
            }).ToList();
        }

        private AdminVehicleFormViewModel PrepareForm(AdminVehicleFormViewModel model)
        {
            var categories = db.LoaiXe
                .Where(x => x.HoatDong || (model.MaLoaiXe.HasValue && x.MaLoaiXe == model.MaLoaiXe.Value))
                .OrderBy(x => x.TenLoaiXe)
                .Select(x => new { x.MaLoaiXe, x.TenLoaiXe })
                .ToList();
            model.LoaiXeOptions = categories.Select(x => new SelectListItem
            {
                Value = x.MaLoaiXe.ToString(),
                Text = x.TenLoaiXe
            }).ToList();
            return model;
        }

        private string SaveUploadedImage(HttpPostedFileBase file, string modelKey = "ImageFile")
        {
            if (file == null) return null;
            if (file.ContentLength <= 0)
            {
                ModelState.AddModelError(modelKey, "Tệp ảnh không được để trống.");
                return null;
            }
            string extension = Path.GetExtension(file.FileName);
            string[] allowed = { ".jpg", ".jpeg", ".png", ".webp" };
            if (file.ContentLength > MaxImageBytes || !allowed.Contains(extension, StringComparer.OrdinalIgnoreCase) || !IsValidImageContent(file))
            {
                ModelState.AddModelError(modelKey, "Tệp không phải ảnh JPG, PNG hoặc WebP hợp lệ, hoặc dung lượng vượt quá 5 MB.");
                return null;
            }

            string folder = Server.MapPath("~/Content/Img/");
            Directory.CreateDirectory(folder);
            string fileName = Guid.NewGuid().ToString("N") + extension.ToLowerInvariant();
            file.SaveAs(Path.Combine(folder, fileName));
            return "~/Content/Img/" + fileName;
        }

        private bool IsValidImageContent(HttpPostedFileBase file)
        {
            var stream = file.InputStream;
            if (stream == null || !stream.CanRead || !stream.CanSeek) return false;
            long originalPosition = stream.Position;
            try
            {
                var header = new byte[12];
                int count = stream.Read(header, 0, header.Length);
                string extension = Path.GetExtension(file.FileName).ToLowerInvariant();
                if (extension == ".png")
                    return count >= 8 && header[0] == 0x89 && header[1] == 0x50 && header[2] == 0x4E && header[3] == 0x47 && header[4] == 0x0D && header[5] == 0x0A && header[6] == 0x1A && header[7] == 0x0A;
                if (extension == ".jpg" || extension == ".jpeg")
                    return count >= 3 && header[0] == 0xFF && header[1] == 0xD8 && header[2] == 0xFF;
                if (extension == ".webp")
                    return count >= 12 && header[0] == 'R' && header[1] == 'I' && header[2] == 'F' && header[3] == 'F' && header[8] == 'W' && header[9] == 'E' && header[10] == 'B' && header[11] == 'P';
                return false;
            }
            finally
            {
                stream.Position = originalPosition;
            }
        }

        private void DeleteManagedImage(string virtualPath)
        {
            if (string.IsNullOrWhiteSpace(virtualPath) || !virtualPath.StartsWith("~/Content/Img/", StringComparison.OrdinalIgnoreCase))
                return;
            if (db.AnhXe.Any(a => a.DuongDan == virtualPath)) return;
            string fullPath = Server.MapPath(virtualPath);
            string managedRoot = Server.MapPath("~/Content/Img/");
            if (fullPath.StartsWith(managedRoot, StringComparison.OrdinalIgnoreCase) && System.IO.File.Exists(fullPath))
                System.IO.File.Delete(fullPath);
        }

        private string CreateUniqueSlug(string name, int? currentId)
        {
            string normalized = name.Normalize(NormalizationForm.FormD);
            var builder = new StringBuilder();
            foreach (char c in normalized)
            {
                if (CharUnicodeInfo.GetUnicodeCategory(c) == UnicodeCategory.NonSpacingMark) continue;
                if (char.IsLetterOrDigit(c)) builder.Append(char.ToLowerInvariant(c));
                else if (builder.Length > 0 && builder[builder.Length - 1] != '-') builder.Append('-');
            }
            string baseSlug = builder.ToString().Trim('-');
            if (baseSlug.Length > 140) baseSlug = baseSlug.Substring(0, 140).TrimEnd('-');
            if (string.IsNullOrEmpty(baseSlug)) baseSlug = "xe";

            string candidate = baseSlug;
            int suffix = 2;
            while (db.Xe.Any(x => x.Slug == candidate && (!currentId.HasValue || x.MaXe != currentId.Value)))
            {
                string ending = "-" + suffix++;
                candidate = baseSlug.Substring(0, Math.Min(baseSlug.Length, 160 - ending.Length)) + ending;
            }
            return candidate;
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) db.Dispose();
            base.Dispose(disposing);
        }
    }
}
