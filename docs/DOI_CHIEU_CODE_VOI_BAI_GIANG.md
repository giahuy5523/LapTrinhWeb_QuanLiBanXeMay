# Đối chiếu source với bài giảng đã gửi

## Cập nhật triển khai ngày 06/11/2026

Theo yêu cầu triển khai với tài liệu hiện có, đã áp dụng:

- `Bai1Controller : Controller` trực tiếp như mẫu cô; bỏ lớp controller cơ sở riêng. Kiểm tra Session/quyền, xử lý lỗi và giải phóng context vẫn nằm trong Bai1 để không mất bảo vệ.
- `CheckoutInput` là model chứa property. Bỏ `IValidatableObject`, `yield return` và các attribute kiểm tra dữ liệu; action POST `DatHang` dùng `if` + `ModelState.AddModelError` rồi `ModelState.IsValid`. Giữ `Display` để helper hiện nhãn tiếng Việt.
- Giữ đầy đủ tên/điện thoại, giới hạn độ dài, hình thức nhận, địa chỉ giao tận nơi và xác nhận; bổ sung kiểm thử trực tiếp action với dữ liệu sai.
- Layout gọi `Html.Partial("_MenuBai1")` và `Html.Partial("_GioHangBai1")` theo Tuần 4. Không đổi giao diện tham khảo.
- Chọn chi nhánh dùng `SelectList` + `Html.DropDownList`; form checkout trình bày mỗi phần riêng, có `ValidationMessageFor`.
- Sửa lỗi đọc view doanh thu nhiều ngày bằng `AsNoTracking()`: EF tự suy đoán khóa view chỉ có mã chi nhánh, nên tracking có thể dùng lại dòng ngày khác. Không thay schema hoặc khóa database.

**Phần bổ sung vẫn cần giải thích, chưa tìm thấy trong tài liệu:** giỏ lưu SQL, gọi stored procedure có tham số, TransactionScope/khóa đồng thời, hook kiểm tra phiên/quyền, callback ghi dữ liệu, chống gửi lặp bằng nonce/stamp, xử lý lỗi SQL, AsNoTracking khi đọc view, cấu hình/sinh model EF và CSS/JS phục vụ giao diện VinFast. Đây là các phần giữ tính đúng đắn hoặc thực hiện yêu cầu giao diện/DB đã chốt, không tuyên bố tất cả đều là mẫu cô đã dạy.

Giỏ vẫn lưu SQL vì `usp_DatHang` đọc giỏ ở đó; không chuyển sang Session khi chưa có hợp đồng SQL thay thế. Không thêm chức năng Đăng/Đạt hoặc yêu cầu ngoài thang điểm như duyệt hàng loạt. MVC 5.2.9, EF5 Database First, .NET 4.8, Bai1/_LayoutBai1 được giữ nguyên.

Kiểm chứng: build Release + toàn bộ Razor PASS; 33 kiểm tra tích hợp PASS (giao dịch hoàn tác dữ liệu, bộ đếm identity có thể tăng). 14 kiểm tra HTTP PASS, gồm trang công khai, trang theo vai trò và từ chối POST thiếu anti-forgery token.

**Các mục bên dưới là bản đối chiếu trước sửa ngày 03/11, giữ làm căn cứ; vị trí dòng và những nhận xét về lớp cơ sở/validator/partial đã được cập nhật bằng mục này.**

---


Ngày kiểm tra: 03/11/2026. Phạm vi: phần Gia Huy, `Bai1Controller`, model/view/layout, JavaScript/CSS tự viết và cách kết nối EF của project hiện tại. Đây là báo cáo đọc và đối chiếu, chưa sửa code nghiệp vụ hoặc database. Không đối chiếu từng dòng mã thư viện có sẵn (jQuery, Bootstrap, EF); phân biệt code ứng dụng tự viết, mã model sinh ra và công cụ hỗ trợ.

**Kết luận:** nền MVC và nhiều thao tác cơ bản phù hợp bài giảng, nhưng code hiện tại chưa sát cách viết mẫu của cô. Khác biệt lớn nhất là giỏ SQL thay cho giỏ Session và lớp xử lý giao dịch/phân quyền phức tạp hơn ví dụ. “Chưa tìm thấy trong tài liệu” không có nghĩa cô chưa dạy hoặc không được phép dùng; có thể đang thiếu bài lý thuyết, tuần khác hoặc source mẫu.

## 1. Tài liệu đã đọc

Đã trích chữ từ toàn bộ 78 trang của 9 PDF, xem bản render từng tài liệu và mở riêng những trang có ảnh code mà trích chữ không đọc được. Số trang dưới đây là thứ tự trang PDF, tính từ 1.

| Tài liệu | Trang | Nội dung dùng đối chiếu |
|---|---:|---|
| [_LTweb_Tuan04.pdf](/D:/LapTrinhWeb/_LTweb_Tuan04.pdf) | 5 | Layout, Partial View, `RenderBody`, `Html.Partial`, `Html.Action`, model chứa danh sách. |
| [_LTweb_Tuan05.pdf](/D:/LapTrinhWeb/_LTweb_Tuan05.pdf) | 11 | ADO.NET, kết nối SQL Server, `SqlDataAdapter`, `DataTable`, lớp dữ liệu và Controller/View, hiển thị/lọc. |
| [_LTweb_Tuan06.pdf](/D:/LapTrinhWeb/_LTweb_Tuan06.pdf) | 3 | ADO.NET tiếp, menu lấy từ DB, đăng nhập, tìm kiếm và lịch sử giao dịch. |
| [_LTweb_Tuan08.pdf](/D:/LapTrinhWeb/_LTweb_Tuan08.pdf) | 24 | EF/Database First, wizard Entity Data Model, CRUD, LINQ, form, upload, validation helper, phân trang. |
| [_LTweb_Tuan10.pdf](/D:/LapTrinhWeb/_LTweb_Tuan10.pdf) | 7 | Session đăng nhập, `CartItem`, lớp `GioHang` chứa `List<CartItem>`, thêm/xem giỏ, xác nhận/lưu đơn. |
| [_LTweb_Tuan11_KT2.pdf](/D:/LapTrinhWeb/_LTweb_Tuan11_KT2.pdf) | 6 | Duyệt đơn, báo cáo doanh thu, gom nhóm, lịch sử đơn; cập nhật giỏ qua `FormCollection`. |
| [LTweb_Tuan11.pdf](/D:/LapTrinhWeb/LTweb_Tuan11.pdf) | 6 | Cùng nội dung chữ và các mẫu chức năng với bản Tuần 11 ở trên; hai file không giống nhau về byte/render. Không phải một chương bổ sung về các kỹ thuật nâng cao đang cần tìm. |
| [LTMNM_Chuong1_Lab1.v1.0.pdf](/D:/LapTrinhWeb/LTMNM_Chuong1_Lab1.v1.0.pdf) | 10 | **Môn Lập trình mã nguồn mở, PHP:** cú pháp cơ bản, form, upload, file, Session/Cookie. |
| [LTMNM_Chuong2_Lab2.v1.0.pdf](/D:/LapTrinhWeb/LTMNM_Chuong2_Lab2.v1.0.pdf) | 6 | **PHP:** OOP, kế thừa, abstract/interface, namespace/autoload. Không phải hướng dẫn filter hoặc vòng đời Controller của ASP.NET MVC. |

Hai PDF PHP không được dùng để thay công nghệ ASP.NET MVC 5.2.9, EF 5.0.0 Database First, .NET Framework 4.8 đã chốt.

## 2. Những phần đã có cơ sở trong bài giảng

| Kỹ thuật/chức năng | Căn cứ trong bài | Source hiện tại | Nhận xét |
|---|---|---|---|
| Controller, `ActionResult`, `return View(model)`, `RedirectToAction`, tách GET/POST | Tuần 8 tr.5–8, 12–20 | `Bai1Controller` và các view trong `Views/Bai1` | Cùng nền tảng. Tên `Bai1` và `_LayoutBai1` là yêu cầu riêng của người dùng, không cần đổi thành Home/_Layout chỉ để giống ví dụ. |
| Layout trong Shared, `RenderBody`, `ViewBag.Title`, `@model`, `foreach` | Tuần 4 tr.1–3; Tuần 5 tr.6–7 | `_LayoutBai1.cshtml`, `_ViewStart.cshtml`, các view | Phù hợp. **Partial View được dạy nhưng source Huy chưa tách menu/tóm tắt giỏ thành partial.** |
| Lớp dữ liệu, property, `List<T>`, model chứa danh sách để truyền sang view | Tuần 4 tr.3–5; Tuần 5 tr.4–5; Tuần 10 tr.3–5 | `HomeProduct`, `CartLine`, `CartPage`, `OrderPage`, `RevenuePage` | Không nên kết luận toàn bộ “ViewModel” là ngoài bài: cô đã dùng lớp chứa thông tin và danh sách. Tên gọi/độ phức tạp có khác. |
| LINQ cơ bản: `ToList`, `Where`, `FirstOrDefault`, `SingleOrDefault`, `OrderBy`, tổng bằng `Sum` | Tuần 8 tr.2, 12, 15; Tuần 10 tr.3–4 | Đọc xe, giỏ, đơn, tính tổng | Có cơ sở. Các truy vấn nhiều `join`, projection và callback xử lý transaction hiện tại phức tạp hơn ví dụ. |
| `Html.AntiForgeryToken()`, validation summary/helper, `ModelState.IsValid` | Tuần 8 tr.7, **ảnh code tr.17**, tr.14 và 19 | Các form POST và `CheckoutInput` | Những phần này không được đánh dấu là chưa có. Riêng attribute kiểm tra `ValidateAntiForgeryToken` và validator tùy biến chưa thấy được giảng chi tiết. |
| Nhận dữ liệu bằng tham số model hoặc `FormCollection` | Tuần 8 tr.7, **ảnh code tr.8**, tr.14; Tuần 10 **ảnh code tr.2**; Tuần 11 tr.5 | POST `DatHang(CheckoutInput input)` và các action có tham số | Cô dùng cả hai cách. Không có cơ sở bắt buộc đổi mọi action sang `FormCollection`. |
| EF/Database First từ DB có sẵn | Tuần 8 tr.1–4, gồm ảnh wizard | `QuanLyXeDien.edmx`, context/entity và metadata nhúng | Cùng định hướng. Cách sinh/đóng gói model bằng script của project khác cách làm trực tiếp trong Visual Studio. |
| Số lượng, thành tiền, thêm/sửa/xóa giỏ, lưu đơn và xóa giỏ sau khi đặt | Tuần 10 tr.3–7; Tuần 11 tr.4–5 | `GioHang`, `Them`, `Sua`, `Xoa`, `DatHang` | Chức năng có trong bài; khác nơi lưu giỏ và cách lưu đơn. |
| Quản lý đơn, lịch sử và doanh thu | Tuần 6 tr.3; Tuần 11 tr.1–2 | `DonHang`, `ChiTiet`, `TrangThai`, `DoanhThu` | Không phải chức năng ngoài giáo trình. Tuần 11 chủ yếu nêu yêu cầu, không đưa đầy đủ code thống kê/phân quyền/giao dịch. |

## 3. Khác biệt quan trọng cần thống nhất trước khi chỉnh

### 3.1 Giỏ hàng lưu SQL, còn mẫu của cô lưu Session

- Bài Tuần 10 tr.3–5 tạo `CartItem`, một lớp `GioHang` có `List<CartItem>`, và dùng `Session["gh"]` để lưu/xem giỏ.
- Source hiện tại đọc/ghi bảng `GioHang` và `ChiTietGioHang`: [Bai1Controller.cs](/C:/Users/Lenovo/Documents/GitHub/DeTai_LapTrinhWeb/LapTrinhWeb_QuanLiBanXeMay/Controllers/Bai1Controller.cs:54), các action `Them`, `Sua`, `Xoa` và helper `Mutate`.
- Session hiện chỉ giữ mã tài khoản và thông tin kiểm tra phiên xác nhận, không chứa danh sách giỏ như mẫu.
- Mẫu thêm giỏ không kiểm tra đăng nhập ngay trong action thêm; phần xác nhận đặt hàng dùng thông tin khách đăng nhập. Source hiện yêu cầu tài khoản khách hợp lệ ngay khi mở giỏ. Vì module tài khoản của Đạt chưa ghép, giỏ thật sẽ trả 401 khi chưa có phiên.

Đây là **khác kiến trúc**, không chỉ là đổi tên biến. Không tự chuyển giỏ sang Session trong lần kiểm tra này vì `usp_DatHang` hiện đọc giỏ từ SQL. Cần xác định theo mẫu Session hay giữ hợp đồng SQL của nhóm trước khi sửa.

### 3.2 Bài Tuần 8 có trộn ví dụ của EF và LINQ to SQL

Tuần 8 tr.1–4 giới thiệu EF, Database First và wizard **ADO.NET Entity Data Model**. Nhưng các ví dụ tr.5, 7–8, 14, 17, 19–20 có `DataContext`, `InsertOnSubmit`, `DeleteOnSubmit`, `SubmitChanges` của LINQ to SQL. Tr.2 cũng liệt kê `SubmitChanges() / SaveChanges()` cùng nhau.

Project đang dùng **EF 5 DbContext**, nên giỏ dùng `DbSet.Add/Remove` và `SaveChanges`. Không chép `InsertOnSubmit` hoặc `SubmitChanges` vào EF5 chỉ vì chúng xuất hiện trong mẫu. Cần thêm source mẫu hoặc bài EF5 mà cô dùng để xác nhận API nào được yêu cầu. Vẫn giữ Database First và DB hiện có.

### 3.3 Ghi đơn qua stored procedure khác ví dụ CRUD trực tiếp

Các action tại [Bai1Controller.cs](/C:/Users/Lenovo/Documents/GitHub/DeTai_LapTrinhWeb/LapTrinhWeb_QuanLiBanXeMay/Controllers/Bai1Controller.cs:182) gọi `usp_DatHang`, `usp_DoiTrangThaiDon`, `usp_ThanhToanMoPhong`, `usp_GhiXeBanGiao` bằng API SQL của EF và tham số SQL. Tuần 8 minh họa thao tác entity rồi lưu; Tuần 10–11 mô tả lưu đơn nhưng chưa thấy hướng dẫn các thủ tục này.

Tuy nhiên file SQL nhóm đã chốt có role `WebQuanLyXeDien` **cấm ghi trực tiếp** tồn kho, đơn, chi tiết đơn, thanh toán, lịch sử và xe bàn giao; các thủ tục chịu trách nhiệm nghiệp vụ. Không đổi sang thêm/xóa entity trực tiếp cho các bảng này chỉ để làm code giống bài mẫu. Chưa sửa database, quyền hoặc thủ tục.

## 4. Danh sách kỹ thuật chưa tìm thấy hướng dẫn tương ứng trong 9 file

Đã kết hợp tìm trong chữ và xem ảnh code; đây là danh sách theo kỹ thuật, không phải yêu cầu mọi tên biến/hàm của đồ án phải có nguyên văn trong PDF.

| Kỹ thuật hiện có | Vị trí | Cần tài liệu nào để đối chiếu tiếp |
|---|---|---|
| Controller cơ sở `GiaHuyController`, `OnActionExecuting`, `ActionExecutingContext`, kiểm tra quyền chung | `Infrastructure/GiaHuyController.cs:9`, `Bai1Controller.cs:14` | ASP.NET MVC action filter, vòng đời controller, Session và phân quyền. PHP Lab 2 có abstract/kế thừa nhưng chưa giải thích cơ chế MVC này. |
| `Action<T>`/`Action` truyền khối xử lý vào `Mutate` và `TryWrite` | `Bai1Controller.cs:147`, `GiaHuyController.cs:34` | C# delegate/callback. Lambda trong LINQ đã có trong bài; lambda dùng làm callback xử lý giao dịch là trường hợp khác. |
| `TransactionScope`, mức cô lập `Serializable`, khóa `UPDLOCK/HOLDLOCK` | `Bai1Controller.cs:151–153` | Transaction ADO.NET/EF, transaction SQL Server, xử lý đồng thời. |
| `Database.SqlQuery`, `ExecuteSqlCommand`, `SqlParameter`, gọi stored procedure từ EF | `Bai1Controller.cs:153`, `182`, `225`, `236`, `249` | EF5 stored procedure/function import hoặc ADO.NET command có tham số. Tuần 5–6 có ADO cơ bản, chưa thấy phần này. |
| DataAnnotations (`Required`, `StringLength`, `RegularExpression`) và `IValidatableObject`, `ValidationContext`, `yield return` | `Models/GiaHuyViewModels.cs:43` | Validation server/client trong MVC và C# iterator. `ModelState.IsValid` đã có, không đồng nghĩa mọi kiểu validator đã được giảng. |
| Nonce bằng `Guid.NewGuid`, `CheckoutStamp`, chặn gửi lại đơn và trang xác nhận cũ | `Bai1Controller.cs:160–191` | Xử lý gửi form lặp, kiểm tra phiên/giá khi checkout. Đây là phần bổ sung của implementation hiện tại. |
| `TempData`, xử lý `SqlException`, `GetBaseException`, `TraceError`, `OnException`, `Dispose` tùy biến | `Infrastructure/GiaHuyController.cs:34–55` và thông báo trong layout | MVC TempData, xử lý ngoại lệ, logging, quản lý vòng đời context. |
| `ValidateAntiForgeryToken` ở action và đổi lỗi token thành HTTP 400 | Các POST và `GiaHuyController.OnException` | MVC anti-forgery/filter. **Token trong view đã có ở Tuần 8**, phần này là bổ sung phía kiểm tra/xử lý lỗi. |
| Chuỗi LINQ nhiều bảng, `AsQueryable`, `Skip/Take`, `ThenByDescending` | `Bai1Controller.Page`, `Index`, `DonHang` | LINQ nâng cao và phân trang. Tuần 8 tr.11 có ví dụ `PagedList`; không thể kết luận khái niệm phân trang chưa có. |
| Context/entity do script sinh, CSDL/SSDL/MSL nhúng, tắt initializer/lazy loading/proxy, chặn Code First | `Models/QuanLyXeDien.Context.cs:3–7`, `tools/Prepare-GiaHuy.ps1`, project file | EF5 Database First/EDMX và mẫu context cô dùng. Phần entity sinh tự động cần phân biệt với code nghiệp vụ tự viết. |
| `configSource` tách file kết nối; phiên bản CSS/JS bằng timestamp file | `Web.config`, `ConnectionStrings.example.config`, `_LayoutBai1.cshtml:5,28` | Cấu hình ASP.NET/deployment/cache. Bài ADO có connection string và Web.config, chưa thấy hai cách tổ chức này. |
| Quy đổi UTC+7, `DateTime.SpecifyKind`, ISO date, `CultureInfo` | Controller và view ngày/giá | Xử lý ngày/giờ, định dạng và culture trong C#. Định dạng giá/ngày cơ bản đã có ở Tuần 8 tr.15 và Tuần 10 tr.2. |
| DOM JS: `querySelector`, event listener, closure/IIFE, `closest`, `classList`, timer, `matchMedia`, `scrollTo`, `padStart` | `Scripts/Bai1.js` | JavaScript/DOM, responsive menu, slider/carousel. Tuần 8 tr.13 có ví dụ gọi TinyMCE, chưa đủ căn cứ cho các kỹ thuật DOM này. |
| CSS Grid/Flex, CSS variables, `@font-face`, `aspect-ratio`, scroll snap, `:has`, media query, reduced motion, ARIA | `Content/Bai1.css`, layout và trang chủ | HTML/CSS/Bootstrap/responsive/accessibility. Hai Lab PHP cũng chưa có phần dạy chi tiết này. |
| Harness C#, HTTP smoke test, PowerShell sinh model/chạy test | Thư mục `tools` | Kiểm thử hoặc công cụ phát triển. Đây là công cụ hỗ trợ, không phải chức năng khách phải thao tác trên web. |

Những kỹ thuật bổ sung không tự động là lỗi. Một số phục vụ hợp đồng SQL hoặc giữ tính đúng đắn của đơn hàng. Nếu không có tài liệu tương ứng, có thể đơn giản hóa cách tổ chức/diễn đạt mà vẫn giữ các kiểm tra cần thiết.

## 5. Những chỗ nên chỉnh để gần cách viết mẫu hơn

Các mục dưới đây là hướng chỉnh sau khi thống nhất phần tài liệu còn thiếu, chưa áp dụng trong lần kiểm tra này.

1. **Trình bày code:** mỗi câu lệnh/khối trên dòng riêng, dấu ngoặc và khoảng trắng như mẫu, dùng biến cục bộ rõ nghĩa. Hiện một số view, CSS và context bị nén nhiều nội dung trên một dòng, khó đọc và trình bày.
2. **Phần dùng chung của view:** tách menu/tóm tắt giỏ thành Partial View theo Tuần 4 tr.2–3. Giữ giao diện VinFast và `_LayoutBai1` đã yêu cầu; không đổi giao diện thành mẫu bán sách.
3. **Dropdown:** cân nhắc `ViewBag` + `SelectList` và `Html.DropDownList` theo Tuần 8 tr.12–13 thay cho nhiều đoạn tự dựng `select/option`. Cả hai vẫn là MVC; đây là sự tương đồng cách viết.
4. **Validation:** nếu chưa học DataAnnotations/custom validator, chuyển phần diễn đạt về kiểm tra `if` và `ModelState` ngay trong action theo mẫu, nhưng vẫn kiểm tra đầy đủ trên server. Không chỉ dựa vào `required` của HTML.
5. **Luồng điều khiển:** giảm callback `Action<T>` và các helper tổng quát nếu cô yêu cầu code action trực tiếp, dễ theo dõi. Chỉ thay tổ chức, không bỏ bước kiểm tra quyền/giá/tồn hoặc đảm bảo giao dịch.
6. **EF:** ưu tiên cấu trúc model/context do Visual Studio sinh như bài, nếu có source EF5 xác nhận. Không chuyển sang Code First, LINQ to SQL, EF6 hoặc tạo lại database.
7. **Giỏ Session:** cần quyết định riêng vì không phải thay đổi trình bày. Không tạo thêm một class tên `GioHang` trùng với entity `GioHang` hiện có mà chưa sắp xếp lại model và hợp đồng SQL.

Tiền hiện dùng `decimal` theo schema SQL, trong khi mẫu `CartItem` dùng `double`. Không cần đổi kiểu tiền sang `double` để giống tên/kiểu trong ví dụ.

## 6. Chức năng trong bài nhưng implementation chưa làm giống mẫu

Đây là đối chiếu bài thực hành, **không tự nâng chúng thành yêu cầu mới của thang điểm đồ án**.

| Bài giảng | Hiện trạng |
|---|---|
| Tuần 11 tr.5: nút Delete All để xóa hết giỏ | Hiện chỉ có xóa từng dòng, chưa có nút/action xóa toàn bộ giỏ. |
| Tuần 11 tr.1–2: check nhiều hóa đơn và “Giao hàng ngay”; mở chi tiết ngay trên dòng | Hiện cập nhật từng đơn trong trang chi tiết, không có duyệt hàng loạt hoặc xổ chi tiết tại bảng. |
| Tuần 11 tr.2: doanh thu theo ngày/khoảng ngày/tháng | Có khoảng ngày và bảng theo ngày/chi nhánh. Có thể chọn khoảng ngày của một tháng nhưng chưa có chế độ gom doanh thu theo tháng riêng. |
| Tuần 11 tr.2: gom nhóm đơn theo mã đơn/sản phẩm/loại | Có lọc mã đơn/trạng thái; chưa có giao diện gom nhóm theo sản phẩm hoặc loại. |
| Tuần 4 tr.2–3: menu/tóm tắt giỏ dùng Partial View | Có layout dùng chung nhưng chưa tách hai phần này thành partial. |

Đăng nhập/CRUD xe/tìm kiếm/CRUD loại/khuyến mãi vẫn thuộc phần các bạn khác theo phân công; báo cáo này không triển khai thay họ.

## 7. Tài liệu nên gửi tiếp, theo mức ưu tiên

1. **Source project mẫu hoặc bài EF5 Database First của cô**, nhất là cách cô tạo context, thêm/sửa/xóa và lưu đơn. Đây là phần cần nhất để giải quyết sự trộn EF/LINQ to SQL trong Tuần 8.
2. **Bài/slide về giỏ Session và lưu đơn hoàn chỉnh**, nếu có bản code sau khi cô chữa bài Tuần 10–11.
3. **Bài C#/LINQ và MVC validation/phân quyền:** delegate, DataAnnotations, filter, TempData, xử lý lỗi; hoặc các tuần 1–3, 7, 9 nếu lớp có tài liệu.
4. **Bài SQL transaction/stored procedure và gọi từ C#**, nếu đã học trong môn này hoặc môn nền được phép dùng.
5. **Bài HTML/CSS/Bootstrap/JavaScript** của môn Lập trình Web để chốt mức frontend được yêu cầu.

Không cần gửi thêm một bản Tuần 11 cùng nội dung. Nếu cô không có các tài liệu nâng cao trên, chỉ cần xác nhận tình hình học thực tế; những phần đó sẽ được xem là phần implementation bổ sung cần giải thích hoặc đơn giản hóa, không coi là kiến thức đã được chứng minh trong bài giảng.
