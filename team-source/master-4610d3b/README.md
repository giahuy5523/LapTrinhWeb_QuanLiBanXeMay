# Source thành viên từ master trước hợp nhất

Bản gốc commit 4610d3b được giữ nguyên ở đây để tiếp tục tích hợp, không được biên dịch/chạy trong web hiện tại. Ảnh gốc vẫn tại LapTrinhWeb_QuanLiBanXeMay/Content/Img.

Bản này dùng EF 6.5.2 Code First, database VinFastShop được cấu hình qua connection string có tên VinFastShop và DropCreateDatabaseIfModelChanges. Nó chưa tương thích EF5 Database First/QuanLyXeDien đã chốt; LoaiXe/KhuyenMai cũng trùng tên entity hiện tại. Không chạy initializer trên database nhóm.

Master đã giữ lịch sử cả hai nhánh. App chạy hiện tại vẫn là Bai1/_LayoutBai1 với MVC 5.2.9, EF5 và .NET 4.8. Các chức năng catalog/loại/khuyến mãi trong thư mục này chưa được ghép vào database chung; cần thành viên phụ trách chuyển model trước khi kích hoạt, không coi là đã tích hợp xong.
