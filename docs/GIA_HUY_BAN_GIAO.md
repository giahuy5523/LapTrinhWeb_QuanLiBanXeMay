# Bàn giao bản tích hợp Gia Huy, Đăng và Đạt

| Phần | Chức năng trong bản tích hợp |
|---|---|
| Gia Huy | Giỏ hàng theo chi nhánh, đặt hàng, quản lý đơn, thanh toán mô phỏng, bàn giao và doanh thu. |
| Đăng | Bố cục/menu khách hàng, danh sách và lọc xe, quản lý loại xe và khuyến mãi. Giao diện tham khảo [VinFast Giải Pháp Việt](https://vinfastgiaiphapviet.vn/). |
| Đạt | Đăng ký, đăng nhập, phân quyền, quản lý xe, chi tiết xe và chọn màu. |
| Tích hợp | Trang chủ và tìm kiếm, giá theo SQL, ảnh theo biến thể, dữ liệu giỏ hàng và luồng từ chi tiết đến đặt hàng. |

## Chuẩn bị và build trên Windows

Cài Git, Visual Studio có workload **ASP.NET and web development**, .NET Framework 4.8 targeting pack, IIS Express và SQL Server Database Engine. Dùng Visual Studio có hỗ trợ mở `.slnx`. Cài công cụ dòng lệnh `sqlcmd` dùng được với `-E` và `-f`, hoặc dùng SSMS với SQLCMD Mode. Chạy các lệnh dưới đây từ thư mục gốc repo. Dùng Developer PowerShell của Visual Studio để gọi đúng MSBuild cho web project .NET Framework.

~~~powershell
git clone https://github.com/giahuy5523/LapTrinhWeb_QuanLiBanXeMay.git
Set-Location LapTrinhWeb_QuanLiBanXeMay
git switch gia-huy

msbuild .\LapTrinhWeb_QuanLiBanXeMay.slnx /t:Restore /p:RestorePackagesConfig=true
$project = '.\LapTrinhWeb_QuanLiBanXeMay\LapTrinhWeb_QuanLiBanXeMay.csproj'
msbuild $project /t:Build /p:Configuration=Debug /p:MvcBuildViews=true
msbuild $project /t:Build /p:Configuration=Release /p:MvcBuildViews=true
~~~

Có thể restore bằng **Restore NuGet Packages** trong Solution Explorer. Mở `LapTrinhWeb_QuanLiBanXeMay.slnx`, đặt web project làm startup project. Giữ EF **5.0.0**, MVC **5.2.9** và metadata Database First đã nhúng trong project.

## Tạo database và chạy IIS Express

1. Dùng [hướng dẫn SQL](HUONG_DAN_SQL.md) để tạo database DEMO cục bộ. File chính thức tự chọn `KHOI_TAO` hoặc `BO_SUNG` theo trạng thái catalog. Xác nhận server và catalog trước khi chạy.
2. Tạo file kết nối lần đầu bằng đoạn lệnh dưới đây. Nếu đã có file local, mở file và kiểm tra giá trị thay vì ghi đè.
3. Trong `ConnectionStrings.config`, chỉnh `Data Source` theo instance SQL Server và `Initial Catalog` theo database đã xác nhận. `.` là instance mặc định trên máy hiện tại. Nếu dùng named instance, nhập tên instance thực tế, ví dụ `.\SQLEXPRESS`. Giữ tên `QuanLyXeDienEntities`, provider và chuỗi `metadata`.
4. Chạy profile **IIS Express** từ Visual Studio. Mở `/`, `/Xe/Index` và chi tiết một mẫu xe để kiểm tra trang đọc được dữ liệu. Nếu trang không kết nối, chạy truy vấn chỉ đọc bên dưới với cùng server/catalog và cùng người dùng Windows đang chạy Visual Studio.
5. Đăng ký tại `/Auth/Account/Register` và đăng nhập tại `/Auth/Account/Login`. Đăng ký công khai cấp vai trò khách hàng. Để thử nhân viên hoặc quản trị viên, dùng tài khoản DEMO do người quản lý database cục bộ/QA cấp và trao đổi thông tin đăng nhập ngoài Git.

~~~powershell
$web = '.\LapTrinhWeb_QuanLiBanXeMay'
$localConfig = Join-Path $web 'ConnectionStrings.config'
if (-not (Test-Path -LiteralPath $localConfig)) {
    Copy-Item -LiteralPath (Join-Path $web 'ConnectionStrings.example.config') -Destination $localConfig
}
sqlcmd -S . -E -d QuanLyXeDien -b -Q "SELECT DB_NAME() AS Catalog, COUNT(*) AS SoXe FROM dbo.Xe;"
~~~

`Integrated Security=True` và `sqlcmd -E` dùng danh tính Windows hiện tại. Với IIS Express, đó thường là người đang chạy Visual Studio. Với IIS triển khai, SQL Server nhận danh tính thực tế của application pool hoặc tài khoản dịch vụ được cấu hình. Quyền đăng nhập Windows vào SQL Server tách biệt với ba vai trò nghiệp vụ trong web. Nếu instance local thử nghiệm dùng chứng chỉ tự ký và client yêu cầu mã hóa, chỉ dùng `TrustServerCertificate=True` trong cấu hình riêng dành cho instance thử đó. Máy triển khai dùng chứng chỉ được tin cậy.

## Luồng bàn giao của nhóm

- Mở trang chủ hoặc danh sách, chọn xe và biến thể. Giá và ảnh đến từ SQL. Biến thể thiếu ảnh riêng dùng ảnh đại diện. Thông số chưa xác minh để trống trong dữ liệu.
- Khách đăng nhập, chọn chi nhánh, thêm xe và đặt hàng. Giỏ lưu trong SQL. Stored procedure đặt hàng quyết định giá cuối, phí giao, tồn giữ và snapshot chi tiết.
- Nhân viên xử lý đơn của chi nhánh mình. Quản trị viên có phạm vi toàn hệ thống. Xác nhận thanh toán là mô phỏng. Hoàn tất đơn cần thanh toán thành công và đủ số khung bàn giao.
- Quản trị dùng `/AdminXe/Index`, `/LoaiXe/Index` và `/KhuyenMai/Index`. Doanh thu ở `/Bai1/DoanhThu`, lấy từ đơn hoàn tất và thanh toán thành công, theo ngày Việt Nam.

## Kiểm thử trên QA riêng

Chuẩn bị database DEMO mới tên `QuanLyXeDien_TeamQA_*` theo [mục QA](HUONG_DAN_SQL.md#tạo-bản-qa-riêng). Hai script hiện dùng SQL Server mặc định `.` và Windows Authentication. Chạy sau khi đã build, bằng Windows PowerShell, từ thư mục gốc repo.

~~~powershell
if ($dbQa -notmatch '^QuanLyXeDien_TeamQA_[A-Za-z0-9_]+$') {
    throw 'Set $dbQa to the verified local QA database first'
}
.\tools\Test-GiaHuy.ps1 -Database $dbQa
.\tools\Test-GiaHuyHttp.ps1 -Database $dbQa -Port 44379
~~~

Dùng đúng giá trị `$dbQa` từ bước tạo database QA. Chạy test tích hợp trước vì nó kiểm tra dữ liệu DEMO ban đầu và rollback các giao dịch thử. Bộ HTTP tạo bản sao web trong thư mục tạm, chạy IIS Express qua HTTPS localhost, đối chiếu `DB_NAME()` từ EF trước các POST và để lại dữ liệu nghiệp vụ thử trong database QA. Dùng một catalog DEMO mới nếu muốn lặp lại toàn bộ bộ kiểm thử từ cùng trạng thái. Chọn cổng HTTPS IIS Express còn trống trong dải `44300–44399`. Hai script hiện giả định IIS Express tại vị trí cài mặc định và trình biên dịch .NET Framework 64-bit của Windows. Nếu PowerShell chặn script, thực hiện theo chính sách chạy script đã được nhóm hoặc quản trị máy cho phép.

## Publish và ảnh runtime

Tạo gói Web Deploy từ bản checkout sạch, với MSBuild của Visual Studio có Web Deploy.

~~~powershell
New-Item -ItemType Directory -Force .\artifacts | Out-Null
$project = '.\LapTrinhWeb_QuanLiBanXeMay\LapTrinhWeb_QuanLiBanXeMay.csproj'
$package = Join-Path (Resolve-Path .\artifacts) 'QuanLyXeDien.zip'
msbuild $project /t:Package /p:Configuration=Release /p:MvcBuildViews=true "/p:PackageLocation=$package"
~~~

Gói chứa `ConnectionStrings.example.config`, `Web.config` và ảnh seed. Tạo hoặc cấp `ConnectionStrings.config` cạnh `Web.config` tại máy đích **trước khi mở web**. File riêng của máy build, `Content/Uploads` và thư mục ảnh nguồn `Content/anh` được loại khỏi publish. Cấu hình profile triển khai để giữ file kết nối và dữ liệu upload hiện có khi cập nhật.

Ảnh seed phục vụ từ `Content/Img`. Ảnh admin tải mới được tạo khi dùng tính năng, dưới `Content/Uploads/Xe`. Cấp cho danh tính IIS quyền đọc site và quyền tạo, ghi, xóa file trong thư mục upload. Sao lưu thư mục upload cùng SQL Server để các đường dẫn trong `AnhXe` có thể khôi phục đồng bộ. Để file cấu hình riêng, dữ liệu upload, gói publish, backup SQL và cookie QA ngoài Git.
