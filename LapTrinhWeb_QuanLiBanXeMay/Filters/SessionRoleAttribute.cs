using System;
using System.Linq;
using System.Web;
using System.Web.Mvc;
using System.Web.Routing;
using LapTrinhWeb_QuanLiBanXeMay.Models;

namespace LapTrinhWeb_QuanLiBanXeMay.Filters
{
    public sealed class SessionRoleAttribute : AuthorizeAttribute
    {
        private readonly string[] allowedRoles;

        public SessionRoleAttribute(params string[] roles)
        {
            allowedRoles = roles ?? new string[0];
        }

        protected override bool AuthorizeCore(HttpContextBase httpContext)
        {
            var session = httpContext.Session;
            int userId;
            if (session == null || !int.TryParse(Convert.ToString(session["MaNguoiDung"]), out userId))
                return false;

            using (var db = new QuanLyXeDienEntities())
            {
                string currentRole = (from user in db.NguoiDung
                                      join role in db.VaiTro on user.MaVaiTro equals role.MaVaiTro
                                      where user.MaNguoiDung == userId && user.HoatDong
                                      select role.TenVaiTro).SingleOrDefault();

                if (string.IsNullOrEmpty(currentRole))
                {
                    session.Clear();
                    session.Abandon();
                    return false;
                }

                session["VaiTro"] = currentRole;
                foreach (string allowedRole in allowedRoles)
                    if (string.Equals(currentRole, allowedRole, StringComparison.OrdinalIgnoreCase))
                        return true;
            }

            return false;
        }

        protected override void HandleUnauthorizedRequest(AuthorizationContext filterContext)
        {
            var session = filterContext.HttpContext.Session;
            if (session == null || session["MaNguoiDung"] == null)
            {
                filterContext.Result = new RedirectToRouteResult(
                    "AuthAccount",
                    new RouteValueDictionary
                    {
                        { "controller", "Account" },
                        { "action", "Login" },
                        { "area", "" },
                        { "returnUrl", filterContext.HttpContext.Request.RawUrl }
                    });
                return;
            }

            filterContext.Result = new HttpStatusCodeResult(403, "Bạn không có quyền truy cập.");
        }
    }
}
