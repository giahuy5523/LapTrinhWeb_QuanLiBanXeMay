# Nhánh làm việc chung

`master` là nhánh tích hợp chung. Bản hợp nhất chức năng Gia Huy, Đăng và Đạt đang được chuẩn bị trên `gia-huy`. Khi clone để chạy bản tích hợp, dùng [hướng dẫn bàn giao](GIA_HUY_BAN_GIAO.md) sau khi các thay đổi tương ứng đã có trên remote.

Lịch sử giữ commit Gia Huy `285a791` và commit hợp nhất `4610d3b`. Bản EF6 Code First trong `team-source/master-4610d3b` là source đối chiếu lịch sử nằm ngoài web project. Bản đang chạy dùng MVC 5.2.9, EF5 Database First và .NET Framework 4.8. Tài khoản, danh sách xe và quản trị danh mục đã được ghép vào web project hiện tại.

Giữ `ConnectionStrings.config`, ảnh upload, backup và dữ liệu QA ở máy hoặc môi trường triển khai tương ứng. Xem [hướng dẫn SQL](HUONG_DAN_SQL.md) để chọn đúng catalog và tách quyền khởi tạo khỏi quyền runtime.
