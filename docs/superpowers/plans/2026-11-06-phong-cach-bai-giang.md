# Chỉnh code theo tài liệu hiện có

Ngày 06/11/2026. Người dùng đã yêu cầu triển khai ngay, bổ sung tài liệu sau.

- Giữ MVC 5.2.9, EF 5 Database First, .NET 4.8, Bai1 và _LayoutBai1.
- Đưa validation checkout từ IValidatableObject/iterator sang if + ModelState trong action; giữ mọi ràng buộc độ dài, điện thoại, hình thức nhận, địa chỉ, xác nhận và phiên checkout.
- Tách menu và biểu tượng giỏ thành Partial View theo Tuần 4, giữ nguyên HTML/giao diện.
- Dùng SelectList/Html.DropDownList cho chọn chi nhánh, giữ xe/màu đã chọn.
- Trình bày lại form checkout cho dễ đọc; không thay kho lưu giỏ hoặc hợp đồng stored procedure SQL.
- Kiểm tra bằng build Razor, integration rollback và HTTP smoke; thử dữ liệu sai không tạo đơn và không xóa giỏ.
- Cập nhật báo cáo những kỹ thuật cần thiết chưa có trong bài. Không triển khai module của Đăng/Đạt, không tạo lại database.

Hoàn tất: validation trực tiếp, Controller trực tiếp, partial menu/giỏ, dropdown helper, form checkout và báo cáo. Build/Razor PASS; 33 integration + 14 HTTP PASS. Phát hiện và sửa thêm lỗi tracking view doanh thu nhiều ngày bằng AsNoTracking; không sửa database.
