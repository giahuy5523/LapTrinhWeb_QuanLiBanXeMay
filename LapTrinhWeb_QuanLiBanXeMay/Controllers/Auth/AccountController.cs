using System;
using System.Data.Entity.Infrastructure;
using System.Data.SqlClient;
using System.Linq;
using System.Security.Cryptography;
using System.Web;
using System.Web.Mvc;
using System.Web.Security;
using LapTrinhWeb_QuanLiBanXeMay.Models;

namespace LapTrinhWeb_QuanLiBanXeMay.Controllers.Auth
{
    [RequireHttps]
    public class AccountController : Controller
    {
        private const string TransitionCookieName = "__Host-SessionBridge";
        private const string TransitionMarker = "session-transition";
        private readonly QuanLyXeDienEntities db = new QuanLyXeDienEntities();

        [HttpGet]
        public ActionResult Register(string returnUrl)
        {
            ViewBag.ReturnUrl = SafeReturnUrl(returnUrl);
            return View();
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Register(RegisterViewModel model, string returnUrl)
        {
            ViewBag.ReturnUrl = SafeReturnUrl(returnUrl);
            if (!ModelState.IsValid) return View(model);

            string email = model.Email.Trim();
            string normalizedEmail = email.ToLowerInvariant();
            if (db.NguoiDung.Any(x => x.EmailChuan == normalizedEmail))
            {
                TempData["AccountMessage"] = "Nếu thông tin hợp lệ, bạn có thể đăng nhập.";
                return RedirectToAction("Login", new { returnUrl = SafeReturnUrl(returnUrl) });
            }

            var customerRole = db.VaiTro.SingleOrDefault(x => x.TenVaiTro == "KhachHang");
            if (customerRole == null)
            {
                System.Diagnostics.Trace.TraceError("Missing KhachHang role in database.");
                return new HttpStatusCodeResult(500, "Hệ thống chưa cấu hình vai trò khách hàng.");
            }

            byte[] salt, hash;
            PasswordHasher.Hash(model.MatKhau, out salt, out hash);
            db.NguoiDung.Add(new NguoiDung
            {
                HoTen = model.HoTen.Trim(),
                Email = email,
                // EmailChuan is a computed database column.
                MaVaiTro = customerRole.MaVaiTro,
                MatKhauBam = hash,
                Salt = salt,
                SoVongLap = PasswordHasher.CurrentIterations,
                EmailDaXacMinh = false,
                HoatDong = true,
                NgayTao = DateTime.UtcNow
            });

            try
            {
                db.SaveChanges();
            }
            catch (DbUpdateException ex)
            {
                var sql = ex.GetBaseException() as SqlException;
                if (sql != null && (sql.Number == 2601 || sql.Number == 2627))
                {
                    // Do not disclose whether an email is already registered.
                    TempData["AccountMessage"] = "Nếu thông tin hợp lệ, bạn có thể đăng nhập.";
                    return RedirectToAction("Login", new { returnUrl = SafeReturnUrl(returnUrl) });
                }

                System.Diagnostics.Trace.TraceError(ex.ToString());
                ModelState.AddModelError("", "Chưa thể tạo tài khoản. Vui lòng thử lại.");
                return View(model);
            }

            TempData["AccountMessage"] = "Nếu thông tin hợp lệ, bạn có thể đăng nhập.";
            return RedirectToAction("Login", new { returnUrl = SafeReturnUrl(returnUrl) });
        }

        [HttpGet]
        public ActionResult Login(string returnUrl)
        {
            return View(new LoginViewModel { ReturnUrl = SafeReturnUrl(returnUrl) });
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Login(LoginViewModel model, string returnUrl)
        {
            if (model != null) model.ReturnUrl = SafeReturnUrl(model.ReturnUrl);
            if (!ModelState.IsValid) return View(model);

            string email = model.Email.Trim().ToLowerInvariant();
            var user = db.NguoiDung.SingleOrDefault(x => x.EmailChuan == email && x.HoatDong);
            if (user == null)
            {
                PasswordHasher.BurnForUnknownAccount(model.MatKhau);
                ModelState.AddModelError("", "Email hoặc mật khẩu không đúng.");
                return View(model);
            }

            if (!PasswordHasher.Verify(model.MatKhau, user.Salt, user.MatKhauBam, user.SoVongLap))
            {
                if (PasswordHasher.NeedsUpgrade(user.SoVongLap))
                    PasswordHasher.BurnForUnknownAccount(model.MatKhau);
                ModelState.AddModelError("", "Email hoặc mật khẩu không đúng.");
                return View(model);
            }

            if (PasswordHasher.NeedsUpgrade(user.SoVongLap))
            {
                byte[] newSalt, newHash;
                PasswordHasher.Hash(model.MatKhau, out newSalt, out newHash);
                user.Salt = newSalt;
                user.MatKhauBam = newHash;
                user.SoVongLap = PasswordHasher.CurrentIterations;
                db.SaveChanges();
            }

            // Abandon the pre-authentication session, then restore only the user ID in
            // a short-lived encrypted bridge cookie after ASP.NET rotates the session ID.
            BeginFreshSession(user.MaNguoiDung, model.ReturnUrl);
            return RedirectToAction("CompleteLogin");
        }

        [HttpGet]
        public ActionResult CompleteLogin()
        {
            int userId;
            string returnUrl = null;
            var cookie = Request.Cookies[TransitionCookieName];
            FormsAuthenticationTicket ticket = null;
            try
            {
                if (cookie != null) ticket = FormsAuthentication.Decrypt(cookie.Value);
            }
            catch (ArgumentException) { }
            catch (HttpException) { }
            catch (CryptographicException) { }

            if (ticket == null || ticket.Expired || ticket.Expiration < DateTime.Now ||
                !TryReadTransition(ticket.UserData, out returnUrl) || !int.TryParse(ticket.Name, out userId))
            {
                ExpireTransitionCookie();
                return RedirectToAction("Login", new { returnUrl = SafeReturnUrl(returnUrl) });
            }

            var user = db.NguoiDung.SingleOrDefault(x => x.MaNguoiDung == userId && x.HoatDong);
            if (user == null)
            {
                ExpireTransitionCookie();
                return RedirectToAction("Login", new { returnUrl = SafeReturnUrl(returnUrl) });
            }

            string role = db.VaiTro.Where(x => x.MaVaiTro == user.MaVaiTro)
                .Select(x => x.TenVaiTro).SingleOrDefault();
            if (string.IsNullOrWhiteSpace(role))
            {
                ExpireTransitionCookie();
                return new HttpStatusCodeResult(403);
            }

            Session["MaNguoiDung"] = user.MaNguoiDung;
            Session["HoTen"] = user.HoTen;
            Session["VaiTro"] = role;
            ExpireTransitionCookie();
            if (!string.IsNullOrEmpty(returnUrl) && Url.IsLocalUrl(returnUrl)) return Redirect(returnUrl);
            return RedirectToAction("Index", "Bai1");
        }

        [HttpPost, ValidateAntiForgeryToken]
        public ActionResult Logout()
        {
            Session.Clear();
            Session.Abandon();
            ExpireTransitionCookie();
            return RedirectToAction("Login");
        }

        private string SafeReturnUrl(string returnUrl)
        {
            return !string.IsNullOrWhiteSpace(returnUrl) && returnUrl.Length <= 2048 && Url.IsLocalUrl(returnUrl)
                ? returnUrl : null;
        }

        private static bool TryReadTransition(string userData, out string returnUrl)
        {
            returnUrl = null;
            if (string.Equals(userData, TransitionMarker, StringComparison.Ordinal)) return true;
            string prefix = TransitionMarker + "\n";
            if (userData == null || !userData.StartsWith(prefix, StringComparison.Ordinal)) return false;
            returnUrl = userData.Substring(prefix.Length);
            return returnUrl.Length <= 2048;
        }

        private void BeginFreshSession(int userId, string returnUrl)
        {
            Session.Clear();
            Session.Abandon();

            string transitionData = TransitionMarker;
            if (!string.IsNullOrWhiteSpace(returnUrl) && returnUrl.Length <= 2048 && Url.IsLocalUrl(returnUrl))
                transitionData += "\n" + returnUrl;
            var ticket = new FormsAuthenticationTicket(1, userId.ToString(), DateTime.Now,
                DateTime.Now.AddMinutes(2), false, transitionData);
            Response.Cookies.Add(new HttpCookie(TransitionCookieName, FormsAuthentication.Encrypt(ticket))
            {
                HttpOnly = true,
                Secure = true,
                Path = "/",
                SameSite = SameSiteMode.Lax
            });
        }

        private void ExpireTransitionCookie()
        {
            Response.Cookies.Add(new HttpCookie(TransitionCookieName, "")
            {
                HttpOnly = true,
                Secure = true,
                Path = "/",
                SameSite = SameSiteMode.Lax,
                Expires = DateTime.UtcNow.AddDays(-1)
            });
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) db.Dispose();
            base.Dispose(disposing);
        }
    }
}
