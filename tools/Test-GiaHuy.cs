using System;
using System.Collections;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Linq;
using System.Reflection;
using System.Transactions;
using System.Web;
using System.Web.Mvc;
using System.Web.Routing;
using LapTrinhWeb_QuanLiBanXeMay.Models;
using LapTrinhWeb_QuanLiBanXeMay.Controllers;

class TestGiaHuy
{
    static int passed;
    static void Check(bool ok, string name) { if (!ok) throw new Exception("FAIL: " + name); Console.WriteLine("PASS: " + name); passed++; }
    static DateTime UtcToVietnam(DateTime value) {
        return TimeZoneInfo.ConvertTimeFromUtc(DateTime.SpecifyKind(value, DateTimeKind.Utc),
            TimeZoneInfo.FindSystemTimeZoneById("SE Asia Standard Time"));
    }
    class Session : HttpSessionStateBase {
        readonly Dictionary<string,object> values = new Dictionary<string,object>();
        public override object this[string key] { get { return values.ContainsKey(key) ? values[key] : null; } set { values[key]=value; } }
        public override void Remove(string key) { values.Remove(key); }
    }
    class Context : HttpContextBase {
        readonly Session session; public Context(Session s) { session=s; }
        public override HttpSessionStateBase Session { get { return session; } }
    }
    static T Open<T>(int? id, Session session = null, string action = "DonHang") where T : Controller,new() {
        session=session??new Session(); session["MaNguoiDung"]=id;
        var controller=new T(); controller.ControllerContext=new ControllerContext(new Context(session),new RouteData(),controller);
        var method=typeof(T).GetMethods(BindingFlags.Instance|BindingFlags.Public).Where(x=>x.Name==action).OrderByDescending(x=>x.GetParameters().Length).First();
        var filter=new ActionExecutingContext(controller.ControllerContext,new ReflectedActionDescriptor(method,action,new ReflectedControllerDescriptor(typeof(T))),new Dictionary<string,object>());
        typeof(T).GetMethod("OnActionExecuting",BindingFlags.Instance|BindingFlags.NonPublic).Invoke(controller,new object[]{filter});
        if (filter.Result != null) controller.ViewData["Denied"]=filter.Result;
        return controller;
    }
    static void Main(string[] args) {
        if (args.Length != 2 || !System.Text.RegularExpressions.Regex.IsMatch(args[0], @"\AQuanLyXeDien_TeamQA_[A-Za-z0-9_]+\z") || args[1] != "LAPTOP-V8O0L1BT")
            throw new InvalidOperationException("The verified TeamQA database and SQL Server are required.");
        using(var db=new QuanLyXeDienEntities()) {
            var actualIdentity = db.Database.SqlQuery<string>("SELECT CONVERT(nvarchar(128), SERVERPROPERTY('ServerName')) + N'|' + DB_NAME() + N'|' + CONVERT(nvarchar(128), (SELECT value FROM sys.extended_properties WHERE class=0 AND name=N'QuanLyXeDienSchemaVersion'))").Single();
            var expectedIdentity = args[1] + "|" + args[0] + "|QA04";
            if (!String.Equals(actualIdentity, expectedIdentity, StringComparison.Ordinal))
            {
                Console.Error.WriteLine("EF connected to a different server, catalog, or schema marker than the approved QA target.");
                Environment.ExitCode = 1;
                return;
            }
            Console.WriteLine("PASS standalone EF server/catalog/marker: " + actualIdentity);
            Check(typeof(System.Data.Entity.DbContext).Assembly.GetName().Version.ToString()=="5.0.0.0","Entity Framework 5.0.0 loaded");
            Check(db.Xe.Any() && db.DonHang.Any() && db.ChiNhanh.Any(x=>x.HoatDong) && db.v_TonKhoKhaDung.Any(),"QA catalog vehicle, order, active branch, and inventory fixtures readable via EDMX");
            decimal revenueBeforeTests = db.v_DoanhThuNgay.AsNoTracking().ToList().Sum(x=>x.DoanhThuXe??0);
            int customer=(from n in db.NguoiDung join v in db.VaiTro on n.MaVaiTro equals v.MaVaiTro where v.TenVaiTro=="KhachHang" && n.HoatDong select n.MaNguoiDung).First();
            int admin=(from n in db.NguoiDung join v in db.VaiTro on n.MaVaiTro equals v.MaVaiTro where v.TenVaiTro=="QuanTriVien" && n.HoatDong select n.MaNguoiDung).First();
            var employee=(from n in db.NguoiDung join v in db.VaiTro on n.MaVaiTro equals v.MaVaiTro where v.TenVaiTro=="NhanVien" && n.HoatDong select n).First();
            using (var promotionTx = new TransactionScope(TransactionScopeOption.Required,
                new TransactionOptions { IsolationLevel = System.Transactions.IsolationLevel.Serializable }))
            {
                var activePromotion = db.KhuyenMai.First(x => x.HoatDong);
                var activeStart = UtcToVietnam(activePromotion.BatDau);
                var activeEnd = UtcToVietnam(activePromotion.KetThuc);
                var overlapping = new AdminPromotionForm {
                    MaXe=activePromotion.MaXe, TenKhuyenMai="QA overlap validation",
                    KieuGiam="PhanTram", GiaTri="5", BatDau=activeStart.AddMinutes(1),
                    KetThuc=activeEnd.AddMinutes(-1), HoatDong=true
                };
                using (var c=Open<KhuyenMaiController>(admin,null,"Create"))
                {
                    var result=c.Create(overlapping) as ViewResult;
                    Check(result!=null && c.ModelState.ContainsKey("KetThuc") &&
                        c.ModelState["KetThuc"].Errors.Any(e=>e.ErrorMessage.Contains("trùng khoảng thời gian")) &&
                        result.Model is AdminPromotionForm && ((AdminPromotionForm)result.Model).TenKhuyenMai==overlapping.TenKhuyenMai,
                        "Promotion create overlap returns field validation and preserves submitted values");
                }
                var invalidPeriod = new AdminPromotionForm {
                    MaXe=activePromotion.MaXe, TenKhuyenMai="QA invalid period",
                    KieuGiam="PhanTram", GiaTri="5", BatDau=activeEnd,
                    KetThuc=activeStart, HoatDong=true
                };
                using (var c=Open<KhuyenMaiController>(admin,null,"Create"))
                {
                    var result=c.Create(invalidPeriod) as ViewResult;
                    Check(result!=null && c.ModelState.ContainsKey("KetThuc") &&
                        c.ModelState["KetThuc"].Errors.Any(e=>e.ErrorMessage.Contains("phải sau")),
                        "Invalid promotion time order is rejected before persistence");
                }
                var adjacent = new AdminPromotionForm {
                    MaXe=activePromotion.MaXe, TenKhuyenMai="QA adjacent validation",
                    KieuGiam="PhanTram", GiaTri="5", BatDau=activeEnd,
                    KetThuc=activeEnd.AddDays(1), HoatDong=true
                };
                int createdId;
                using (var c=Open<KhuyenMaiController>(admin,null,"Create"))
                {
                    Check(c.Create(adjacent) is RedirectToRouteResult,"Valid adjacent promotion create succeeds");
                    createdId=db.KhuyenMai.OrderByDescending(x=>x.MaKhuyenMai).Select(x=>x.MaKhuyenMai).First();
                }
                var edited = new AdminPromotionForm {
                    MaXe=activePromotion.MaXe, TenKhuyenMai="QA valid edit",
                    KieuGiam="PhanTram", GiaTri="6", BatDau=activeEnd.AddDays(1),
                    KetThuc=activeEnd.AddDays(2), HoatDong=true
                };
                using (var c=Open<KhuyenMaiController>(admin,null,"Edit"))
                    Check(c.Edit(createdId,edited) is RedirectToRouteResult,"Valid non-overlapping promotion edit succeeds");
                edited.BatDau=activeStart.AddMinutes(1);
                edited.KetThuc=activeEnd.AddMinutes(-1);
                edited.TenKhuyenMai="QA overlap edit";
                using (var c=Open<KhuyenMaiController>(admin,null,"Edit"))
                {
                    var result=c.Edit(createdId,edited) as ViewResult;
                    Check(result!=null && c.ModelState.ContainsKey("KetThuc") &&
                        c.ModelState["KetThuc"].Errors.Any(e=>e.ErrorMessage.Contains("trùng khoảng thời gian")) &&
                        ((AdminPromotionForm)result.Model).TenKhuyenMai==edited.TenKhuyenMai,
                        "Promotion edit overlap returns validation and preserves submitted values");
                }
                // Intentionally not Complete(): the QA promotion create/edit is rolled back.
            }
            int? otherEmployee=(from n in db.NguoiDung join v in db.VaiTro on n.MaVaiTro equals v.MaVaiTro where v.TenVaiTro=="NhanVien" && n.HoatDong && n.MaChiNhanh.HasValue && n.MaChiNhanh!=employee.MaChiNhanh select (int?)n.MaNguoiDung).FirstOrDefault();
            using(var c=Open<Bai1Controller>(null)) {
                var login = c.ViewData["Denied"] as RedirectToRouteResult;
                Check(login != null && login.RouteName == "AuthAccount" && (string)login.RouteValues["action"] == "Login","Anonymous cart redirected to account login");
            }
            using(var c=Open<Bai1Controller>(admin, null, "GioHang")) Check(((HttpStatusCodeResult)c.ViewData["Denied"]).StatusCode==403,"Admin cannot shop as customer");
            using(var c=Open<Bai1Controller>(admin, null, "XoaTatCa")) Check(((HttpStatusCodeResult)c.ViewData["Denied"]).StatusCode==403,"Admin cannot clear a customer cart");
            using(var c=Open<Bai1Controller>(customer)) Check(((HttpStatusCodeResult)c.DoanhThu(null,null,null)).StatusCode==403,"Customer revenue forbidden");
            using(var c=Open<Bai1Controller>(admin)) {
                var revenue=(RevenuePage)((ViewResult)c.DoanhThu(new DateTime(2000,1,1),new DateTime(2001,1,1),null)).Model;
                Check(revenue.Rows.Count==0,"Empty revenue range");
                var rows=db.v_DoanhThuNgay.AsNoTracking().ToList();
                decimal completedRevenue = db.Database.SqlQuery<decimal?>("SELECT SUM(d.TienHang) FROM dbo.DonHang d WHERE d.TrangThai='HoanTat' AND EXISTS(SELECT 1 FROM dbo.ThanhToan t WHERE t.MaDonHang=d.MaDonHang AND t.TrangThai='ThanhCong')").Single() ?? 0m;
                Check(rows.Sum(x=>x.DoanhThuXe??0)==completedRevenue,"Revenue view matches completed and successfully paid QA orders");
            }
            using(var c=Open<Bai1Controller>(employee.MaNguoiDung)) {
                var p=(RevenuePage)((ViewResult)c.DoanhThu(null,null,employee.MaChiNhanh==1?2:1,true)).Model;
                Check(p.TheoThang && p.MaChiNhanh==employee.MaChiNhanh && p.Rows.All(x=>x.MaChiNhanh==employee.MaChiNhanh),"Monthly revenue is scoped to the employee branch");
            }
            using(var c=Open<Bai1Controller>(employee.MaNguoiDung)) {
                var foreign=db.DonHang.FirstOrDefault(x=>x.MaChiNhanh!=employee.MaChiNhanh);
                var other=foreign ?? new DonHang { MaChiNhanh=employee.MaChiNhanh==1?2:1, MaKhachHang=customer };
                bool allowed=(bool)c.GetType().GetMethod("CanRead",BindingFlags.Instance|BindingFlags.NonPublic).Invoke(c,new object[]{other});
                Check(!allowed && (foreign==null || c.ChiTiet(foreign.MaDonHang) is HttpNotFoundResult),"Employee cannot read other branch order");
            }
            using(var c=Open<Bai1Controller>(customer)) {
                var page=(CartPage)((ViewResult)c.GioHang()).Model;
                Check(page.Choices.Any() && page.Choices.All(x=>x.GiaBan>=0),"Cart prices and color choices from database");
                var choice=page.Choices.First();
                c.GioHang(choice.MaXe,choice.MaBienThe);
                Check((int?)c.ViewBag.SelectedBienThe==choice.MaBienThe,"Homepage color selection is preserved in cart");
                var home=(List<HomeProduct>)((ViewResult)c.Index()).Model;
                Check(home.Count>0 && home.Count<=4 && home.All(x=>x.Colors.Any() && db.v_GiaXeHienTai.Any(p=>p.MaXe==x.MaXe && p.GiaBan==x.GiaBan)),"Homepage cards use database prices and actual variants");
                foreach(int qty in new[]{0,int.MaxValue}) {
                    bool rejected=false;
                    try { c.GetType().GetMethod("CheckStock",BindingFlags.Instance|BindingFlags.NonPublic).Invoke(c,new object[]{page.MaChiNhanh.Value,choice.MaBienThe,qty}); }
                    catch(TargetInvocationException ex) { rejected=ex.InnerException is InvalidOperationException; }
                    Check(rejected,"Reject invalid quantity: "+qty);
                }
            }
            int beforeOrders=db.DonHang.Count(); int beforeLines=db.ChiTietGioHang.Count();
            using(var tx=new TransactionScope(TransactionScopeOption.Required,new TransactionOptions{IsolationLevel=System.Transactions.IsolationLevel.Serializable})) {
                // Every mutation remains inside this transaction; dispose without Complete rolls it back.
                int branch = employee.MaChiNhanh.Value;
                db.Database.ExecuteSqlCommand("DELETE c FROM dbo.ChiTietGioHang c JOIN dbo.GioHang g ON g.MaGioHang=c.MaGioHang WHERE g.MaNguoiDung=@id",new SqlParameter("@id",customer));
                var session=new Session();
                using(var c=Open<Bai1Controller>(customer,session)) c.ChiNhanh(branch);
                CartPage cart;
                using(var c=Open<Bai1Controller>(customer,session)) cart=(CartPage)((ViewResult)c.GioHang()).Model;
                int variant=cart.Choices.First(x=>x.KhaDung>=3).MaBienThe;
                int initialHeld=db.TonKho.Where(x=>x.MaChiNhanh==branch && x.MaBienThe==variant).Select(x=>x.SoLuongGiu).Single();
                int initialStock=db.TonKho.Where(x=>x.MaChiNhanh==branch && x.MaBienThe==variant).Select(x=>x.SoLuongTon).Single();
                using(var c=Open<Bai1Controller>(customer,session)) { c.Them(variant,1,branch); Check(!c.TempData.ContainsKey("Error"),"Add to persisted cart"); }
                using(var c=Open<Bai1Controller>(customer,session)) c.Them(variant,1,branch);
                using(var c=Open<Bai1Controller>(customer,session)) { cart=(CartPage)((ViewResult)c.GioHang()).Model; Check(cart.Lines.Single().SoLuong==2 && cart.Lines.Single().MaBienThe==variant,"Merge same color and preserve variant"); }
                using(var c=Open<Bai1Controller>(customer,session)) c.Sua(variant,1);
                using(var c=Open<Bai1Controller>(customer,session)) { c.Xoa(variant); Check(!((CartPage)((ViewResult)c.GioHang()).Model).Lines.Any(),"Remove cart line"); }
                int otherVariant=cart.Choices.First(x=>x.MaBienThe!=variant && x.KhaDung>0).MaBienThe;
                using(var c=Open<Bai1Controller>(customer,session)) c.Them(variant,1,branch);
                using(var c=Open<Bai1Controller>(customer,session)) c.Them(otherVariant,1,branch);
                int cartId=db.GioHang.Where(x=>x.MaNguoiDung==customer).Select(x=>x.MaGioHang).Single();
                int foreignLines=db.ChiTietGioHang.Count(x=>x.MaGioHang!=cartId);
                Check(db.ChiTietGioHang.Count(x=>x.MaGioHang==cartId)==2,"Two different variants added before clearing");
                using(var c=Open<Bai1Controller>(customer,session)) c.XoaTatCa();
                using(var c=Open<Bai1Controller>(customer,session)) c.XoaTatCa();
                using(var c=Open<Bai1Controller>(customer,session)) {
                    cart=(CartPage)((ViewResult)c.GioHang()).Model;
                    Check(cart.MaChiNhanh==branch && !cart.Lines.Any() &&
                        db.ChiTietGioHang.Count(x=>x.MaGioHang!=cartId)==foreignLines,"Clear is repeatable, preserves the branch and affects only the current cart");
                }
                using(var c=Open<Bai1Controller>(customer,session)) c.Them(variant,1,branch);
                CheckoutInput input;
                using(var c=Open<Bai1Controller>(customer,session)) input=(CheckoutInput)((ViewResult)c.DatHang()).Model;
                input.DienThoai="0901234567"; input.XacNhan=true; input.HinhThucNhan="TaiCuaHang";
                // Validation phải chạy ngay trong action, kể cả khi gọi không qua model binder.
                int ordersBeforeInvalid = db.DonHang.Count();
                using (var c = Open<Bai1Controller>(customer, session))
                {
                    var invalid = new CheckoutInput { Nonce=input.Nonce, TenNguoiNhan=" ", DienThoai="abc", HinhThucNhan="GiaoTanNoi", XacNhan=false };
                    Check(c.DatHang(invalid) is ViewResult &&
                        c.ModelState.ContainsKey("TenNguoiNhan") && c.ModelState.ContainsKey("DienThoai") &&
                        c.ModelState.ContainsKey("DiaChi") && c.ModelState.ContainsKey("XacNhan"),
                        "Invalid recipient, phone, delivery address and confirmation rejected in action");
                }
                using (var c = Open<Bai1Controller>(customer, session))
                {
                    var invalid = new CheckoutInput { Nonce=input.Nonce, TenNguoiNhan=new string('x',101), DienThoai="0901234567", HinhThucNhan="Other", DiaChi=new string('x',301), GhiChu=new string('x',501), XacNhan=true };
                    Check(c.DatHang(invalid) is ViewResult &&
                        c.ModelState.ContainsKey("TenNguoiNhan") && c.ModelState.ContainsKey("HinhThucNhan") &&
                        c.ModelState.ContainsKey("DiaChi") && c.ModelState.ContainsKey("GhiChu"),
                        "Length limits and unknown receipt method rejected");
                }
                Check(db.DonHang.Count()==ordersBeforeInvalid && db.ChiTietGioHang.Any(x=>x.MaBienThe==variant),
                    "Invalid checkout neither creates order nor clears cart");
                int order;
                using(var c=Open<Bai1Controller>(customer,session)) { var result=(RedirectToRouteResult)c.DatHang(input); Check(result.RouteValues.ContainsKey("id"),"Checkout saves order through procedure"); order=Convert.ToInt32(result.RouteValues["id"]); }
                using(var c=Open<Bai1Controller>(customer,session)) Check(c.DatHang(input) is ViewResult && !c.ModelState.IsValid,"Repeated checkout nonce rejected");
                using(var fresh=new QuanLyXeDienEntities()) {
                    var o=fresh.DonHang.Single(x=>x.MaDonHang==order);
                    Check(o.PhiGiaoHang==0 && o.TrangThai=="ChoXacNhan" && fresh.ChiTietDonHang.Count(x=>x.MaDonHang==order)==1,"Snapshot, pickup fee, and initial state persisted");
                    Check(fresh.TonKho.Single(x=>x.MaChiNhanh==branch && x.MaBienThe==variant).SoLuongGiu==initialHeld+1,"Checkout reserves stock once");
                }
                using (var c = Open<Bai1Controller>(customer, null, "ThanhToan"))
                {
                    var result = c.ThanhToan(order) as HttpStatusCodeResult;
                    Check(result != null && result.StatusCode == 403, "Customer cannot pay their own order");
                }
                if (otherEmployee.HasValue)
                {
                    using (var c = Open<Bai1Controller>(otherEmployee.Value, null, "ThanhToan"))
                        Check(c.ThanhToan(order) is HttpNotFoundResult, "Employee cannot pay an order from another branch");
                }
                else Console.WriteLine("NOT RUN: no QA employee fixture exists at another branch for cross-branch payment denial.");
                Check(db.ThanhToan.Where(x => x.MaDonHang == order).Select(x => x.TrangThai).Single() == "ChuaThanhToan",
                    "Rejected payment requests leave the order unpaid");
                using (var c = Open<Bai1Controller>(employee.MaNguoiDung, null, "ThanhToan"))
                {
                    c.ThanhToan(order);
                    Check(c.TempData.ContainsKey("Success"), "Employee can pay an order from their branch");
                }
                var paidAt = db.ThanhToan.Where(x => x.MaDonHang == order && x.TrangThai == "ThanhCong")
                    .Select(x => x.NgayThanhToan).Single();
                Check(paidAt.HasValue, "Employee payment is persisted");
                using(var c=Open<Bai1Controller>(employee.MaNguoiDung, null, "ThanhToan")) {
                    c.ThanhToan(order);
                    Check(c.TempData.ContainsKey("Error") && !c.TempData.ContainsKey("Success"),"Already paid order cannot report a new payment");
                }
                Check(db.ThanhToan.Any(x => x.MaDonHang == order && x.TrangThai == "ThanhCong" && x.NgayThanhToan == paidAt),
                    "Repeated payment preserves the original payment timestamp");
                using(var c=Open<Bai1Controller>(customer)) c.TrangThai(order,"DaHuy","Khach doi y");
                using(var fresh=new QuanLyXeDienEntities()) {
                    Check(fresh.DonHang.Single(x=>x.MaDonHang==order).TrangThai=="DaHuy" && fresh.ThanhToan.Single(x=>x.MaDonHang==order).TrangThai=="DaHoanTien","Cancel pending paid order refunds simulated payment");
                    Check(fresh.TonKho.Single(x=>x.MaChiNhanh==branch && x.MaBienThe==variant).SoLuongGiu==initialHeld,"Cancellation releases reserved stock");
                }
                using(var c=Open<Bai1Controller>(customer,session)) c.Them(variant,1,branch);
                using(var c=Open<Bai1Controller>(customer,session)) input=(CheckoutInput)((ViewResult)c.DatHang()).Model;
                input.DienThoai="0901234567"; input.XacNhan=true; input.HinhThucNhan="GiaoTanNoi"; input.DiaChi="Dia chi kiem thu";
                using(var c=Open<Bai1Controller>(customer,session)) order=Convert.ToInt32(((RedirectToRouteResult)c.DatHang(input)).RouteValues["id"]);
                using(var c=Open<Bai1Controller>(admin)) c.TrangThai(order,"DaXacNhan",null);
                using(var c=Open<Bai1Controller>(customer)) { c.TrangThai(order,"DaHuy","test"); Check(c.TempData.ContainsKey("Error"),"Customer cannot cancel confirmed order"); }
                using(var c=Open<Bai1Controller>(admin)) c.TrangThai(order,"DangGiao",null);
                using (var c = Open<Bai1Controller>(admin, null, "ThanhToan"))
                {
                    c.ThanhToan(order);
                    Check(c.TempData.ContainsKey("Success"), "Administrator can confirm an eligible payment");
                }
                int detail=db.ChiTietDonHang.Where(x=>x.MaDonHang==order).Select(x=>x.MaChiTietDon).Single();
                using(var c=Open<Bai1Controller>(admin)) c.BanGiao(order,detail,1,"TEST"+Guid.NewGuid().ToString("N"),null);
                using(var c=Open<Bai1Controller>(admin)) { c.XacNhanBanGiao(order); Check(!c.TempData.ContainsKey("Error"),"Prepared delivery is confirmed"); }
                using(var c=Open<Bai1Controller>(admin)) { c.TrangThai(order,"HoanTat",null); Check(!c.TempData.ContainsKey("Error"),"Paid delivery order with frame completes"); }
                using(var fresh=new QuanLyXeDienEntities()) {
                    var o=fresh.DonHang.Single(x=>x.MaDonHang==order);
                    Check(o.TrangThai=="HoanTat" && o.PhiGiaoHang==fresh.ChiNhanh.Single(x=>x.MaChiNhanh==branch).PhiGiaoHang,"Delivery fee comes from branch");
                    Check(fresh.v_DoanhThuNgay.AsNoTracking().ToList().Sum(x=>x.DoanhThuXe??0)==revenueBeforeTests+o.TienHang,"Revenue increases only by this completed test order's vehicle amount");
                    var stock=fresh.TonKho.Single(x=>x.MaChiNhanh==branch && x.MaBienThe==variant);
                    Check(stock.SoLuongTon==initialStock-1 && stock.SoLuongGiu==initialHeld,"Completion decrements stock and releases reservation exactly once");
                }
                using(var c=Open<Bai1Controller>(admin)) {
                    var today=DateTime.UtcNow.AddHours(7).Date;
                    var from=today.AddYears(-2);
                    var daily=(RevenuePage)((ViewResult)c.DoanhThu(from,today,null)).Model;
                    var monthly=(RevenuePage)((ViewResult)c.DoanhThu(from,today,null,true)).Model;
                    var groups=daily.Rows.GroupBy(x=>new { x.MaChiNhanh, x.Ky.Year, x.Ky.Month }).ToList();
                    Check(groups.Any() && monthly.Rows.Count==groups.Count && groups.All(g=>monthly.Rows.Any(x=>
                        x.MaChiNhanh==g.Key.MaChiNhanh && x.Ky==new DateTime(g.Key.Year,g.Key.Month,1) &&
                        x.SoDon==g.Sum(r=>r.SoDon) && x.DoanhThuXe==g.Sum(r=>r.DoanhThuXe) &&
                        x.PhiGiaoHang==g.Sum(r=>r.PhiGiaoHang) && x.TongThu==g.Sum(r=>r.TongThu))),
                        "Monthly revenue matches daily counts and amounts per calendar month and branch");
                }
            }
            Check(db.DonHang.Count()==beforeOrders && db.ChiTietGioHang.Count()==beforeLines,"All test rows rolled back");
        }
        Check(OrderRules.Next(new DonHang{TrangThai="HoanTat"},true).Length==0,"Completed order is terminal");
        var ruleLine = new ChiTietDonHang { MaChiTietDon = 1, SoLuong = 1 };
        var rulePayment = new ThanhToan { TrangThai = "ThanhCong" };
        var ruleVehicle = new HandoverVehicle { MaChiTietDon = 1, TrangThai = "ChuanBi" };
        Check(!OrderRules.CanComplete(rulePayment, new[] { ruleLine }, new[] { ruleVehicle }),
            "Prepared vehicle alone cannot complete an order");
        ruleVehicle.TrangThai = "DaBanGiao";
        Check(OrderRules.CanComplete(rulePayment, new[] { ruleLine }, new[] { ruleVehicle }),
            "Paid order can complete after all vehicles are handed over");
        var pickupOrder = new DonHang { TrangThai = "DaXacNhan", HinhThucNhan = "TaiCuaHang" };
        Check(!OrderRules.Next(pickupOrder, true, false).Contains("HoanTat") &&
            OrderRules.Next(pickupOrder, true, true).Contains("HoanTat"),
            "Completion state is hidden until payment and handover requirements pass");
        Console.WriteLine("TOTAL: "+passed+" PASS. Transaction rolled back (SQL identity counters may advance).");
    }
}

