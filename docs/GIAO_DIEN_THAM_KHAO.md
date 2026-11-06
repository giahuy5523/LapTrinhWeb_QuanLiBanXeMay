# Giao diện theo VinFast Giải Pháp Việt

Ngày đối chiếu: 03/11/2026. Trang mẫu: https://vinfastgiaiphapviet.vn/ và trang giỏ hàng của cùng website. Người dùng đã cho phép chỉnh cả layout, header/footer, menu và trang chủ chung trong chat này; phạm vi backend tài khoản/xe/khuyến mãi của Đăng và Đạt không được mở rộng.

## Source đã chỉnh

- `Bai1Controller` tiếp tục là controller chính; `_LayoutBai1.cshtml` là layout mặc định. MVC 5.2.9, EF 5.0.0 Database First và .NET Framework 4.8 được giữ nguyên.
- Header trắng 65px, logo, menu hai cấp, nút Live, các icon; banner 1920×819 với nút chuyển và hai chỉ báo. Banner tự chuyển khi không có hover/focus, tôn trọng reduced motion.
- Danh mục bốn dòng xe: bốn cột trên desktop, trượt ngang trên mobile bằng vuốt hoặc nút mũi tên.
- Bốn thẻ FELIZ NEO, MOTIO, EVO LITE NEO, EVO NEO; giá gốc/giá bán/mức giảm và biến thể đọc từ database. Ảnh màu thu nhỏ dẫn tới giỏ và giữ đúng mã biến thể đã chọn.
- Thứ tự khu nội dung, font Be Vietnam Pro, bảng màu trắng/vàng/đỏ, khu tin tức, dải tiện ích vàng, footer xanh `#0089cf`, nút liên hệ nổi được đối chiếu với trang mẫu.
- Các trang giỏ/đặt/đơn/doanh thu dùng chung nhận diện mới; toàn bộ kiểm tra phiên, vai trò, tồn kho và thủ tục SQL được giữ.
- CSS/JS có mã phiên bản theo thời điểm sửa file để tránh trình duyệt giữ giao diện cũ sau khi triển khai.

## Dữ liệu và liên kết

Không sao chép các con số thương mại vào dữ liệu của nhóm. Giá và tồn đọc từ QuanLyXeDien; bộ đếm dùng thời điểm kết thúc khuyến mãi đang hiệu lực trong DB, không dùng bộ đếm hằng ngày của website tham khảo. Vì vậy thời gian/giá/tồn có thể khác trang gốc sau này.

Database hiện chưa phân loại đủ bốn dòng xe như trang mẫu nên dưới danh mục dùng chữ “Khám phá sản phẩm”; các mục dẫn xuống khu sản phẩm. Chưa làm chức năng lọc loại thay Đăng. Liên kết giới thiệu/dịch vụ/tuyển dụng/hệ thống cửa hàng/chính sách/tin tức/mạng xã hội mở nguồn tham khảo trong tab mới. Newsletter dẫn tới nguồn để đăng ký, không tạo form thu email giả hoặc backend newsletter ngoài phạm vi.

Tìm kiếm/tài khoản/chi tiết xe vẫn chờ module của Đạt. Icon tìm kiếm hiện dẫn tới khu sản phẩm; icon tài khoản mở danh sách đơn (kiểm tra phiên). Không thêm đường vòng đăng nhập trong website chính.

Không tuyên bố giống từng pixel 100%: nội dung phụ, dữ liệu thật và những điểm tích hợp kể trên còn khác. Các ảnh trong `screenshots` là bản chạy local thực tế để đối chiếu, không phải mockup.

## Nguồn tài nguyên

40 file ảnh/font trong `Content/Reference` được lưu từ các URL công khai đã quan sát trên trang mẫu: `https://bizweb.dktcdn.net/100/576/562/themes/1026798/assets/`, các đường dẫn ảnh sản phẩm `thumb/grande` và `thumb/thumb`, ảnh bài viết `thumb/large` của cùng shop. Tên file logo, slider, danh mục, icon và font giữ theo nguồn; bốn ảnh xe chính dùng tên rút gọn trong code. Những ảnh có tên `felizneo-*`, `motio-*`, `evoliteneo-*`, `evoneo-*` là thumbnail màu, ánh xạ với ba biến thể hiện có của từng xe trong DB demo. Nếu nhóm thay biến thể, cần cập nhật ánh xạ ảnh tương ứng.

Không nhập script tracking, Facebook iframe, mã giỏ Sapo hoặc thư viện theme của website nguồn. CSS và JS của project phục vụ các tương tác local, không gửi thông tin khách tới website nguồn.

## Kiểm chứng

- Build Release và biên dịch Razor: PASS.
- 31 kiểm tra integration: PASS; gồm giữ màu từ trang chủ, giá từ DB, giỏ/đặt/hủy/hoàn tất đơn, tồn kho, doanh thu, giới hạn quyền. Dữ liệu thử được rollback.
- 14 kiểm tra HTTP: PASS, gồm trang chủ và các trang theo ba vai trò, 401/403 và POST thiếu anti-forgery trả 400.
- Đã kiểm tra trực tiếp trên Chrome ở viewport CSS 390px và 1440px; kiểm tra không tràn ngang, menu mobile, danh mục trượt, nút đổi banner và bộ đếm.
- Ảnh xem trước: `screenshots/bai1-mobile.png`, `screenshots/bai1-desktop.png`.

Khi Visual Studio còn giữ các tab cũ có dấu `*`, không lưu đè lên bản source mới. Mở lại solution và tải lại file từ ổ đĩa trước khi chạy.

