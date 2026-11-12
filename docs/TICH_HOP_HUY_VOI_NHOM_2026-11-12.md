# Bàn giao tích hợp chức năng Huy với module Đăng và Đạt (12/11/2026)

## Phạm vi hiện tại

Bản chạy chính đang dùng `Bai1Controller`, `_LayoutBai1.cshtml`, EF5 Database First và CSDL `QuanLyXeDien`. Source danh mục/khuyến mãi chưa tích hợp nằm trong `team-source/master-4610d3b`; chưa có module tài khoản, chi tiết xe, CRUD xe trong web root. **Không nhận là đã hoàn thành luồng toàn nhóm khi chưa có các module này.**

## 1. Hợp đồng đăng nhập / phân quyền với Đạt

- Sau đăng nhập thành công, lưu **mã số nguyên** `NguoiDung.MaNguoiDung` vào `Session["MaNguoiDung"]` ở server. Không lưu `TenDangNhap`/email thay mã và không lấy mã người dùng từ query string/form của khách.
- Khi đăng xuất, xóa `Session["MaNguoiDung"]` và các session checkout (`CheckoutNonce`, `CheckoutStamp`); xử lý phiên riêng của module tài khoản nếu có.
- User cần thuộc bảng `NguoiDung`, `HoatDong=true`, và vai trò liên kết trong `VaiTro` có tên đúng: `KhachHang`, `NhanVien`, `QuanTriVien`. Nhân viên phải có `MaChiNhanh` hợp lệ.
- `Bai1Controller.OnActionExecuting` hiện trả HTTP 401 khi thiếu/không hợp lệ session đối với giỏ, đơn, doanh thu; không có trang đăng nhập để chuyển đến. Khi Đạt tạo route login, cần thống nhất đường dẫn và `returnUrl` rồi mới chỉnh chỗ chuyển hướng; không tự bịa tên `AccountController`.
- Kiểm tra quyền tại Controller: khách chỉ xem đơn của mình; nhân viên chỉ xem đơn/doanh thu chi nhánh được gán; quản trị xem được tất cả. Không dựa vào việc ẩn nút ở giao diện để kiểm tra quyền.

## 2. Hợp đồng trang chi tiết/nút mua của Đạt

- Nút mua dẫn đến `/Bai1/GioHang?maXe={MaXe}&maBienThe={MaBienThe}` để chọn sẵn biến thể; link GET chỉ mở giỏ, **không tạo hoặc ghi thêm hàng**.
- Để thêm thật vào giỏ, gửi form POST tới `/Bai1/Them` với `maBienThe`, `soLuong` (số nguyên dương) và `maChiNhanh` (chi nhánh đang chọn), kèm `@Html.AntiForgeryToken()`.
- `MaXe` và `MaBienThe` phải lấy từ cùng database `QuanLyXeDien`, không phải ID từ code EF6 Code First trong `team-source`. Biến thể phải còn bán và có tồn kho tại chi nhánh.
- Giá gửi từ trình duyệt không được tin dùng; giá hiển thị lấy `v_GiaXeHienTai`, giá đặt hàng cuối cùng do `usp_DatHang` tính lại và lưu snapshot.
- Mẫu ở trang chủ hiện link sản phẩm sang giỏ. Khi Đạt hoàn thành chi tiết xe, cần sửa link sản phẩm sang **action chi tiết thật** do Đạt cung cấp; không đặt tên route khi chưa có code.

## 3. Hợp đồng layout/menu với Đăng

- `Views/Shared/_LayoutBai1.cshtml` đang dùng `@Html.Partial("_MenuBai1")` và `@Html.Partial("_GioHangBai1")`. Có thể tái sử dụng partial tóm tắt giỏ, nhưng cần thống nhất một layout khách hàng duy nhất.
- Giữ liên kết sau khi ghép: `Bai1/GioHang`, `Bai1/DatHang`, `Bai1/DonHang`, `Bai1/DoanhThu`. `DoanhThu` chỉ nhân viên/quản trị được truy cập.
- Menu loại xe cần liên kết tới action lọc loại xe thực tế của Đăng; hiện submenu 4 dòng xe cùng trỏ `#danh-muc` nên chưa đáp ứng lọc.
- Thay tên/logo, thông tin công ty và các liên kết điều hướng ra website tham khảo trước khi demo, theo thương hiệu nhóm thống nhất.
- Mã sản phẩm/giá khuyến mãi, nút mua và liên kết chi tiết phải dựa trên EF5 Database First, không ghép trực tiếp `DbXeMay` EF6 Code First.

## 4. Luồng test bắt buộc sau khi hai bạn đẩy module

1. Chưa đăng nhập: truy cập giỏ, đặt hàng, đơn, doanh thu phải bị chặn đúng; tài khoản đăng nhập vào đúng module và về được trang trước (nếu nhóm thống nhất returnUrl).
2. Khách đăng nhập: xem chi tiết xe → chọn màu/số lượng → giỏ → sửa/xóa → xác nhận; đơn ghi đúng khách, biến thể, chi nhánh và giá.
3. Khách A không xem/sửa được đơn khách B; khách không xem doanh thu. Nhân viên chi nhánh A không xem đơn/doanh thu chi nhánh B.
4. Tạo đơn → nhân viên xác nhận → thanh toán mô phỏng → ghi xe bàn giao → hoàn tất → thống kê doanh thu tăng đúng; hủy đơn khác không tăng doanh thu.
5. Kiểm tra các form POST có anti-forgery token, dữ liệu không hợp lệ, không đủ tồn kho, giỏ rỗng và nhấn đặt hàng lặp.
6. Kiểm tra UI desktop/mobile và chụp minh chứng Word. Đối chiếu thang điểm cho menu 2 cấp, hover, radio, checkbox.

## 5. Trạng thái

- **Đã có ở Huy**: view/action giỏ hàng, đặt hàng, danh sách/chi tiết đơn, trạng thái và doanh thu trong `Bai1Controller`; form checkout có radio, checkbox.
- **Chưa tích hợp được**: route đăng nhập Đạt, route chi tiết/CRUD xe Đạt, layout và catalog chung Đăng.
- **Chưa kiểm thử trong thay đổi này**: build IIS/SQL, HTTP full flow, ảnh minh chứng, báo cáo cuối. Những kết quả test ghi trong tài liệu bàn giao ngày 06/11 là kết quả lịch sử, không phải xác nhận hiện tại.

Không sửa schema SQL hoặc hợp nhất code của đồng đội khi module còn thiếu. Sau khi code mới được push lên `master`, đọc lại route/action thật rồi triển khai các điểm nối, build Razor và test bằng database thử.
