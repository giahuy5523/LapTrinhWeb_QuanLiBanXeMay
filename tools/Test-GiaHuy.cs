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
        var filter=new ActionExecutingContext(controller.ControllerContext,new ReflectedActionDescriptor(typeof(T).GetMethod(action),action,new ReflectedControllerDescriptor(typeof(T))),new Dictionary<string,object>());
        typeof(T).GetMethod("OnActionExecuting",BindingFlags.Instance|BindingFlags.NonPublic).Invoke(controller,new object[]{filter});
        if (filter.Result != null) controller.ViewData["Denied"]=filter.Result;
        return controller;
    }
    static void Main() {
        using(var db=new QuanLyXeDienEntities()) {
            Check(typeof(System.Data.Entity.DbContext).Assembly.GetName().Version.ToString()=="5.0.0.0","Entity Framework 5.0.0 loaded");
            Check(db.Xe.Count()==18 && db.DonHang.Count()==4,"Existing demo database readable via EDMX");
            int customer=(from n in db.NguoiDung join v in db.VaiTro on n.MaVaiTro equals v.MaVaiTro where v.TenVaiTro=="KhachHang" && n.HoatDong select n.MaNguoiDung).First();
            int admin=(from n in db.NguoiDung join v in db.VaiTro on n.MaVaiTro equals v.MaVaiTro where v.TenVaiTro=="QuanTriVien" && n.HoatDong select n.MaNguoiDung).First();
            var employee=(from n in db.NguoiDung join v in db.VaiTro on n.MaVaiTro equals v.MaVaiTro where v.TenVaiTro=="NhanVien" && n.HoatDong select n).First();
            using(var c=Open<Bai1Controller>(null)) Check(((HttpStatusCodeResult)c.ViewData["Denied"]).StatusCode==401,"Anonymous cart rejected");
            using(var c=Open<Bai1Controller>(admin, null, "GioHang")) Check(((HttpStatusCodeResult)c.ViewData["Denied"]).StatusCode==403,"Admin cannot shop as customer");
            using(var c=Open<Bai1Controller>(customer)) Check(((HttpStatusCodeResult)c.DoanhThu(null,null,null)).StatusCode==403,"Customer revenue forbidden");
            using(var c=Open<Bai1Controller>(admin)) {
                var revenue=(RevenuePage)((ViewResult)c.DoanhThu(new DateTime(2000,1,1),new DateTime(2001,1,1),null)).Model;
                Check(revenue.Rows.Count==0,"Empty revenue range");
                var rows=db.v_DoanhThuNgay.AsNoTracking().ToList();
                Check(rows.Sum(x=>x.DoanhThuXe??0)==81720000m,"Demo revenue excludes canceled and incomplete orders");
            }
            using(var c=Open<Bai1Controller>(employee.MaNguoiDung)) {
                var p=(RevenuePage)((ViewResult)c.DoanhThu(null,null,employee.MaChiNhanh==1?2:1)).Model;
                Check(p.MaChiNhanh==employee.MaChiNhanh,"Employee branch filter cannot be forged");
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
                Check(home.Count==4 && home.All(x=>x.Colors.Any() && db.v_GiaXeHienTai.Any(p=>p.MaXe==x.MaXe && p.GiaBan==x.GiaBan)),"Homepage cards use database prices and actual variants");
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
                int branch=db.ChiNhanh.Where(x=>x.HoatDong).Select(x=>x.MaChiNhanh).First();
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
                using(var c=Open<Bai1Controller>(customer)) c.ThanhToan(order);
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
                using(var c=Open<Bai1Controller>(admin)) c.ThanhToan(order);
                int detail=db.ChiTietDonHang.Where(x=>x.MaDonHang==order).Select(x=>x.MaChiTietDon).Single();
                using(var c=Open<Bai1Controller>(admin)) c.BanGiao(order,detail,1,"TEST"+Guid.NewGuid().ToString("N"),null);
                using(var c=Open<Bai1Controller>(admin)) { c.TrangThai(order,"HoanTat",null); Check(!c.TempData.ContainsKey("Error"),"Paid delivery order with frame completes"); }
                using(var fresh=new QuanLyXeDienEntities()) {
                    var o=fresh.DonHang.Single(x=>x.MaDonHang==order);
                    Check(o.TrangThai=="HoanTat" && o.PhiGiaoHang==fresh.ChiNhanh.Single(x=>x.MaChiNhanh==branch).PhiGiaoHang,"Delivery fee comes from branch");
                    Check(fresh.v_DoanhThuNgay.AsNoTracking().ToList().Sum(x=>x.DoanhThuXe??0)==81720000m+o.TienHang,"Revenue increases only by completed vehicle revenue");
                    var stock=fresh.TonKho.Single(x=>x.MaChiNhanh==branch && x.MaBienThe==variant);
                    Check(stock.SoLuongTon==initialStock-1 && stock.SoLuongGiu==initialHeld,"Completion decrements stock and releases reservation exactly once");
                }
            }
            Check(db.DonHang.Count()==beforeOrders && db.ChiTietGioHang.Count()==beforeLines,"All test rows rolled back");
        }
        Check(OrderRules.Next(new DonHang{TrangThai="HoanTat"},true).Length==0,"Completed order is terminal");
        Console.WriteLine("TOTAL: "+passed+" PASS. Transaction rolled back (SQL identity counters may advance).");
    }
}

