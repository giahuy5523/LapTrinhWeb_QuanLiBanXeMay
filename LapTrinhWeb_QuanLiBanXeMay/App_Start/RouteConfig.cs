using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.Mvc;
using System.Web.Routing;

namespace LapTrinhWeb_QuanLiBanXeMay
{
    public class RouteConfig
    {
        public static void RegisterRoutes(RouteCollection routes)
        {
            routes.IgnoreRoute("{resource}.axd/{*pathInfo}");

            routes.MapRoute(
                name: "VehicleSlug",
                url: "Xe/{slug}",
                defaults: new { controller = "Bai1", action = "ChiTietXe" },
                constraints: new { slug = @"(?i)^(?!index$)[^/]+$" },
                namespaces: new[] { "LapTrinhWeb_QuanLiBanXeMay.Controllers" }
            );

            // Auth is a controller namespace folder, not an MVC Area.
            routes.MapRoute(
                name: "AuthAccount",
                url: "Auth/Account/{action}",
                defaults: new { controller = "Account", action = "Login" },
                namespaces: new[] { "LapTrinhWeb_QuanLiBanXeMay.Controllers.Auth" }
            );

            routes.MapRoute(
                name: "Default",
                url: "{controller}/{action}/{id}",
                defaults: new { controller = "Bai1", action = "Index", id = UrlParameter.Optional }
            );
        }
    }
}
