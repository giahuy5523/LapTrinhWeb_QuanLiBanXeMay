param(
    [Parameter(Mandatory=$true)][string]$Database,
    [string]$Server = 'LAPTOP-V8O0L1BT',
    [ValidateRange(44300,44399)][int]$Port=44379
)

$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'GiaHuyTestDatabase.ps1')
$project = (Resolve-Path (Join-Path $PSScriptRoot '../LapTrinhWeb_QuanLiBanXeMay')).Path
$connection = New-GiaHuyTestConnection $project $Database $Server
$key = [guid]::NewGuid().ToString('N')
# A copied web root inside the project is discovered by ASP.NET Razor precompilation.
$work = Join-Path ([System.IO.Path]::GetTempPath()) "GiaHuy-HttpSmoke-$key"
$site = Join-Path $work 'Site'
$base = "https://localhost:$Port"
New-Item -ItemType Directory -Path $site -Force | Out-Null
Write-Output "HTTP test artifacts: $work"
foreach ($folder in 'bin','Views','Content','Scripts') {
    Copy-Item -LiteralPath (Join-Path $project $folder) -Destination $site -Recurse
}
foreach ($file in 'Web.config','Global.asax') {
    Copy-Item -LiteralPath (Join-Path $project $file) -Destination $site
}
$connection.Save((Join-Path $site 'ConnectionStrings.config'))
$probe = @"
<%@ Page Language="C#" %>
<%@ Import Namespace="System.Linq" %>
<%@ Import Namespace="LapTrinhWeb_QuanLiBanXeMay.Models" %>
<script runat="server">
protected void Page_Load(object sender, EventArgs e) {
    if (!Request.IsLocal || Request.QueryString["key"] != "$key") { Response.StatusCode = 404; return; }
    using (var db = new QuanLyXeDienEntities()) {
        Response.ContentType = "text/plain";
        Response.Write(db.Database.SqlQuery<string>(@"SELECT CONVERT(nvarchar(128), SERVERPROPERTY('ServerName')) + N'|' + DB_NAME() + N'|' + CONVERT(nvarchar(128), (SELECT value FROM sys.extended_properties WHERE class=0 AND name=N'QuanLyXeDienSchemaVersion'))").Single());
    }
}
</script>
"@
Set-Content -LiteralPath (Join-Path $site '__qaCatalog.aspx') -Value $probe -Encoding Ascii

function Assert-TestDatabase {
    $identity = & curl.exe -kfSs --max-time 15 "$base/__qaCatalog.aspx?key=$key"
    $expectedIdentity = "$Server|$Database|QA04"
    if ($LASTEXITCODE -ne 0 -or $identity -cne $expectedIdentity) {
        throw "EF runtime identity verification failed. Expected server/catalog/marker '$expectedIdentity', received '$identity'."
    }
}

$iis = 'C:/Program Files/IIS Express'
[xml]$hostConfig = Get-Content "$iis/config/templates/PersonalWebServer/applicationhost.config" -Raw
$node = $hostConfig.SelectSingleNode('/configuration/system.applicationHost/sites/site')
$node.SelectSingleNode('application/virtualDirectory').SetAttribute('physicalPath', $site)
$binding = $node.SelectSingleNode('bindings/binding')
$binding.SetAttribute('protocol', 'https')
$binding.SetAttribute('bindingInformation', "*:${Port}:localhost")
$hostPath = Join-Path $work 'applicationhost.config'
$hostConfig.Save($hostPath)
$proc = Start-Process "$iis/iisexpress.exe" -ArgumentList @("/config:`"$hostPath`"", ('/site:' + $node.GetAttribute('name')), '/systray:false') -WindowStyle Hidden -PassThru -RedirectStandardOutput "$work/iis.out" -RedirectStandardError "$work/iis.err"
try {
    $ready = & curl.exe -kfSs --retry 5 --retry-connrefused --max-time 40 "$base/__qaCatalog.aspx?key=$key"
    $expectedIdentity = "$Server|$Database|QA04"
    if ($LASTEXITCODE -ne 0 -or $ready -cne $expectedIdentity -or $proc.HasExited) { throw "IIS/EF preflight failed. Expected '$expectedIdentity', received '$ready'." }
    Write-Output "PASS EF runtime server/catalog/marker: $ready"
$script:jar=Join-Path $work ('cookies-'+[guid]::NewGuid())
$body=Join-Path $work 'last.html'
function Http($url,$status,[hashtable]$form=$null,[string]$image,[hashtable]$uploads=$null){
 $args=@('-ksS','--max-time','30','-b',$script:jar,'-c',$script:jar,'-o',$body,'-w','%{http_code}|%{redirect_url}')
 if($null -ne $form){
  Assert-TestDatabase
  $multipart = [bool]$image -or ($null -ne $uploads -and $uploads.Count -gt 0)
  foreach($k in $form.Keys){
   if($multipart){$args+=@('--form-string',"$k=$($form[$k])")}
   else{$args+=@('--data-urlencode',"$k=$($form[$k])")}
  }
  if($image){$args+=@('--form',('ImageFile=@'+$image))}
  if($uploads){foreach($k in $uploads.Keys){$args+=@('--form',("$k=@"+$uploads[$k]))}}
 }
 $result=& curl.exe @args ($base+$url)
 if($LASTEXITCODE -ne 0 -or "$result" -notlike "$status|*"){throw "HTTP expected $status for $url, got $result. Inspect last.html"}
 $script:location=("$result" -split '\|',2)[1]
 Get-Content -LiteralPath $body -Raw -Encoding UTF8
}
function Match($html,$pattern){
 if($html -notmatch $pattern){throw "Missing markup $pattern"}
 $Matches[1]
}
function VariantFields($html){
 $fields=@{}
 foreach($tag in [regex]::Matches($html,'<input\b[^>]*>')){
  $name=[regex]::Match($tag.Value,'\bname="(Variants\[[^"]+)"')
  $value=[regex]::Match($tag.Value,'\bvalue="([^"]*)"')
  if($name.Success -and $value.Success){$fields[$name.Groups[1].Value]=[System.Net.WebUtility]::HtmlDecode($value.Groups[1].Value)}
 }
 $fields
}
function Post($url,$status,$html,$form,[string]$image,[hashtable]$uploads){
 $form['__RequestVerificationToken']=Match $html 'name="__RequestVerificationToken"[^>]+value="([^"]+)"'
 Http $url $status $form $image $uploads
}
function Sql($stmt){
 $c=New-Object System.Data.SqlClient.SqlConnection "Server=$Server;Database=$Database;Integrated Security=True;Encrypt=True;TrustServerCertificate=True"
 $c.Open()
 try {if($c.Database -cne $Database){throw 'Wrong SQL target'}
 $q=$c.CreateCommand(); $q.CommandText="SELECT CONVERT(nvarchar(128), SERVERPROPERTY('ServerName')) + N'|' + DB_NAME() + N'|' + CONVERT(nvarchar(128), (SELECT value FROM sys.extended_properties WHERE class=0 AND name=N'QuanLyXeDienSchemaVersion'))"; if($q.ExecuteScalar() -cne "$Server|$Database|QA04"){throw "Wrong SQL runtime server, catalog, or schema marker"}; $q.CommandText=$stmt
 $q.ExecuteScalar()
 }finally{$c.Dispose()}
}
$tag=[guid]::NewGuid().ToString('N').Substring(0,10)
$password='TeamQa9!'+[guid]::NewGuid().ToString('N')
function Account($role,$branch){
 $script:jar=Join-Path $work "$tag-$role.cookies"
 $email="$tag-$role@example.test"
 $page=Http '/Auth/Account/Register' 200
 $null=Post '/Auth/Account/Register' 302 $page @{HoTen="Team QA $role";Email=$email;MatKhau=$password;NhapLaiMatKhau=$password}
 if($role -ne 'KhachHang') {
  $null=Sql "UPDATE n SET MaVaiTro=v.MaVaiTro,MaChiNhanh=$branch FROM dbo.NguoiDung n CROSS JOIN dbo.VaiTro v WHERE n.EmailChuan='$email' AND v.TenVaiTro='$role'; IF @@ROWCOUNT<>1 THROW 51000,N'Fixture missing',1;"
 }
 $login=Http '/Auth/Account/Login' 200
 $null=Post '/Auth/Account/Login' 302 $login @{Email=$email;MatKhau=$password}
 if($script:location -notlike '*/CompleteLogin'){throw 'Login did not issue session bridge'}
 $null=Http '/Auth/Account/CompleteLogin' 302
 $script:jar
}
$null=Http '/Bai1/GioHang' 302
if($script:location -notlike '*/Auth/Account*'){throw 'Wrong anonymous redirect'}
$customerJar=Account 'KhachHang' 'NULL'
$homePage=Http '/' 200
$homeDetail=Match $homePage 'class="product-picture" href="([^"]+)"'
$null=Http $homeDetail 200
$homeColor=[System.Net.WebUtility]::HtmlDecode((Match $homePage 'class="color-thumbnails"[^>]*>\s*<a href="([^"]+)"'))
$homeVariant=Match $homeColor '[?&]maBienThe=(\d+)'
$colorDetail=Http $homeColor 200
$colorInput=Match $colorDetail ('(<input\b[^>]*type="radio"[^>]*name="maBienThe"[^>]*value="'+$homeVariant+'"[^>]*>)')
if($colorInput -notmatch 'checked="checked"'){throw 'Detail did not preselect homepage color'}
$expectedColorImage=(Sql "SELECT TOP (1) DuongDan FROM dbo.AnhXe WHERE MaBienThe=$homeVariant ORDER BY AnhChinh DESC,ThuTu,MaAnh") -replace '^~',''
if(!$expectedColorImage -or (Match $colorInput 'data-image-url="([^"]+)"') -cne $expectedColorImage){throw 'Wrong variant image'}
$null=Http $expectedColorImage 200
$offer=(Sql "SELECT CONCAT(v.GiaBan,'|',x.GiaNiemYet,'|',k.TenKhuyenMai,'|',CONVERT(varchar(16),DATEADD(hour,7,k.KetThuc),120)) FROM dbo.BienTheXe b JOIN dbo.Xe x ON x.MaXe=b.MaXe JOIN dbo.v_GiaXeHienTai v ON v.MaXe=x.MaXe JOIN dbo.KhuyenMai k ON k.MaKhuyenMai=v.MaKhuyenMai WHERE b.MaBienThe=$homeVariant") -split '\|'
if($offer.Count -ne 4){throw 'Missing QA promotional price'}
$culture=[Globalization.CultureInfo]::GetCultureInfo('vi-VN')
$expiry=[datetime]::ParseExact($offer[3],'yyyy-MM-dd HH:mm',[Globalization.CultureInfo]::InvariantCulture).ToString('HH:mm dd/MM/yyyy',$culture)
foreach($page in $homePage,$colorDetail) {
 $decoded=[Net.WebUtility]::HtmlDecode($page).Replace(' · ', ' ')
 foreach($expected in ([decimal]$offer[0]).ToString('N0',$culture),([decimal]$offer[1]).ToString('N0',$culture),$offer[2],$expiry) {
  if(!$decoded.Contains($expected)){throw "Missing offer value: $expected"}
 }
}
$fallback=Sql "SELECT TOP (1) CONCAT(x.Slug,'|',b.MaBienThe,'|',a.DuongDan) FROM dbo.Xe x JOIN dbo.BienTheXe b ON x.MaXe=b.MaXe CROSS APPLY (SELECT TOP (1) DuongDan FROM dbo.AnhXe WHERE MaXe=x.MaXe AND (AnhChinh=1 OR MaBienThe IS NULL) ORDER BY AnhChinh DESC,ThuTu,MaAnh) a WHERE x.HoatDong=1 AND b.HoatDong=1 AND NOT EXISTS(SELECT 1 FROM dbo.AnhXe WHERE MaBienThe=b.MaBienThe) ORDER BY b.MaBienThe"
$fallbackSlug,$fallbackVariant,$fallbackImage=$fallback -split '\|'
if(!$fallbackImage){throw 'Missing QA fallback fixture'}
$fallbackDetail=Http "/Xe/${fallbackSlug}?maBienThe=$fallbackVariant" 200
$fallbackInput=Match $fallbackDetail ('(<input\b[^>]*type="radio"[^>]*name="maBienThe"[^>]*value="'+$fallbackVariant+'"[^>]*>)')
if($fallbackInput -notmatch 'checked="checked"' -or (Match $fallbackInput 'data-image-url="([^"]+)"') -cne ($fallbackImage -replace '^~','')){throw 'Wrong fallback variant image or selection'}
$null=Http ($fallbackImage -replace '^~','') 200
'PASS HTTP homepage detail links, color preselection, exact and fallback images, and SQL promotional values'
$list=Http '/Xe/Index' 200
if($list -notmatch '/Xe/|ChiTietXe'){throw 'Missing catalog links'}
$fixture=(Sql "SELECT TOP(1) CONCAT(x.Slug,'|',t.MaBienThe,'|',t.MaChiNhanh,'|',t.SoLuongTon,'|',t.SoLuongGiu) FROM dbo.v_TonKhoKhaDung t JOIN dbo.Xe x ON x.MaXe=t.MaXe JOIN dbo.BienTheXe b ON b.MaBienThe=t.MaBienThe JOIN dbo.LoaiXe l ON l.MaLoaiXe=x.MaLoaiXe WHERE t.MaChiNhanh=(SELECT TOP(1) MaChiNhanh FROM dbo.ChiNhanh WHERE HoatDong=1 ORDER BY TenChiNhanh) AND x.HoatDong=1 AND l.HoatDong=1 AND b.HoatDong=1 AND t.SoLuongCoTheBan>=3 ORDER BY x.MaXe,b.MaBienThe") -split '\|'
$slug,$variant,$branch,$stock,$held=$fixture
$detail=Http "/Xe/$slug" 200
if($detail -notmatch ('name="maBienThe" value="'+$variant+'"')){throw 'Missing color option'}
$image=(Sql "SELECT TOP(1) a.DuongDan FROM dbo.AnhXe a JOIN dbo.BienTheXe b ON b.MaXe=a.MaXe WHERE b.MaBienThe=$variant ORDER BY a.AnhChinh DESC,a.ThuTu") -replace '^~',''
$null=Http $image 200
$null=Post '/Bai1/Them' 302 $detail @{maBienThe=$variant;maChiNhanh=$branch;soLuong=1}
$cart=Http '/Bai1/GioHang' 200
$null=Post '/Bai1/Sua' 302 $cart @{maBienThe=$variant;soLuong=2}
$checkout=Http '/Bai1/DatHang' 200
$nonce=Match $checkout 'name="Nonce"[^>]+value="([^"]+)"'
$null=Post '/Bai1/DatHang' 302 $checkout @{Nonce=$nonce;TenNguoiNhan='Team QA';DienThoai='0901234567';HinhThucNhan='TaiCuaHang';XacNhan='true'}
$id=[int](Match $script:location '/ChiTiet/(\d+)')
$null=Http '/Bai1/DonHang' 200
$order=Http "/Bai1/ChiTiet/$id" 200
if($order -match '<form action="/Bai1/ThanhToan'){throw 'Customer sees payment form'}
$null=Post '/Bai1/ThanhToan' 403 $order @{id=$id}
$null=Http '/Bai1/DoanhThu' 403
if((Sql "SELECT COUNT(*) FROM dbo.ChiTietDonHang d JOIN dbo.BienTheXe b ON b.MaBienThe=d.MaBienThe JOIN dbo.v_GiaXeHienTai v ON v.MaXe=b.MaXe WHERE d.MaDonHang=$id AND d.MaBienThe=$variant AND d.SoLuong=2 AND d.GiaGoc-d.GiamMoiXe=v.GiaBan") -ne 1){throw 'Wrong variant, quantity or price snapshot'}
'PASS HTTP customer registration, login, home, catalog, slug, image, color, add, update, checkout, orders, restrictions'
$employeeJar=Account 'NhanVien' $branch
$order=Http "/Bai1/ChiTiet/$id" 200
$null=Post '/Bai1/TrangThai' 302 $order @{id=$id;trangThaiMoi='DaXacNhan'}
$order=Http "/Bai1/ChiTiet/$id" 200
$null=Post '/Bai1/ThanhToan' 302 $order @{id=$id}
if((Sql "SELECT COUNT(*) FROM dbo.ThanhToan WHERE MaDonHang=$id AND TrangThai='ThanhCong'") -ne 1){throw 'Payment failed'}
$line=[int](Sql "SELECT MaChiTietDon FROM dbo.ChiTietDonHang WHERE MaDonHang=$id")
foreach($i in 1,2){
 $order=Http "/Bai1/ChiTiet/$id" 200
 $null=Post '/Bai1/BanGiao' 302 $order @{id=$id;maChiTietDon=$line;soThuTu=$i;soKhung="QA$tag-$i"}
}
$adminJar=Account 'QuanTriVien' 'NULL'
$order=Http "/Bai1/ChiTiet/$id" 200
$null=Post '/Bai1/XacNhanBanGiao' 302 $order @{id=$id}
if((Sql "SELECT COUNT(*) FROM dbo.XeBanGiao WHERE MaChiTietDon=$line AND TrangThai='DaBanGiao'") -ne 2){throw 'Handover confirmation failed'}
$order=Http "/Bai1/ChiTiet/$id" 200
$null=Post '/Bai1/TrangThai' 302 $order @{id=$id;trangThaiMoi='HoanTat'}
$null=Http '/Bai1/DoanhThu?theoThang=true' 200
if((Sql "SELECT COUNT(*) FROM dbo.DonHang WHERE MaDonHang=$id AND TrangThai='HoanTat'") -ne 1){throw 'Completion failed'}
if((Sql "SELECT COUNT(*) FROM dbo.TonKho WHERE MaChiNhanh=$branch AND MaBienThe=$variant AND SoLuongTon=$stock-2 AND SoLuongGiu=$held") -ne 1){throw 'Stock mismatch'}
if((Sql "SELECT COUNT(*) FROM dbo.v_DoanhThuNgay WHERE MaChiNhanh=$branch AND NgayVietNam=CONVERT(date,DATEADD(hour,7,SYSUTCDATETIME())) AND SoDon>0") -lt 1){throw 'Revenue missing'}
$null=Http '/AdminXe/Index' 200
$null=Http '/LoaiXe/Index' 200
$null=Http '/KhuyenMai/Index' 200
'PASS HTTP employee confirmed, paid and delivered; admin completed, checked revenue and catalog admin routes'
'PASS SQL snapshot, payment, completed order, stock and revenue'

$seedImage = '~/Content/Img/motio.jpg'
$seedFile = Join-Path $site ($seedImage.Substring(2))
$seedHash = (Get-FileHash -LiteralPath $seedFile).Hash
$seedVehicleId = Sql "SELECT x.MaXe FROM dbo.Xe x JOIN dbo.AnhXe a ON a.MaXe=x.MaXe WHERE x.Slug='motio' AND a.AnhChinh=1 AND a.DuongDan='$seedImage' AND (SELECT COUNT(*) FROM dbo.AnhXe WHERE DuongDan='$seedImage')=1"
if(!$seedVehicleId){throw 'Missing unique MOTIO seed image fixture'}
$seedPage = Http "/AdminXe/Edit/$seedVehicleId" 200
$seedCategory = Match $seedPage '<option selected="selected" value="(\d+)"'
$seedPrice = Sql "SELECT GiaNiemYet FROM dbo.Xe WHERE MaXe=$seedVehicleId"
$seedDescription = Sql "SELECT MoTa FROM dbo.Xe WHERE MaXe=$seedVehicleId"
Add-Type -AssemblyName System.Drawing
$uploadFixture = Join-Path $work 'upload.png'
$jpegFixture = Join-Path $work 'upload.jpg'
$webpFixture = Join-Path $work 'upload.webp'
$bitmap = New-Object Drawing.Bitmap 8,8
try {
 $bitmap.Save($uploadFixture,[Drawing.Imaging.ImageFormat]::Png)
 $bitmap.Save($jpegFixture,[Drawing.Imaging.ImageFormat]::Jpeg)
} finally {$bitmap.Dispose()}
Copy-Item -LiteralPath (Join-Path $site 'Content/Img/viper-den.jpg') -Destination $webpFixture
try {
 $seedForm=VariantFields $seedPage
 $seedForm.TenXe='MOTIO';$seedForm.MaLoaiXe=$seedCategory;$seedForm.ThuongHieu='VinFast';$seedForm.GiaNiemYet=$seedPrice;$seedForm.MoTa=$seedDescription;$seedForm.HoatDong='true'
 $null = Post "/AdminXe/Edit/$seedVehicleId" 302 $seedPage $seedForm $uploadFixture
 if(!(Test-Path -LiteralPath $seedFile) -or (Get-FileHash -LiteralPath $seedFile).Hash -cne $seedHash){throw 'Replacing the sole seed reference changed or removed the seed file'}
}
finally {
 Assert-TestDatabase
 $null = Sql "UPDATE dbo.AnhXe SET DuongDan='$seedImage' WHERE MaXe=$seedVehicleId AND AnhChinh=1;"
}
$null = Http ($seedImage -replace '^~','') 200
'PASS replacing a singly referenced seed image preserves its file and SHA-256'

$category = @{TenLoaiXe="QA category $tag"; HoatDong='true'}
$null = Post '/LoaiXe/Create' 302 (Http '/LoaiXe/Create' 200) $category
$categoryId = Sql "SELECT MaLoaiXe FROM dbo.LoaiXe WHERE TenLoaiXe='QA category $tag'"
if (!$categoryId) { throw 'Category not created' }
$category.TenLoaiXe = "QA category edited $tag"
$null = Post "/LoaiXe/Edit/$categoryId" 302 (Http "/LoaiXe/Edit/$categoryId" 200) $category
if ((Sql "SELECT TenLoaiXe FROM dbo.LoaiXe WHERE MaLoaiXe=$categoryId") -cne $category.TenLoaiXe) { throw 'Category edit missing' }

$vehicle = @{TenXe="QA vehicle $tag"; MaLoaiXe=$categoryId; ThuongHieu='QA'; GiaNiemYet='1000000'; HoatDong='true'}
$activeBranches = (Sql "SELECT STUFF((SELECT ','+CONVERT(varchar(11),MaChiNhanh) FROM dbo.ChiNhanh WHERE HoatDong=1 ORDER BY MaChiNhanh FOR XML PATH('')),1,1,'')") -split ','
if (!$activeBranches.Count -or !$activeBranches[0]) { throw 'No active branch available for vehicle variant test' }
$variantName = "QA color $tag"
$vehicle['Variants[0].TenMau'] = $variantName
for ($branchIndex=0; $branchIndex -lt $activeBranches.Count; $branchIndex++) {
 $vehicle["Variants[0].Stocks[$branchIndex].MaChiNhanh"] = $activeBranches[$branchIndex]
 $vehicle["Variants[0].Stocks[$branchIndex].SoLuongTon"] = if($branchIndex -eq 0){'1'}else{'0'}
}
$badImage = Join-Path $work 'not-an-image.jpg'
[IO.File]::WriteAllText($badImage, 'QA invalid image')
$largeImage = Join-Path $work 'oversize.png'
Copy-Item -LiteralPath $uploadFixture -Destination $largeImage
$fileStream = [IO.File]::OpenWrite($largeImage)
try {$fileStream.SetLength(5MB + 1)} finally {$fileStream.Dispose()}
$unsupportedImage = Join-Path $work 'unsupported.gif'
Copy-Item -LiteralPath $uploadFixture -Destination $unsupportedImage
foreach($invalidImage in $badImage,$largeImage,$unsupportedImage){
 $null = Post '/AdminXe/Create' 200 (Http '/AdminXe/Create' 200) $vehicle $invalidImage
 if((Sql "SELECT COUNT(*) FROM dbo.Xe WHERE TenXe='QA vehicle $tag'") -ne 0){throw 'Invalid upload created a vehicle'}
}
$null = Post '/AdminXe/Create' 302 (Http '/AdminXe/Create' 200) $vehicle $uploadFixture @{ 'Variants[0].ImageFile'=$uploadFixture }
$vehicleId = Sql "SELECT MaXe FROM dbo.Xe WHERE TenXe='QA vehicle $tag'"
if (!$vehicleId) { throw 'Vehicle not created' }
$variantId = Sql "SELECT MaBienThe FROM dbo.BienTheXe b JOIN dbo.MauSac m ON m.MaMau=b.MaMau WHERE b.MaXe=$vehicleId AND m.TenMau='$variantName'"
if (!$variantId -or (Sql "SELECT COUNT(*) FROM dbo.TonKho WHERE MaBienThe=$variantId") -ne $activeBranches.Count -or
    (Sql "SELECT SoLuongTon FROM dbo.TonKho WHERE MaBienThe=$variantId AND MaChiNhanh=$($activeBranches[0])") -ne 1) { throw 'Vehicle color or branch inventory was not created' }
$variantFirstUpload = Sql "SELECT DuongDan FROM dbo.AnhXe WHERE MaXe=$vehicleId AND MaBienThe=$variantId"
if($variantFirstUpload -cnotmatch '^~/Content/Uploads/Xe/[a-f0-9]{32}\.png$'){throw 'Color image was not saved against the selected color'}
$firstUpload = Sql "SELECT DuongDan FROM dbo.AnhXe WHERE MaXe=$vehicleId AND AnhChinh=1"
if($firstUpload -cnotmatch '^~/Content/Uploads/Xe/[a-f0-9]{32}\.png$'){throw 'Upload path is outside the managed directory'}
$uploadSlug = Sql "SELECT Slug FROM dbo.Xe WHERE MaXe=$vehicleId"
$uploadUrl = $firstUpload.Substring(1)
$null = Http $uploadUrl 200
if(!(Http "/Xe/$uploadSlug" 200).Contains($uploadUrl)){throw 'Uploaded image missing from vehicle detail'}
$vehicle.GiaNiemYet='1200000'
$vehicle['Variants[0].MaBienThe'] = $variantId
$vehicle['Variants[0].Stocks[0].SoLuongTon'] = '2'
$null = Post "/AdminXe/Edit/$vehicleId" 302 (Http "/AdminXe/Edit/$vehicleId" 200) $vehicle $webpFixture @{ 'Variants[0].ImageFile'=$webpFixture }
$secondUpload = Sql "SELECT DuongDan FROM dbo.AnhXe WHERE MaXe=$vehicleId AND AnhChinh=1"
if($secondUpload -cnotmatch '^~/Content/Uploads/Xe/[a-f0-9]{32}\.webp$'){throw 'Replacement image path is invalid'}
$variantSecondUpload = Sql "SELECT DuongDan FROM dbo.AnhXe WHERE MaXe=$vehicleId AND MaBienThe=$variantId"
if($variantSecondUpload -cnotmatch '^~/Content/Uploads/Xe/[a-f0-9]{32}\.webp$' -or
   (Sql "SELECT SoLuongTon FROM dbo.TonKho WHERE MaBienThe=$variantId AND MaChiNhanh=$($activeBranches[0])") -ne 2) { throw 'Color image or branch inventory edit was not saved' }
$null = Http ($variantFirstUpload.Substring(1)) 404
$null = Http $uploadUrl 404
$null = Http ($secondUpload.Substring(1)) 200
Assert-TestDatabase
$null = Sql "INSERT dbo.AnhXe(MaXe,DuongDan,ThuTu,AnhChinh) VALUES($vehicleId,'$secondUpload',1,0);"
$null = Post "/AdminXe/Edit/$vehicleId" 302 (Http "/AdminXe/Edit/$vehicleId" 200) $vehicle $jpegFixture
$lastUpload = Sql "SELECT DuongDan FROM dbo.AnhXe WHERE MaXe=$vehicleId AND AnhChinh=1"
if($lastUpload -cnotmatch '^~/Content/Uploads/Xe/[a-f0-9]{32}\.jpg$'){throw 'Third image path is invalid'}
$null = Http ($secondUpload.Substring(1)) 200
$null = Http ($lastUpload.Substring(1)) 200
if ((Sql "SELECT GiaNiemYet FROM dbo.Xe WHERE MaXe=$vehicleId") -ne 1200000) { throw 'Vehicle edit missing' }

$vn = [datetime]::UtcNow.AddHours(7)
$promotion = @{TenKhuyenMai="QA discount $tag"; MaXe=$vehicleId; KieuGiam='PhanTram'; GiaTri='10';
    BatDau=$vn.AddHours(-1).ToString('yyyy-MM-ddTHH:mm'); KetThuc=$vn.AddHours(1).ToString('yyyy-MM-ddTHH:mm'); HoatDong='true'}
$null = Post '/KhuyenMai/Create' 302 (Http '/KhuyenMai/Create' 200) $promotion
$promotionId = Sql "SELECT MaKhuyenMai FROM dbo.KhuyenMai WHERE TenKhuyenMai='QA discount $tag'"
if (!$promotionId -or (Sql "SELECT GiaBan FROM dbo.v_GiaXeHienTai WHERE MaXe=$vehicleId") -ne 1080000) { throw 'Promotion create/price failed' }
$promotion.GiaTri='15'
$null = Post "/KhuyenMai/Edit/$promotionId" 302 (Http "/KhuyenMai/Edit/$promotionId" 200) $promotion
if ((Sql "SELECT GiaBan FROM dbo.v_GiaXeHienTai WHERE MaXe=$vehicleId") -ne 1020000) { throw 'Promotion edit/price failed' }
$null = Post "/KhuyenMai/Delete/$promotionId" 302 (Http "/KhuyenMai/Delete/$promotionId" 200) @{}
if ((Sql "SELECT COUNT(*) FROM dbo.KhuyenMai WHERE MaKhuyenMai=$promotionId") -ne 0 -or
    (Sql "SELECT GiaBan FROM dbo.v_GiaXeHienTai WHERE MaXe=$vehicleId") -ne 1200000) { throw 'Promotion delete/price failed' }

$null = Post "/AdminXe/Delete/$vehicleId" 302 (Http "/AdminXe/Delete/$vehicleId" 200) @{}
if ((Sql "SELECT COUNT(*) FROM dbo.Xe WHERE MaXe=$vehicleId") -ne 0) { throw 'Vehicle delete failed' }
$null = Http ($secondUpload.Substring(1)) 404
$null = Http ($variantSecondUpload.Substring(1)) 404
$null = Http ($lastUpload.Substring(1)) 404
'PASS invalid type, signature and size blocked; upload, replacement and final deletion honor references'
$null = Post "/LoaiXe/Delete/$categoryId" 302 (Http "/LoaiXe/Delete/$categoryId" 200) @{}
if ((Sql "SELECT COUNT(*) FROM dbo.LoaiXe WHERE MaLoaiXe=$categoryId") -ne 0) { throw 'Category delete failed' }
'PASS HTTP create/edit/delete vehicle, category and promotion; SQL verifies records and discount price'

$sqlFile = Join-Path (Split-Path $project) 'QuanLyXeDien_HoanChinh.sql'
$demoImages = @([regex]::Matches([IO.File]::ReadAllText($sqlFile), "''([^']+\.(?:jpg|jpeg|png|webp))''") |
 ForEach-Object {$_.Groups[1].Value} | Sort-Object -Unique)
if(!$demoImages.Count){throw 'No DEMO image paths found in the official SQL script'}
foreach($demoImage in $demoImages){$null = Http "/Content/Img/$demoImage" 200}
"PASS HTTP all $($demoImages.Count) distinct official SQL DEMO image paths"

$script:jar=$employeeJar
$null = Http '/KhuyenMai/Index' 403
$script:jar=$customerJar
$null = Http '/AdminXe/Index' 403
$null = Post '/Auth/Account/Logout' 302 (Http '/' 200) @{}
$null = Http '/Bai1/GioHang' 302
'PASS HTTP admin role restrictions and logout clears session'
} finally {
    if (!$proc.HasExited) { Stop-Process -Id $proc.Id; $proc.WaitForExit() }
}
