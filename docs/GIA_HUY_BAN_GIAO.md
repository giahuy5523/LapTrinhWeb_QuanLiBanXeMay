# Bàn giao phần Gia Huy

Phạm vi theo `D:\Phan_cong_Quan_ly_ban_xe_may.docx` và ảnh thang điểm: giỏ hàng 1,00; đặt/hủy đơn 0,50; quản lý đơn 0,50; doanh thu 0,50. Hạn nộp 21/11/2026. Đây là phần chức năng để nhóm đối chiếu tiêu chí, không bảo đảm điểm chấm.

## Công nghệ và database

- ASP.NET MVC **5.2.9**, **.NET Framework 4.8**, NuGet **EntityFramework 5.0.0** (`lib/net45`, assembly 5.0.0.0).
- Database First được sinh từ schema **QuanLyXeDien đang chạy**, SQL Server mặc định `.`. Không chạy lại file SQL khởi tạo; không migration, không `CreateDatabase`, không `EnsureCreated`.
- `Models/QuanLyXeDien.edmx` lưu model; CSDL/SSDL/MSL được nhúng vào DLL. `QuanLyXeDien.Context.cs` gồm DbContext và entity tương ứng. Initializer đã tắt, `OnModelCreating` chặn chạy nhầm Code First.
- Có 25 bảng và 3 view trong model. Tool sinh model báo view không có khóa (suy ra khóa, chỉ đọc); quan hệ composite `FK_Anh_BienThe` bị loại vì dùng alternate key. Scalar `AnhXe.MaBienThe` vẫn giữ. Module Huy không sửa ảnh, không dùng quan hệ này. Không thay đổi constraint database.

## Chạy source

1. Mở project bằng Visual Studio có workload ASP.NET, .NET Framework 4.8 targeting pack; restore NuGet theo `packages.config`.
2. Copy `ConnectionStrings.example.config` thành `ConnectionStrings.config` trong thư mục web nếu chưa có. File local bị Git ignore, có trong project để publish khi tồn tại. Ví dụ dùng Windows Authentication tới `.`; sửa server hoặc thông tin đăng nhập trong file local theo máy. Không đưa mật khẩu lên Git.
3. Build project và chạy IIS Express. Source hiện chưa có module đăng nhập của Đạt nên các đường dẫn Huy trả **401** nếu chưa có session hợp lệ. Đây là điểm tích hợp cần Đạt nối trước khi demo trọn luồng.
4. Windows identity hiện tại chỉ dùng để phát triển. Khi triển khai, dùng SQL user riêng thuộc `WebQuanLyXeDien` theo `HUONG_DAN_SQL.md`, không dùng sa/sysadmin/db_owner cho web.

Đường dẫn: `/Bai1/Index` (trang mặc định), `/Bai1/GioHang`, `/Bai1/DatHang`, `/Bai1/DonHang`, `/Bai1/ChiTiet/{id}`, `/Bai1/DoanhThu`.

Các chức năng Huy nằm trong `Bai1Controller`, view tại `Views/Bai1`. Layout mặc định là `_LayoutBai1.cshtml` qua `Views/_ViewStart.cshtml`. Trang `/Bai1/Index` mở được khi chưa đăng nhập; các action giao dịch vẫn kiểm tra phiên và quyền. Theo yêu cầu bổ sung, đã chỉnh layout/menu/trang chủ chung theo website tham khảo; không triển khai CRUD loại/khuyến mãi của Đăng hoặc tài khoản/chi tiết/CRUD xe của Đạt.

## Hợp đồng tích hợp

**Đạt**: sau khi xác minh đăng nhập, lưu `Session["MaNguoiDung"] = maNguoiDung;`. Khi đăng xuất, xóa/abandon session; đổi session id khi đăng nhập. Không nhận mã người dùng trực tiếp từ request để tạo phiên. Base controller Huy luôn đọc lại tài khoản đang hoạt động và vai trò từ database; không tin vai trò từ form/session. Giữ cơ chế đăng nhập này ở module Đạt; source Huy không có đăng nhập demo hoặc đường vòng chọn user.

**Nút mua ở chi tiết xe**: POST `/Bai1/Them`, gồm anti-forgery token, `maBienThe`, `soLuong`, `maChiNhanh`. Mã biến thể gắn xe với màu. Không gửi giá hay mã khách từ trình duyệt. Chọn mua trực tiếp trong trang giỏ đã có sẵn để thử module Huy độc lập sau khi có phiên.

**Quyền**: khách chỉ xem đơn của mình, mua hàng và hủy khi chờ xác nhận; nhân viên chỉ quản lý đơn/doanh thu chi nhánh của mình; quản trị viên xem mọi chi nhánh. Không cho nhân viên/admin mua dưới danh nghĩa khách. Request chi tiết không thuộc quyền trả 404; doanh thu sai vai trò trả 403.

## Quy tắc giao dịch

- Giỏ được lưu SQL: chọn chi nhánh, xe/màu, gộp biến thể trùng, sửa số lượng, xóa. Giỏ chỉ có một chi nhánh; muốn đổi phải làm rỗng giỏ. Giá lấy `v_GiaXeHienTai`, tồn khả dụng lấy `v_TonKhoKhaDung`. Không giữ tồn khi chỉ thêm giỏ.
- Ghi giỏ trong transaction serializable; khóa khách theo thứ tự tương thích `usp_DatHang` để tránh tạo hai giỏ hoặc mất cập nhật đồng thời. Máy chủ chặn số lượng <=0, vượt tồn, xe/màu/loại/chi nhánh ngừng hoạt động.
- Xác nhận có tên, điện thoại, radio nhận tại cửa hàng/giao tận nơi, địa chỉ, ghi chú, checkbox đồng ý và tổng tiền/phí giao tương ứng. Kiểm tra server; nonce trong session chặn gửi lại và dấu giỏ/giá chặn dùng trang xác nhận cũ sau khi giá/giỏ thay đổi.
- Lưu đơn gọi **usp_DatHang**, lấy mã đơn trả về. Database quyết định giá cuối cùng, khuyến mãi, phí giao, giữ tồn, snapshot chi tiết, lịch sử và xóa chi tiết giỏ trong cùng transaction. Không dùng `SaveChanges` để ghi đơn hoặc tồn kho.
- Đổi trạng thái/hủy dùng **usp_DoiTrangThaiDon**, lý do bắt buộc khi hủy; database giải phóng tồn giữ và hoàn tiền mô phỏng nếu cần. Không cho hủy khi đã có xe bàn giao.
- Thanh toán dùng **usp_ThanhToanMoPhong**, chỉ minh họa, không thu tiền thật. Ghi số khung/số máy dùng **usp_GhiXeBanGiao**. Hai phần hỗ trợ này cần thiết để hoàn tất đơn theo luật database; không triển khai module bảo hành.
- Luồng nhận cửa hàng: chờ xác nhận → đã xác nhận → hoàn tất. Giao tận nơi: chờ xác nhận → đã xác nhận → đang giao → hoàn tất. Hoàn tất cần thanh toán thành công và đủ số khung theo số lượng.
- Doanh thu đọc **v_DoanhThuNgay**, chỉ đơn hoàn tất và thanh toán thành công; ngày UTC+7, lọc ngày đầu/cuối bao gồm, lọc chi nhánh. Tách doanh thu xe, phí giao và tổng thu. Không tính đơn hủy/đang xử lý.

## Kiểm tra và demo

Build cả C# và Razor:

```powershell
& 'C:\Program Files\Microsoft Visual Studio\18\Community\MSBuild\Current\Bin\MSBuild.exe' .\LapTrinhWeb_QuanLiBanXeMay\LapTrinhWeb_QuanLiBanXeMay.csproj /t:Build /p:Configuration=Release /p:MvcBuildViews=true /v:minimal /nologo /nr:false
```

Chạy kiểm thử integration trên **database demo**, đóng các phiên đang sửa dữ liệu trước khi chạy:

```powershell
.\tools\Test-GiaHuy.ps1
```

Kiểm tra HTTP riêng bằng `tools/Test-GiaHuyHttp.ps1`: chạy IIS Express trên cổng 49942 với bản sao trong `obj`, tạo phiên mẫu chỉ trong bản sao đó, kiểm tra trang cho ba vai trò và token chống giả mạo rồi dừng/dọn host thử. Không chạy đồng thời hai phiên kiểm thử HTTP trên cùng cổng.

Kết quả kiểm chứng ngày **03/11/2026**: build Release kèm biên dịch toàn bộ Razor PASS; validation CSDL/SSDL/MSL không lỗi/cảnh báo; **31 kiểm tra integration PASS**, **14 kiểm tra HTTP PASS**. Dữ liệu giao dịch thử đã rollback, vẫn giữ 18 xe/4 đơn và doanh thu xe demo 81.720.000 đ. Đã đối chiếu giao diện bằng Chrome desktop/mobile; chưa kiểm tra tải đồng thời hoặc luồng đăng nhập thật của Đạt. Chi tiết bản giao diện mới xem `GIAO_DIEN_THAM_KHAO.md`.

Harness dùng EF5 và gọi controller thật với phiên kiểm thử trong bộ nhớ, không thêm endpoint đăng nhập vào web. Mọi bản ghi thử trong transaction bị rollback; SQL identity vẫn có thể tăng sau rollback. Kiểm thử yêu cầu bộ demo gốc 18 xe, 4 đơn, doanh thu xe 81.720.000 đ; nếu nhóm đã sửa dữ liệu thì cập nhật kỳ vọng tương ứng. Không chạy lại file khởi tạo để đưa database về demo.

Kịch bản trình bày phần Huy sau khi nối tài khoản: khách chọn chi nhánh → thêm xe/màu → gộp/sửa/xóa → xác nhận nhận xe → đặt → xem đơn; hủy một đơn chờ xác nhận để kiểm tra tồn giữ; tạo đơn khác → nhân viên xác nhận → thanh toán mô phỏng → nhập từng số khung → chuyển trạng thái hợp lệ đến hoàn tất → lọc doanh thu đúng ngày/chi nhánh. Đối chiếu lịch sử, tiền xe và phí giao.

Model không tự cập nhật khi database đổi. Sau khi nhóm thống nhất schema mới, cập nhật EDMX bằng designer, rồi chạy `tools/Prepare-GiaHuy.ps1 -FromEdmx` để đồng bộ ba metadata resource và entity; build và chạy lại kiểm thử. Script không kết nối hoặc sửa database. Không chạy `Generate Database from Model`.

## Việc còn phụ thuộc nhóm trước 21/11/2026

- Đạt nối đăng nhập/session, nút mua từ chi tiết xe và kiểm tra chéo phân quyền.
- Đăng ghép liên kết vào layout/menu khách và giao diện quản trị chung; kiểm tra chung cách hiển thị giá khuyến mãi.
- Huy kiểm tra trọn luồng sau khi hai module ghép, chụp minh chứng và viết phần báo cáo chức năng. Chưa tuyên bố hoàn thành tiêu chí của Đăng/Đạt hoặc demo toàn website khi các module đó chưa có.

Không commit/push/merge tự động; thay đổi sẵn có trong solution được giữ nguyên.


## Cập nhật 06/11/2026: cách viết theo bài giảng

Bai1 kế thừa thẳng Controller; validation đặt hàng dùng if + ModelState thay IValidatableObject, menu/giỏ dùng Partial View, chọn chi nhánh dùng SelectList/DropDownList. Form checkout tách dòng rõ ràng. Giữ kho giỏ SQL và stored procedure hiện có; không tạo lại DB. Báo cáo còn thiếu tài liệu ở `DOI_CHIEU_CODE_VOI_BAI_GIANG.md`.

Đã sửa đọc view doanh thu bằng AsNoTracking để tránh EF gộp nhầm các ngày cùng chi nhánh theo khóa view được suy đoán. Build Release và Razor PASS; 33 kiểm tra tích hợp PASS, dữ liệu thử đã rollback (identity có thể tăng).
14 kiểm tra HTTP PASS sau bản sửa cuối: trang chủ, giỏ, đơn/chi tiết, doanh thu theo vai trò và chặn POST thiếu anti-forgery token. Chưa kiểm tra lại bằng mắt giao diện desktop/mobile ở lần chỉnh này; HTML menu/biểu tượng giỏ được giữ nguyên khi tách partial.
