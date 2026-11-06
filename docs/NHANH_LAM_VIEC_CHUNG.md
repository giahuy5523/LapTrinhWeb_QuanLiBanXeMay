# Nhánh làm việc chung

Từ 06/11/2026, nhóm dùng duy nhất `master`; nhánh `main` tạm được hợp nhất rồi xóa. Pull và push vào `origin/master`.

Lịch sử giữ commit Gia Huy 285a791 và commit thành viên 4610d3b. Source thành viên dùng EF6 Code First/VinFastShop chưa tương thích yêu cầu EF5 Database First/QuanLyXeDien, được giữ nguyên tại `team-source/master-4610d3b` ngoài web root. Ảnh thành viên vẫn ở Content/Img. Đây là hợp nhất lịch sử và bảo toàn source, chưa phải tích hợp chức năng catalog/loại/khuyến mãi vào DB chung.

Bản chạy giữ Bai1/_LayoutBai1, MVC 5.2.9, EF5 Database First, .NET 4.8. Không đăng ký initializer của module Code First, không sửa/khởi tạo lại database. File ConnectionStrings.config riêng vẫn không commit.

Kiểm tra sau hợp nhất: build Release/Razor PASS, 33 integration PASS; dữ liệu thử rollback (identity có thể tăng).
14 kiểm tra HTTP PASS sau hợp nhất.
