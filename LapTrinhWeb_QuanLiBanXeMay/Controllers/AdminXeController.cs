using System;
using System.IO;
using System.Linq;
using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;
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
        private const string UploadUrlPrefix = "~/Content/Uploads/Xe/";
        private static readonly string[] ImageExtensions = { ".jpg", ".jpeg", ".png", ".webp" };
        private static readonly Regex UploadName = new Regex(@"\A[0-9a-f]{32}\.(?:jpe?g|png|webp)\z", RegexOptions.CultureInvariant);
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
                ExistingImage = image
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
            if (!ModelState.IsValid)
            {
                model.ExistingImage = db.AnhXe.Where(a => a.MaXe == id && a.AnhChinh)
                    .Select(a => a.DuongDan).FirstOrDefault();
                return View("Form", PrepareForm(model));
            }

            string newImagePath = SaveUploadedImage(model.ImageFile);
            if (!ModelState.IsValid)
            {
                model.ExistingImage = db.AnhXe.Where(a => a.MaXe == id && a.AnhChinh)
                    .Select(a => a.DuongDan).FirstOrDefault();
                return View("Form", PrepareForm(model));
            }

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

                string previousImagePath = null;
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

                db.SaveChanges();
                if (!string.Equals(previousImagePath, newImagePath, StringComparison.OrdinalIgnoreCase))
                    DeleteManagedImage(previousImagePath);
                TempData["Success"] = "Đã cập nhật thông tin xe.";
                return RedirectToAction("Index");
            }
            catch
            {
                DeleteManagedImage(newImagePath);
                throw;
            }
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

        private string SaveUploadedImage(HttpPostedFileBase file)
        {
            if (file == null) return null;
            if (file.ContentLength <= 0)
            {
                ModelState.AddModelError("ImageFile", "Tệp ảnh không được để trống.");
                return null;
            }
            string extension = ImageExtensions.FirstOrDefault(ext => file.FileName != null &&
                file.FileName.EndsWith(ext, StringComparison.OrdinalIgnoreCase));
            if (file.ContentLength > MaxImageBytes || extension == null || !IsValidImageContent(file, extension))
            {
                ModelState.AddModelError("ImageFile", "Tệp không phải ảnh JPG, PNG hoặc WebP hợp lệ, hoặc dung lượng vượt quá 5 MB.");
                return null;
            }

            string folder = GetUploadDirectory(create: true);
            if (folder == null)
            {
                ModelState.AddModelError("ImageFile", "Thư mục tải ảnh lên không hợp lệ.");
                return null;
            }
            string fileName = Guid.NewGuid().ToString("N") + extension;
            file.SaveAs(Path.Combine(folder, fileName));
            return UploadUrlPrefix + fileName;
        }

        private bool IsValidImageContent(HttpPostedFileBase file, string extension)
        {
            var stream = file.InputStream;
            if (stream == null || !stream.CanRead || !stream.CanSeek) return false;
            long originalPosition = stream.Position;
            try
            {
                var header = new byte[12];
                int count = 0;
                while (count < header.Length)
                {
                    int read = stream.Read(header, count, header.Length - count);
                    if (read == 0) break;
                    count += read;
                }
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
            if (string.IsNullOrEmpty(virtualPath) || !virtualPath.StartsWith(UploadUrlPrefix, StringComparison.Ordinal))
                return;
            string fileName = virtualPath.Substring(UploadUrlPrefix.Length);
            if (!UploadName.IsMatch(fileName)) return;

            // Display pages also accept site-root paths with or without a leading slash.
            string rootedPath = virtualPath.Substring(1).ToLowerInvariant();
            string relativePath = rootedPath.Substring(1);
            string appPath = "~" + rootedPath;
            if (db.AnhXe.Any(a => a.DuongDan.ToLower() == appPath ||
                a.DuongDan.ToLower() == rootedPath || a.DuongDan.ToLower() == relativePath))
                return;

            try
            {
                string folder = GetUploadDirectory(create: false);
                if (folder == null) return;
                string fullPath = Path.Combine(folder, fileName);
                if (System.IO.File.Exists(fullPath) &&
                    (System.IO.File.GetAttributes(fullPath) & FileAttributes.ReparsePoint) == 0)
                    System.IO.File.Delete(fullPath);
            }
            catch (IOException ex)
            {
                System.Diagnostics.Trace.TraceWarning("Could not clean up vehicle upload {0}: {1}", fileName, ex.Message);
            }
            catch (UnauthorizedAccessException ex)
            {
                System.Diagnostics.Trace.TraceWarning("Could not clean up vehicle upload {0}: {1}", fileName, ex.Message);
            }
        }

        private string GetUploadDirectory(bool create)
        {
            string folder = Server.MapPath("~/");
            foreach (string segment in new[] { "Content", "Uploads", "Xe" })
            {
                folder = Path.Combine(folder, segment);
                if (!Directory.Exists(folder))
                {
                    if (!create) return null;
                    Directory.CreateDirectory(folder);
                }
                if ((System.IO.File.GetAttributes(folder) & FileAttributes.ReparsePoint) != 0)
                    return null;
            }
            return folder;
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
