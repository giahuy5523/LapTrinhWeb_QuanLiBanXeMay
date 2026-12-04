# SQL Server và quyền ứng dụng

## Khởi tạo và bổ sung DEMO

File nguồn là [QuanLyXeDien_HoanChinh.sql](../QuanLyXeDien_HoanChinh.sql). File nhắm tới catalog `QuanLyXeDien`, có `USE master` trước khi kiểm tra và tạo database đích. Đổi catalog trong hộp chọn của SSMS không thay đích của script.

1. Kết nối đúng instance SQL Server cá nhân bằng Windows Authentication. Kiểm tra `@@SERVERNAME` và `DB_ID(N'QuanLyXeDien')` trước khi chạy. Lệnh bên dưới dành cho database thực hành ở máy cá nhân, với catalog chưa tồn tại hoặc catalog DEMO riêng đã được xác nhận. Tài khoản khởi tạo cần quyền tạo database khi catalog chưa tồn tại.
2. Dùng SSMS với **Query → SQLCMD Mode**, hoặc chạy từ thư mục gốc repo.

~~~powershell
sqlcmd -S . -E -d master -b -f 65001 -i .\QuanLyXeDien_HoanChinh.sql
if ($LASTEXITCODE -ne 0) { throw 'SQL setup failed' }
~~~

3. Đọc kết quả `CheDoDaChay`. `KHOI_TAO` tạo schema và dữ liệu DEMO khi catalog mới hoặc không có bảng dbo. Kiểm tra 18 xe, 4 loại, 56 biến thể, 69 bản ghi ảnh và 4 đơn DEMO sau khởi tạo.
4. Với catalog DEMO đã có schema tương thích, chạy lại cùng file vào chế độ `BO_SUNG`. Chế độ này kiểm tra đủ 18 slug DEMO, đồng bộ các phân loại quy định trong script và bổ sung ảnh thiếu. Nó có thể thay đổi loại xe đã được nhóm gán khác trước đó. Xem lại danh mục và sao lưu trước khi áp dụng lên một bản DEMO đang dùng. Schema có bảng nhưng thiếu các đối tượng mà script kiểm tra sẽ dừng lỗi. Xử lý nguyên nhân và kiểm tra trạng thái trước khi chạy lại.

### Nâng cấp catalog đang dùng

1. Xác minh instance, catalog và danh tính thực tế từ kết nối EF bằng `SELECT @@SERVERNAME, DB_NAME(), ORIGINAL_LOGIN(), CURRENT_USER;`. Kiểm tra các bảng nền, trạng thái ràng buộc và định nghĩa module bằng `sys.sql_modules`. Catalog không đủ schema hoặc thiếu bộ 18 mẫu DEMO cần được đối chiếu trên bản sao trước.
2. Tạm dừng lượt ghi từ ứng dụng. DBA tạo **full backup COPY_ONLY, CHECKSUM** vào đích sao lưu đã xác nhận, dùng `RESTORE VERIFYONLY ... WITH CHECKSUM` và thử restore vào catalog QA riêng. Đối chiếu tồn kho, đơn, thanh toán, bàn giao, bảo hành và tài khoản trên bản sao.
3. Chạy file bằng SQLCMD Mode hoặc `sqlcmd -b`. `BO_SUNG` đồng bộ module SQL, nâng schema bàn giao, giữ nguyên hồ sơ cũ và quyền đã cấp khi dùng `ALTER`. Role runtime được tạo hoặc bổ sung các quyền theo bảng dưới. Phần schema, module, danh mục, ảnh và grant của `BO_SUNG` commit cùng nhau. `KHOI_TAO` dành cho database mới hoặc trống và tạo dữ liệu DEMO.
4. Xác minh `CheDoDaChay`, `PhienBanSchema = QA04` và danh sách năm procedure runtime bên dưới. Kiểm tra cột `TrangThai`, `PhienBan`, bảng `LichSuXeBanGiao` và các chỉ mục duy nhất có lọc trên `XeBanGiao`. Đối chiếu `sys.parameters` và `OBJECT_DEFINITION` của các procedure với bản QA đã nghiệm thu. Marker schema hỗ trợ nhận diện phiên bản; đối chiếu định nghĩa để phát hiện thay đổi thủ công.
5. Gán database user của web vào role runtime, kiểm tra quyền trên đúng kết nối EF và triển khai ứng dụng cùng phiên bản SQL. Thử luồng đặt hàng, thanh toán, xác nhận bàn giao, hoàn tất và đối chiếu tồn/doanh thu.
6. Nếu SQLCMD báo lỗi, dừng triển khai ứng dụng. Thoát phiên SQLCMD, kiểm tra log, phiên bản và dữ liệu trên catalog đích bằng phiên mới. Với lỗi `BO_SUNG`, transaction nâng cấp sẽ rollback khi phiên ngắt hoặc nhánh lỗi rollback. Với `KHOI_TAO` dừng giữa chừng, kiểm tra catalog từng bước trước khi chọn cách khôi phục. Không chạy lại cho đến khi xác định nguyên nhân và xác minh bản sao QA.

## Tạo bản QA riêng

Các test hiện trỏ instance mặc định `.`. Dùng bản sao script với tên QA mới. Đoạn lệnh sau chạy từ gốc repo, tạo file SQL trong thư mục tạm và dừng nếu tên QA đã tồn tại. File SQL trong repo được giữ nguyên.

~~~powershell
$dbQa = 'QuanLyXeDien_TeamQA_' + [guid]::NewGuid().ToString('N')
$qaScript = Join-Path ([IO.Path]::GetTempPath()) ($dbQa + '.sql')
$sql = [IO.File]::ReadAllText((Resolve-Path '.\QuanLyXeDien_HoanChinh.sql'))
$sql = [regex]::Replace($sql, '\bQuanLyXeDien\b', $dbQa)
$anchor = "IF DB_ID(N'$dbQa') IS NULL"
if (-not $sql.Contains($anchor)) { throw 'Cannot verify the QA database creation guard' }
$guard = "IF DB_ID(N'$dbQa') IS NOT NULL THROW 50999,N'QA database already exists',1;"
$sql = $sql.Replace($anchor, $guard + [Environment]::NewLine + $anchor)
[IO.File]::WriteAllText($qaScript, $sql, [Text.UTF8Encoding]::new($true))

sqlcmd -S . -E -d master -b -f 65001 -i $qaScript
if ($LASTEXITCODE -ne 0) { throw 'QA setup failed' }
sqlcmd -S . -E -d $dbQa -b -Q "SELECT DB_NAME() AS Catalog, COUNT(*) AS SoXe FROM dbo.Xe;"
if ($LASTEXITCODE -ne 0) { throw 'QA verification failed' }
$dbQa
~~~

Dùng chính giá trị `$dbQa` cho các lệnh kiểm thử. Nếu cần thử `BO_SUNG` trên bản QA, dùng bản sao bỏ riêng chốt *đã tồn tại* và bảo đảm phần tạo catalog từ chối chạy khi catalog QA không tồn tại. Giữ nguyên mọi tham chiếu đã đổi sang tên QA.

## Quyền SQL cho danh tính chạy web

Đề xuất DBA quản lý một database role riêng tên `WebQuanLyXeDien` và gán cho database user tương ứng với danh tính chạy web. **SQL chính thức tạo role và cấp các quyền theo bảng dưới.** DBA gán database user đã xác minh bằng `ALTER ROLE WebQuanLyXeDien ADD MEMBER [TenDatabaseUser]` và đối chiếu quyền hiệu lực; script không tạo login hoặc tự gán danh tính. Nếu môi trường đích đã có role cùng tên, đối chiếu quyền thực tế trước khi tái sử dụng. Tách tài khoản khởi tạo và bảo trì khỏi tài khoản runtime.

| Quyền đề xuất | Đối tượng hoặc cột runtime sử dụng |
|---|---|
| `SELECT` trên bảng | `NguoiDung`, `VaiTro`, `ChiNhanh`, `LoaiXe`, `Xe`, `BienTheXe`, `MauSac`, `AnhXe`, `KhuyenMai`, `GioHang`, `ChiTietGioHang`, `DonHang`, `ChiTietDonHang`, `ThanhToan`, `LichSuDonHang`, `XeBanGiao`, `DanhGia`, `ChinhSachBaoHanh`. Hai bảng cuối được đọc để kiểm tra phụ thuộc trước khi xóa xe. |
| `SELECT` trên view | `v_GiaXeHienTai`, `v_TonKhoKhaDung`, `v_DoanhThuNgay`. |
| `INSERT`, `UPDATE` cho tài khoản | `INSERT` trên `NguoiDung` để đăng ký. `UPDATE` chỉ trên `MatKhauBam`, `Salt`, `SoVongLap` để nâng cấp hash lúc đăng nhập. |
| Ghi giỏ | `INSERT` trên `GioHang`, `UPDATE` cột `MaChiNhanh`. `INSERT`, `DELETE` trên `ChiTietGioHang`, `UPDATE` cột `SoLuong`. |
| Ghi danh mục | `INSERT` và `DELETE` trên `Xe`, `LoaiXe`, `KhuyenMai` và `AnhXe`. Các cột cần `UPDATE` được liệt kê bên dưới. |
| `EXECUTE` | `dbo.usp_DatHang`, `dbo.usp_DoiTrangThaiDon`, `dbo.usp_ThanhToanMoPhong`, `dbo.usp_GhiXeBanGiao`, `dbo.usp_XacNhanBanGiao`. |

Giữ các quyền ở cấp đối tượng hoặc cột, tránh cấp `db_datareader`, `db_datawriter`, `db_owner` hoặc `sysadmin` cho danh tính web. Luồng hiện tại ghi `TonKho`, `DonHang`, `ChiTietDonHang`, `ThanhToan`, `LichSuDonHang` và `XeBanGiao` qua procedure. Giữ các đối tượng và module cùng chủ sở hữu `dbo` để chuỗi sở hữu của SQL Server xử lý truy cập nội bộ. Quản trị xe đọc và tạo dòng tồn kho, cập nhật riêng cột `SoLuongTon`. Web không được cập nhật trực tiếp `SoLuongGiu`, quyền gọi `usp_NhapKho`, hay quyền gọi procedure đặt lại mật khẩu.

Các cột cần `UPDATE` cho danh mục:

- `Xe`: `MaLoaiXe`, `TenXe`, `Slug`, `ThuongHieu`, `GiaNiemYet`, `MoTa`, `ThongSo`, `HoatDong`, `NoiBat`.
- `LoaiXe`: `TenLoaiXe`, `HoatDong`.
- `KhuyenMai`: `MaXe`, `TenKhuyenMai`, `KieuGiam`, `GiaTri`, `BatDau`, `KetThuc`, `HoatDong`.
- `AnhXe`: `DuongDan`.

Dùng `HAS_PERMS_BY_NAME` trên danh tính runtime để kiểm tra năm quyền EXECUTE và xác nhận danh tính chỉ ghi tồn kho theo các quyền quản trị xe bên dưới và không ghi trực tiếp đơn hoặc thanh toán.

## Kiểm thử quyền runtime trên QA

Ngày 2026-11-24, kiểm tra chỉ đọc trên instance cục bộ xác nhận các catalog QA hiện có đều là `CONTAINMENT = NONE` và instance đang tắt `contained database authentication`. Với phạm vi chỉ ghi trong database QA, phiên kiểm tra dừng trước bước tạo danh tính. `CREATE LOGIN` và bật xác thực contained database đều là thay đổi cấp instance.

Để chạy kiểm thử HTTP, dùng instance chỉ phục vụ QA đã hỗ trợ contained database authentication và catalog QA riêng được cấu hình `PARTIAL`. Tạo database user QA có mật khẩu ngẫu nhiên, cấp theo bảng trên và truyền mật khẩu lúc chạy qua cơ chế quản lý bí mật. Dùng cấu hình EF riêng cho bản web QA. Xác minh tên instance, `DB_NAME()`, `CURRENT_USER` và quyền hiệu lực từ chính kết nối EF trước ca ghi đầu tiên.

Chạy các luồng đăng ký, đăng nhập và nâng cấp hash, xem xe, tìm kiếm, thêm/sửa/xóa giỏ, đổi chi nhánh, đặt hàng, quản lý xe và ảnh, loại xe, khuyến mãi, chuyển trạng thái, thanh toán, bàn giao và doanh thu. Chuẩn bị fixture riêng cho ca ghi. Bộ test hiện tại dùng Windows Authentication và có thao tác chuẩn bị fixture bằng SQL, nên cần tách danh tính chuẩn bị khỏi danh tính chạy web trước khi tái sử dụng. Xác nhận tài khoản runtime bị SQL Server từ chối khi cập nhật trực tiếp SoLuongGiu, ghi đơn hàng và thanh toán, cập nhật cột ngoài danh sách, gọi procedure ngoài danh sách hoặc thay đổi schema.

## Quyền quản trị xe và khuyến mãi

Role WebQuanLyXeDien cần INSERT trên MauSac và BienTheXe, UPDATE riêng MaMau trên BienTheXe, SELECT và INSERT trên TonKho, UPDATE riêng SoLuongTon trên TonKho, UPDATE riêng TenKhuyenMai trên KhuyenMai. Quyền INSERT và DELETE trên AnhXe cùng UPDATE DuongDan đã có sẵn. Không cấp DELETE trên màu, biến thể hoặc tồn kho. SoLuongGiu được quản lý qua stored procedure.

WebQuanLyXeDien là database role. Script không tạo SQL login, database user hay mật khẩu. Người triển khai phải cấu hình danh tính runtime và gán database user tương ứng vào role.

Các quyền bổ sung đã được kiểm tra trên catalog QA với EXECUTE AS USER của user runtime. Kiểm tra này xác minh quyền hiệu lực trong database. Nghiệm thu kết nối SQL Authentication và HTTP bằng đúng login runtime vẫn cần được thực thi trước phát hành.