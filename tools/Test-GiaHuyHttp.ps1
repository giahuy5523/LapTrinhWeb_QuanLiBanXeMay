$ErrorActionPreference='Stop'
$project=(Resolve-Path (Join-Path $PSScriptRoot '..\LapTrinhWeb_QuanLiBanXeMay')).Path
$testRoot=Join-Path $project ('obj\HttpSmoke-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRoot | Out-Null
foreach($folder in @('bin','Views','Content','Scripts')) { Copy-Item -LiteralPath (Join-Path $project $folder) -Destination $testRoot -Recurse }
foreach($file in @('Web.config','ConnectionStrings.config','Global.asax')) { Copy-Item -LiteralPath (Join-Path $project $file) -Destination $testRoot }
$secret=[Guid]::NewGuid().ToString('N')
# Fixture exists only in the ignored copied app, never in the source web root.
$fixture=@'
<%@ Page Language="C#" %><%@ Import Namespace="System.Linq" %><%@ Import Namespace="LapTrinhWeb_QuanLiBanXeMay.Models" %>
<script runat="server">
protected void Page_Load(object sender, EventArgs e) {
 if(!Request.IsLocal || Request.QueryString["key"]!="SECRET") { Response.StatusCode=404; return; }
 using(var db=new QuanLyXeDienEntities()) {
  var role=Request.QueryString["role"];
  var id=(from n in db.NguoiDung join v in db.VaiTro on n.MaVaiTro equals v.MaVaiTro where n.HoatDong && v.TenVaiTro==role select n.MaNguoiDung).First();
  Session["MaNguoiDung"]=id;
  Response.Write("fixture ready");
 }
}
</script>
'@
Set-Content -LiteralPath (Join-Path $testRoot '__fixture.aspx') -Value $fixture.Replace('SECRET',$secret)
$port=49942
$proc=Start-Process -FilePath 'C:\Program Files\IIS Express\iisexpress.exe' -ArgumentList @("/path:$testRoot","/port:$port",'/systray:false') -WindowStyle Hidden -PassThru
$base="http://localhost:$port"
function Check-Page($path,$session,$expected,$text) {
 $r=Invoke-WebRequest -Uri ($base+$path) -WebSession $session -SkipHttpErrorCheck
 if($r.StatusCode -ne $expected -or ($text -and $r.Content -notmatch $text)) { throw "HTTP failed $path status=$($r.StatusCode)" }
 Write-Host "PASS HTTP $expected $path"
 return $r
}
try {
 $ready=$false
 for($i=0;$i -lt 30;$i++) { try { $null=Invoke-WebRequest ($base+'/') -TimeoutSec 3; $ready=$true; break } catch { Start-Sleep -Milliseconds 500 } }
 if(!$ready) { throw 'IIS test host not ready' }
 $anon=[Microsoft.PowerShell.Commands.WebRequestSession]::new()
 $null=Check-Page '/' $anon 200 'KHUYẾN MÃI SẬP SÀN'
 $null=Check-Page '/Bai1/Index' $anon 200 'KHUYẾN MÃI SẬP SÀN'
 $null=Check-Page '/Bai1/GioHang' $anon 401 $null
 foreach($role in @('KhachHang','NhanVien','QuanTriVien')) {
  $s=[Microsoft.PowerShell.Commands.WebRequestSession]::new()
  $null=Invoke-WebRequest "$base/__fixture.aspx?key=$secret&role=$role" -WebSession $s
  $null=Check-Page '/Bai1/DonHang' $s 200 'Đơn hàng|đơn hàng'
  $null=Check-Page '/Bai1/ChiTiet/1' $s 200 'Lịch sử đơn hàng'
  if($role -eq 'KhachHang') {
   $null=Check-Page '/Bai1/GioHang' $s 200 'Xe đã chọn'
   $null=Check-Page '/Bai1/DoanhThu' $s 403 $null
  } else {
   $revenuePath='/Bai1/DoanhThu?tuNgay=2026-01-01'+[char]38+'denNgay=2026-12-31'
   $null=Check-Page $revenuePath $s 200 'Doanh thu xe'
  }
 }
 $r=Invoke-WebRequest "$base/Bai1/Them" -Method Post -Body @{maBienThe=1;soLuong=1;maChiNhanh=1} -SkipHttpErrorCheck
 if($r.StatusCode -ne 400) { throw "Expected CSRF 400, got $($r.StatusCode)" }
 Write-Output 'PASS HTTP 400 POST without anti-forgery token'
} finally {
 if(!$proc.HasExited) { Stop-Process -Id $proc.Id; $proc.WaitForExit() }
 $resolved=(Resolve-Path -LiteralPath $testRoot).Path
 $allowed=(Join-Path $project 'obj')+[IO.Path]::DirectorySeparatorChar
 if(!$resolved.StartsWith($allowed,[StringComparison]::OrdinalIgnoreCase)) { throw 'Refuse cleanup outside test directory' }
 Get-Process -Name VBCSCompiler -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($resolved+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase) } | ForEach-Object { Stop-Process -Id $_.Id; $_.WaitForExit() }
 Remove-Item -LiteralPath $resolved -Recurse -Force
}


