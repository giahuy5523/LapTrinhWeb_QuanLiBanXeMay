param(
    [string]$Server = 'LAPTOP-V8O0L1BT',
    [string]$Database = 'QuanLyXeDien_TeamQA_ThreeRoles_5a866789a8',
    [ValidateRange(44300,44399)][int]$Port = 44387,
    [switch]$PauseForBrowser
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Web
$expectedServer = 'LAPTOP-V8O0L1BT'
$expectedDatabase = 'QuanLyXeDien_TeamQA_ThreeRoles_5a866789a8'
if ($Server -cne $expectedServer) { throw "Unexpected QA server. Expected $expectedServer." }
if ($Database -cne $expectedDatabase) { throw "Unexpected QA catalog. Expected $expectedDatabase." }

$project = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$tag = [Guid]::NewGuid().ToString('N').Substring(0,12)
$email = "qa.branch.$tag@example.test"
$password = "QaBranch9!$([Guid]::NewGuid().ToString('N'))"
$work = Join-Path ([IO.Path]::GetTempPath()) "GiaHuy-BranchSelection-$tag"
$site = Join-Path $work 'Site'
$base = "https://localhost:$Port"
$probeKey = [Guid]::NewGuid().ToString('N')
$iis = 'C:\Program Files\IIS Express'
$process = $null
$httpReady = $false
$accountCreated = $false
$oldCertificateCallback = [Net.ServicePointManager]::ServerCertificateValidationCallback
$stockRows = @{}
$stockExpected = @{}
$stockChanges = @{}
$cleanupErrors = New-Object System.Collections.Generic.List[string]
$script:results = New-Object System.Collections.Generic.List[string]

$sqlBuilder = [Data.SqlClient.SqlConnectionStringBuilder]::new()
$sqlBuilder['Data Source'] = $Server
$sqlBuilder['Initial Catalog'] = $Database
$sqlBuilder['Integrated Security'] = $true
$sqlBuilder['Encrypt'] = $true
$sqlBuilder['TrustServerCertificate'] = $true
$sqlBuilder['Connect Timeout'] = 10
$sqlBuilder['Application Name'] = 'GiaHuyQA-BranchSelection'
$script:sqlConnectionString = $sqlBuilder.ConnectionString

function Open-QaConnection {
    $connection = [Data.SqlClient.SqlConnection]::new($script:sqlConnectionString)
    $connection.Open()
    $command = $connection.CreateCommand()
    $command.CommandText = "SELECT CONVERT(nvarchar(128), SERVERPROPERTY('ServerName')) + N'|' + DB_NAME() + N'|' + CONVERT(nvarchar(128), (SELECT value FROM sys.extended_properties WHERE class=0 AND name=N'QuanLyXeDienSchemaVersion'))"
    if ($command.ExecuteScalar() -cne "$Server|$Database|QA04") {
        $connection.Dispose()
        throw 'SQL identity check failed; expected the approved QA04 catalog.'
    }
    return $connection
}

function Get-QaTable([string]$query, [hashtable]$parameters = @{}) {
    $connection = Open-QaConnection
    try {
        $command = $connection.CreateCommand()
        $command.CommandText = $query
        foreach ($name in $parameters.Keys) { [void]$command.Parameters.AddWithValue("@$name", $parameters[$name]) }
        $adapter = [Data.SqlClient.SqlDataAdapter]::new($command)
        $table = [Data.DataTable]::new()
        [void]$adapter.Fill($table)
        $adapter.Dispose()
        return ,$table
    }
    finally { $connection.Dispose() }
}

function Get-QaScalar([string]$query, [hashtable]$parameters = @{}) {
    $connection = Open-QaConnection
    try {
        $command = $connection.CreateCommand()
        $command.CommandText = $query
        foreach ($name in $parameters.Keys) { [void]$command.Parameters.AddWithValue("@$name", $parameters[$name]) }
        return $command.ExecuteScalar()
    }
    finally { $connection.Dispose() }
}

function Invoke-QaNonQuery([string]$query, [hashtable]$parameters = @{}, [switch]$SkipEfProbe) {
    if (-not $SkipEfProbe) { Assert-EfSite }
    $connection = Open-QaConnection
    try {
        $transaction = $connection.BeginTransaction()
        try {
            $command = $connection.CreateCommand()
            $command.Transaction = $transaction
            $command.CommandText = $query
            foreach ($name in $parameters.Keys) { [void]$command.Parameters.AddWithValue("@$name", $parameters[$name]) }
            $count = $command.ExecuteNonQuery()
            $transaction.Commit()
            return $count
        }
        catch { $transaction.Rollback(); throw }
        finally { $transaction.Dispose() }
    }
    finally { $connection.Dispose() }
}

function Set-TestStock([int]$variant, [int]$branch, [int]$physical, [int]$expectedPhysical) {
    $stockKey = "$branch|$variant"
    $original = $stockRows[$stockKey]
    if ($null -eq $original) { throw "No snapshotted stock row for branch $branch, variant $variant." }
    $count = Invoke-QaNonQuery @'
UPDATE dbo.TonKho
SET SoLuongTon=@physical
WHERE MaChiNhanh=@branch AND MaBienThe=@variant
  AND SoLuongTon=@expected AND SoLuongGiu=@held;
'@ @{physical=$physical;branch=$branch;variant=$variant;expected=$expectedPhysical;held=[int]$original.SoLuongGiu}
    if ($count -ne 1) { throw "Guarded stock update failed for branch $branch, variant $variant." }
    $stockExpected[$stockKey] = $physical
    $stockChanges[$stockKey] = $true
}

function Assert-EfSite {
    if (-not $httpReady) { throw 'IIS Express EF identity has not passed preflight.' }
    $response = Invoke-WebRequestLocal ("/__qaCatalog.aspx?key=" + $probeKey)
    $expected = "$Server|$Database|QA04"
    if ($response.StatusCode -ne 200 -or $response.Body -cne $expected) {
        throw "IIS Express EF identity mismatch before write. Expected '$expected'."
    }
}

function Invoke-WebRequestLocal([string]$path, [Net.CookieContainer]$cookies = $null, [hashtable]$form = $null) {
    if ($path -match '^https?://' -and ([uri]$path).Host -cne 'localhost') { throw 'QA HTTP runner refuses non-local URLs.' }
    $uri = if ($path -match '^https?://') { [uri]$path } else { [uri]::new([uri]$base, $path) }
    if ($uri.Host -cne 'localhost') { throw 'QA HTTP runner refuses non-local hosts.' }
    $request = [Net.HttpWebRequest]::Create($uri)
    $request.Method = if ($null -eq $form) { 'GET' } else { 'POST' }
    $request.AllowAutoRedirect = $false
    $request.CookieContainer = if ($null -eq $cookies) { [Net.CookieContainer]::new() } else { $cookies }
    $request.Proxy = $null
    $request.Timeout = 30000
    if ($null -ne $form) {
        $request.ContentType = 'application/x-www-form-urlencoded; charset=utf-8'
        $encoded = ($form.Keys | ForEach-Object {
            [Net.WebUtility]::UrlEncode([string]$_) + '=' + [Net.WebUtility]::UrlEncode([string]$form[$_])
        }) -join '&'
        $bytes = [Text.Encoding]::UTF8.GetBytes($encoded)
        $request.ContentLength = $bytes.Length
        $stream = $request.GetRequestStream()
        try { $stream.Write($bytes,0,$bytes.Length) } finally { $stream.Dispose() }
    }
    $response = $null
    try { $response = $request.GetResponse() }
    catch [Net.WebException] {
        if ($null -eq $_.Exception.Response) { throw }
        $response = $_.Exception.Response
    }
    try {
        $reader = [IO.StreamReader]::new($response.GetResponseStream(), [Text.Encoding]::UTF8)
        try { $body = $reader.ReadToEnd() } finally { $reader.Dispose() }
        return [pscustomobject]@{ StatusCode=[int]$response.StatusCode; Location=[string]$response.Headers['Location']; Body=$body }
    }
    finally { $response.Dispose() }
}

function Write-Pass([string]$name) {
    $message = "PASS $name"
    $script:results.Add($message)
    Write-Output $message
}

function Assert-Status($response, [int]$expected, [string]$name) {
    if ($response.StatusCode -ne $expected) { throw "$name expected HTTP $expected, got $($response.StatusCode)." }
}

function Submit-Form([Net.CookieContainer]$cookies, [string]$path, $page, [hashtable]$form, [int]$expectedStatus=302) {
    Assert-EfSite
    $pageBody = if ($page -is [string]) { $page } else { [string]$page.Body }
    $token = [regex]::Match($pageBody, 'name="__RequestVerificationToken"[^>]+value="([^"]+)"')
    if (-not $token.Success) {
        $customerForm = $pageBody -match 'id="detail-add-cart"'
        $loginLink = $pageBody -match 'id="detail-login-link"'
        $genericToken = $pageBody -match '__RequestVerificationToken'
        throw "Missing anti-forgery token for $path (customer form=$customerForm; anonymous login link=$loginLink; any token markup=$genericToken)."
    }
    $form['__RequestVerificationToken'] = [Net.WebUtility]::HtmlDecode($token.Groups[1].Value)
    $response = Invoke-WebRequestLocal $path $cookies $form
    Assert-Status $response $expectedStatus "POST $path"
    return $response
}

function Get-CartSnapshot {
    $table = Get-QaTable @'
SELECT g.MaChiNhanh,c.MaBienThe,c.SoLuong
FROM dbo.GioHang g
LEFT JOIN dbo.ChiTietGioHang c ON c.MaGioHang=g.MaGioHang
JOIN dbo.NguoiDung n ON n.MaNguoiDung=g.MaNguoiDung
WHERE n.EmailChuan=@email
ORDER BY c.MaBienThe;
'@ @{email=$email}
    if ($table.Rows.Count -eq 0) { return 'NO_CART' }
    $parts = New-Object System.Collections.Generic.List[string]
    foreach ($row in $table.Rows) {
        $line = if ($row.IsNull('MaBienThe')) { 'EMPTY' } else { "$($row.MaBienThe):$($row.SoLuong)" }
        $parts.Add("$($row.MaChiNhanh)|$line")
    }
    return ($parts -join ';')
}

function Assert-Contains([string]$text, [string]$expected, [string]$name) {
    if (-not $text.Contains($expected)) { throw "$name did not contain expected text: $expected" }
}

function Get-Detail([Net.CookieContainer]$cookies, [int]$vehicleId, [int]$branch, [int]$variant) {
    $path = "/Xe/viper?maChiNhanh=$branch&maBienThe=$variant"
    $response = Invoke-WebRequestLocal $path $cookies
    Assert-Status $response 200 "GET $path"
    return $response
}

function Test-SelectedBranchAndColor([string]$html, [int]$branch, [int]$variant, [string]$name) {
    if ($html -notmatch ('<option\b(?=[^>]*value="' + $branch + '")(?=[^>]*selected="selected")[^>]*>')) { throw "$name did not select the requested branch." }
    if ($html -notmatch ('<input\b(?=[^>]*name="maBienThe")(?=[^>]*value="' + $variant + '")(?=[^>]*checked="checked")[^>]*>')) { throw "$name did not select the requested color." }
}

try {
    [Net.ServicePointManager]::ServerCertificateValidationCallback = { $true }
    $identity = Get-QaTable "SELECT CONVERT(nvarchar(128),SERVERPROPERTY('ServerName')) AS ServerName, DB_NAME() AS CatalogName, CONVERT(nvarchar(128),(SELECT value FROM sys.extended_properties WHERE class=0 AND name=N'QuanLyXeDienSchemaVersion')) AS SchemaMarker, ORIGINAL_LOGIN() AS LoginName" 
    if ($identity.Rows.Count -ne 1 -or $identity.Rows[0].ServerName -cne $Server -or $identity.Rows[0].CatalogName -cne $Database -or $identity.Rows[0].SchemaMarker -cne 'QA04') { throw 'Independent SQL preflight failed.' }
    Write-Output "PASS independent SQL server/catalog/marker: $Server | $Database | QA04"

    $fixture = Get-QaTable @'
SELECT c.MaChiNhanh,c.TenChiNhanh,b.MaBienThe,m.TenMau,t.SoLuongTon,t.SoLuongGiu,v.SoLuongCoTheBan
FROM dbo.TonKho t
JOIN dbo.v_TonKhoKhaDung v ON v.MaChiNhanh=t.MaChiNhanh AND v.MaBienThe=t.MaBienThe
JOIN dbo.BienTheXe b ON b.MaBienThe=t.MaBienThe
JOIN dbo.MauSac m ON m.MaMau=b.MaMau
JOIN dbo.Xe x ON x.MaXe=b.MaXe
JOIN dbo.ChiNhanh c ON c.MaChiNhanh=t.MaChiNhanh
WHERE x.Slug=N'viper' AND c.HoatDong=1
  AND ((c.TenChiNhanh=N'Chi nhánh Demo A' AND m.TenMau IN (N'Đỏ đen',N'Đen',N'Trắng'))
    OR (c.TenChiNhanh=N'Chi nhánh Demo B' AND m.TenMau IN (N'Đỏ đen',N'Đen',N'Trắng')));
'@
    $branchA = [int](($fixture.Rows | Where-Object TenChiNhanh -eq 'Chi nhánh Demo A' | Select-Object -First 1).MaChiNhanh)
    $branchB = [int](($fixture.Rows | Where-Object TenChiNhanh -eq 'Chi nhánh Demo B' | Select-Object -First 1).MaChiNhanh)
    if (-not $branchA -or -not $branchB) { throw 'Active Demo A and Demo B branches were not found.' }
    $variantIds = @{}
    foreach ($colorName in 'Đỏ đen','Đen','Trắng') {
        $rows = @($fixture.Rows | Where-Object TenMau -eq $colorName)
        if ($rows.Count -ne 2) { throw "Expected a row for $colorName at both active test branches." }
        $variantIds[$colorName] = [int]$rows[0].MaBienThe
        if (@($rows | Where-Object { [int]$_.MaBienThe -ne $variantIds[$colorName] }).Count -ne 0) { throw "Variant mismatch across branches for $colorName." }
        foreach ($row in $rows) {
            $stockKey = "$([int]$row.MaChiNhanh)|$([int]$row.MaBienThe)"
            $stockRows[$stockKey] = [pscustomobject]@{ MaChiNhanh=[int]$row.MaChiNhanh; MaBienThe=[int]$row.MaBienThe; SoLuongTon=[int]$row.SoLuongTon; SoLuongGiu=[int]$row.SoLuongGiu }
            $stockExpected[$stockKey] = [int]$row.SoLuongTon
        }
    }
    $red = $variantIds['Đỏ đen']; $black = $variantIds['Đen']; $white = $variantIds['Trắng']
    $redA = $stockRows["$branchA|$red"]; $redB = $stockRows["$branchB|$red"]; $whiteB = $stockRows["$branchB|$white"]
    foreach ($row in @($redA,$redB,$whiteB)) { if ($row.SoLuongGiu -ne 0) { throw 'Selected temporary stock fixture has held units; refusing to alter it.' } }
    if ($redA.SoLuongTon -lt 1 -or $redB.SoLuongTon -lt 3 -or $whiteB.SoLuongTon -lt 1) { throw 'Selected test inventory cannot safely supply the temporary fixture.' }
    $vehicleId = [int](Get-QaScalar "SELECT MaXe FROM dbo.Xe WHERE Slug=N'viper'")
    if (-not $vehicleId) { throw 'VIPER fixture not found.' }
    Write-Output ("Fixture snapshot: A-red={0}/{1}, B-red={2}/{3}, A-white={4}/{5}, B-white={6}/{7}; held quantities verified zero on rows to be staged." -f $redA.SoLuongTon,$redA.SoLuongGiu,$redB.SoLuongTon,$redB.SoLuongGiu,$stockRows["$branchA|$white"].SoLuongTon,$stockRows["$branchA|$white"].SoLuongGiu,$whiteB.SoLuongTon,$whiteB.SoLuongGiu)

    New-Item -ItemType Directory -Path $site -Force | Out-Null
    foreach ($folder in 'bin','Views','Content','Scripts') { Copy-Item -LiteralPath (Join-Path $project $folder) -Destination $site -Recurse }
    foreach ($file in 'Web.config','Global.asax') { Copy-Item -LiteralPath (Join-Path $project $file) -Destination $site }
    [xml]$configuration = Get-Content -LiteralPath (Join-Path $project 'ConnectionStrings.example.config') -Raw
    $connectionEntry = $configuration.SelectSingleNode("/connectionStrings/add[@name='QuanLyXeDienEntities']")
    if ($null -eq $connectionEntry) { throw 'ConnectionStrings.example.config does not contain QuanLyXeDienEntities.' }
    $template = $connectionEntry.GetAttribute('connectionString')
    $prefix = $template.Substring(0,$template.IndexOf('provider connection string=',[StringComparison]::OrdinalIgnoreCase))
    $provider = "Data Source=$Server;Initial Catalog=$Database;Integrated Security=True;MultipleActiveResultSets=True;Encrypt=True;TrustServerCertificate=True;Application Name=GiaHuyQA-BranchSelection"
    $connectionEntry.SetAttribute('connectionString',$prefix + 'provider connection string="' + $provider + '"')
    $configuration.Save((Join-Path $site 'ConnectionStrings.config'))

    $probe = @"
<%@ Page Language="C#" %>
<%@ Import Namespace="System.Linq" %>
<%@ Import Namespace="LapTrinhWeb_QuanLiBanXeMay.Models" %>
<script runat="server">
protected void Page_Load(object sender, EventArgs e) {
 if (!Request.IsLocal || Request.QueryString["key"] != "$probeKey") { Response.StatusCode=404; return; }
 using (var db=new QuanLyXeDienEntities()) {
  Response.ContentType="text/plain";
  Response.Write(db.Database.SqlQuery<string>(@"SELECT CONVERT(nvarchar(128),SERVERPROPERTY('ServerName'))+N'|'+DB_NAME()+N'|'+CONVERT(nvarchar(128),(SELECT value FROM sys.extended_properties WHERE class=0 AND name=N'QuanLyXeDienSchemaVersion'))").Single());
 }
}
</script>
"@
    Set-Content -LiteralPath (Join-Path $site '__qaCatalog.aspx') -Value $probe -Encoding Ascii
    [xml]$hostConfig = Get-Content -LiteralPath "$iis\config\templates\PersonalWebServer\applicationhost.config" -Raw
    $siteNode = $hostConfig.SelectSingleNode('/configuration/system.applicationHost/sites/site')
    if ($null -eq $siteNode) { throw 'IIS Express template site missing.' }
    $siteNode.SelectSingleNode('application/virtualDirectory').SetAttribute('physicalPath',$site)
    $binding = $siteNode.SelectSingleNode('bindings/binding')
    $binding.SetAttribute('protocol','https')
    $binding.SetAttribute('bindingInformation',"*:${Port}:localhost")
    $hostPath = Join-Path $work 'applicationhost.config'
    $hostConfig.Save($hostPath)
    $process = Start-Process "$iis\iisexpress.exe" -ArgumentList @("/config:`"$hostPath`"",('/site:' + $siteNode.GetAttribute('name')),'/systray:false') -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $work 'iis.out') -RedirectStandardError (Join-Path $work 'iis.err')
    $ready = $false
    for ($attempt=0; $attempt -lt 25 -and -not $ready; $attempt++) {
        try {
            $probeResult = Invoke-WebRequestLocal "/__qaCatalog.aspx?key=$probeKey"
            $ready = $probeResult.StatusCode -eq 200 -and $probeResult.Body -ceq "$Server|$Database|QA04" -and -not $process.HasExited
        }
        catch { Start-Sleep -Milliseconds 800 }
    }
    if (-not $ready) { throw 'IIS Express EF probe did not verify the approved server/catalog/QA04 marker.' }
    $httpReady = $true
    Write-Output "PASS IIS Express EF server/catalog/marker: $Server | $Database | QA04"

    Set-TestStock $red $branchA 0 $redA.SoLuongTon
    Set-TestStock $red $branchB 3 $redB.SoLuongTon
    Set-TestStock $white $branchB 0 $whiteB.SoLuongTon
    $stockView = Get-QaTable "SELECT MaChiNhanh,MaBienThe,SoLuongTon,SoLuongGiu,SoLuongCoTheBan FROM dbo.v_TonKhoKhaDung WHERE (MaChiNhanh=@a AND MaBienThe=@red) OR (MaChiNhanh=@b AND MaBienThe IN (@red,@white))" @{a=$branchA;b=$branchB;red=$red;white=$white}
    if ([int]($stockView.Rows | Where-Object { [int]$_.MaChiNhanh -eq $branchA -and [int]$_.MaBienThe -eq $red } | Select-Object -First 1).SoLuongCoTheBan -ne 0 -or
        [int]($stockView.Rows | Where-Object { [int]$_.MaChiNhanh -eq $branchB -and [int]$_.MaBienThe -eq $red } | Select-Object -First 1).SoLuongCoTheBan -ne 3) { throw 'Staged A-red/B-red inventory does not match fixture.' }

    $guest = [Net.CookieContainer]::new()
    $detailA = Get-Detail $guest $vehicleId $branchA $red
    $detailB = Get-Detail $guest $vehicleId $branchB $red
    Assert-Contains ([Net.WebUtility]::HtmlDecode($detailA.Body)) 'Chi nhánh Demo A' 'Branch A detail'
    Assert-Contains ([Net.WebUtility]::HtmlDecode($detailA.Body)) 'Hết hàng · 0 xe khả dụng' 'A red stock display'
    Assert-Contains ([Net.WebUtility]::HtmlDecode($detailB.Body)) 'Chi nhánh Demo B' 'Branch B detail'
    Assert-Contains ([Net.WebUtility]::HtmlDecode($detailB.Body)) 'Khả dụng: 3 xe' 'B red stock display'
    Test-SelectedBranchAndColor $detailA.Body $branchA $red 'A red detail'
    Test-SelectedBranchAndColor $detailB.Body $branchB $red 'B red detail'
    $noBranch = Invoke-WebRequestLocal '/Xe/viper' $guest
    Assert-Status $noBranch 200 'GET detail with no branch selected'
    Assert-Contains ([Net.WebUtility]::HtmlDecode($noBranch.Body)) 'Chọn chi nhánh để xem số xe có thể mua' 'No-branch prompt'
    Write-Pass 'A red is unavailable while B red has exactly 3 available units; GET selects the requested branch/color'
    $detailBlack = Get-Detail $guest $vehicleId $branchA $black
    Test-SelectedBranchAndColor $detailBlack.Body $branchA $black 'A black detail'
    $blackBaseline = $stockRows["$branchA|$black"]
    $blackAvailable = $blackBaseline.SoLuongTon - $blackBaseline.SoLuongGiu
    Assert-Contains ([Net.WebUtility]::HtmlDecode($detailBlack.Body)) "Khả dụng: $blackAvailable xe" 'A black stock display'
    Write-Pass 'GET color change selects black and shows its branch-specific available count'
    $badBranch = Invoke-WebRequestLocal "/Xe/viper?maChiNhanh=999999&maBienThe=$red" $guest
    Assert-Status $badBranch 200 'GET invalid branch'
    Assert-Contains ([Net.WebUtility]::HtmlDecode($badBranch.Body)) 'không tồn tại hoặc đã ngừng hoạt động' 'Invalid branch notice'
    Write-Pass 'Invalid branch is rejected with an explanatory notice and does not select an unsupported branch'

    $register = Invoke-WebRequestLocal '/Auth/Account/Register' $guest
    Assert-Status $register 200 'GET registration'
    $registered = Submit-Form $guest '/Auth/Account/Register' $register @{HoTen="QA Branch $tag";Email=$email;MatKhau=$password;NhapLaiMatKhau=$password}
    $accountCreated = ([int](Get-QaScalar 'SELECT COUNT(*) FROM dbo.NguoiDung WHERE EmailChuan=@email' @{email=$email}) -eq 1)
    $registrationTarget = [uri]::new([uri]$base,$registered.Location)
    if ($registrationTarget.Host -cne 'localhost') { throw 'Registration attempted to redirect outside the local QA site.' }
    if (-not $accountCreated) { throw 'HTTP registration did not create the uniquely marked fixture account.' }
    $roleCount = Get-QaScalar "SELECT COUNT(*) FROM dbo.NguoiDung n JOIN dbo.VaiTro r ON r.MaVaiTro=n.MaVaiTro WHERE n.EmailChuan=@email AND n.HoatDong=1 AND r.TenVaiTro='KhachHang' AND n.MaChiNhanh IS NULL" @{email=$email}
    if ([int]$roleCount -ne 1) { throw 'HTTP registration fixture is not exactly one active KhachHang.' }

    $detailForLogin = Get-Detail $guest $vehicleId $branchB $red
    $anchor = [regex]::Match($detailForLogin.Body,'<a\b(?=[^>]*id="detail-login-link")[^>]*>')
    if (-not $anchor.Success) { throw 'Anonymous detail has no login link.' }
    $href = [regex]::Match($anchor.Value,'href="([^"]+)"')
    if (-not $href.Success) { throw 'Login link has no href.' }
    $loginUri = [uri]::new([uri]$base,[Net.WebUtility]::HtmlDecode($href.Groups[1].Value))
    $returnUrl = [Web.HttpUtility]::ParseQueryString($loginUri.Query)['returnUrl']
    if ([string]::IsNullOrWhiteSpace($returnUrl) -or -not [uri]::IsWellFormedUriString($returnUrl,[UriKind]::Relative)) { throw 'Login link return URL is not internal.' }
    $loginPage = Invoke-WebRequestLocal ($loginUri.PathAndQuery) $guest
    Assert-Status $loginPage 200 'GET login from detail link'
    $loginPost = Submit-Form $guest '/Auth/Account/Login' $loginPage @{Email=$email;MatKhau=$password;ReturnUrl=$returnUrl}
    if ($loginPost.Location -notmatch '/Auth/Account/CompleteLogin') { throw 'Login did not redirect through CompleteLogin.' }
    $completedLogin = Invoke-WebRequestLocal $loginPost.Location $guest
    Assert-Status $completedLogin 302 'GET CompleteLogin'
    $returnTarget = [uri]::new([uri]$base,$completedLogin.Location)
    if ($returnTarget.Host -cne 'localhost') { throw 'CompleteLogin attempted to redirect outside the local site.' }
    $returnedQuery = [Web.HttpUtility]::ParseQueryString($returnTarget.Query)
    Write-Output "Observed safe login return target: $($returnTarget.AbsolutePath)$($returnTarget.Query)"
    $returnedVehicleId = 0
    if (-not [int]::TryParse($returnedQuery['id'],[ref]$returnedVehicleId)) {
        $routeId = [regex]::Match($returnTarget.AbsolutePath,'/Bai1/ChiTietXe/(\d+)/?$')
        if ($routeId.Success) { $returnedVehicleId = [int]$routeId.Groups[1].Value }
    }
    if ($returnTarget.AbsolutePath -notmatch '^/(?:Xe/viper|Bai1/ChiTietXe(?:/\d+)?)/?$' -or $returnedVehicleId -ne $vehicleId -or [int]$returnedQuery['maBienThe'] -ne $red -or [int]$returnedQuery['maChiNhanh'] -ne $branchB) { throw 'Login return did not preserve vehicle, selected color, and branch.' }
    $returnedPage = Invoke-WebRequestLocal ($returnTarget.PathAndQuery) $guest
    Assert-Status $returnedPage 200 'GET returned vehicle detail'
    Test-SelectedBranchAndColor $returnedPage.Body $branchB $red 'Login returned detail'
    if ($returnedPage.Body -notmatch 'id="detail-add-cart"') { throw 'Login completed but the returned detail page did not render the customer add-to-cart form.' }
    Write-Pass 'HTTP registration/login returns to the same vehicle, color, and branch'

    $detailAWhite = Get-Detail $guest $vehicleId $branchA $white
    $snapshotBeforeGet = Get-CartSnapshot
    foreach ($path in @("/Xe/viper?maChiNhanh=$branchA&maBienThe=$red","/Xe/viper?maChiNhanh=$branchB&maBienThe=$red","/Xe/viper?maChiNhanh=$branchA&maBienThe=$black",'/Bai1/GioHang')) {
        $get = Invoke-WebRequestLocal $path $guest
        Assert-Status $get 200 "GET $path"
    }
    if ((Get-CartSnapshot) -cne $snapshotBeforeGet) { throw 'GET detail/cart browsing changed the customer cart.' }
    Write-Pass 'GET detail across colors/branches and GET cart leave the fixture cart unchanged'

    $addWhiteA = Submit-Form $guest '/Bai1/Them' $detailAWhite.Body @{maBienThe=$white;maXe=$vehicleId;maChiNhanh=$branchA;soLuong=1;xacNhanDoiChiNhanh='false'}
    if ((Get-CartSnapshot) -notmatch "^$branchA\|${white}:1$") { throw 'Adding from detail did not create exactly the expected A-branch cart line.' }
    Write-Pass 'Add from vehicle detail stores one selected variant at the chosen branch'

    $detailRedB = Get-Detail $guest $vehicleId $branchB $red
    $beforeRejected = Get-CartSnapshot
    $unconfirmed = Submit-Form $guest '/Bai1/Them' $detailRedB.Body @{maBienThe=$red;maXe=$vehicleId;maChiNhanh=$branchB;soLuong=1;xacNhanDoiChiNhanh='false'}
    if ($unconfirmed.Location -notmatch 'ChiTietXe') { throw 'Unconfirmed cross-branch add did not return to the vehicle detail.' }
    if ((Get-CartSnapshot) -cne $beforeRejected) { throw 'Unconfirmed cross-branch add changed cart branch or lines.' }
    $errorPage = Invoke-WebRequestLocal $unconfirmed.Location $guest
    Assert-Contains ([Net.WebUtility]::HtmlDecode($errorPage.Body)) 'Giỏ hàng đang ở chi nhánh khác' 'Cross-branch confirmation message'
    Write-Pass 'Add at B while cart is at A requires explicit confirmation and leaves the cart unchanged'

    $confirmedButShort = Submit-Form $guest '/Bai1/Them' $errorPage.Body @{maBienThe=$red;maXe=$vehicleId;maChiNhanh=$branchB;soLuong=1;xacNhanDoiChiNhanh='true'}
    if ((Get-CartSnapshot) -cne $beforeRejected) { throw 'Insufficient target-branch stock changed the cart.' }
    $shortPage = Invoke-WebRequestLocal $confirmedButShort.Location $guest
    Assert-Contains ([Net.WebUtility]::HtmlDecode($shortPage.Body)) 'không đủ tồn' 'Insufficient target stock notice'
    Write-Pass 'Confirmed branch change with an existing cart line unavailable at B is rejected without partial cart changes'

    $cartPage = Invoke-WebRequestLocal '/Bai1/GioHang' $guest
    Assert-Status $cartPage 200 'GET cart before remove'
    $removeWhite = Submit-Form $guest '/Bai1/Xoa' $cartPage.Body @{maBienThe=$white}
    if ((Get-CartSnapshot) -notmatch "^$branchA\|EMPTY$") { throw 'Removing the only line did not preserve the A cart branch.' }
    $cartPage = Invoke-WebRequestLocal '/Bai1/GioHang' $guest
    $confirmedAdd = Submit-Form $guest '/Bai1/Them' $detailRedB.Body @{maBienThe=$red;maXe=$vehicleId;maChiNhanh=$branchB;soLuong=1;xacNhanDoiChiNhanh='true'}
    if ((Get-CartSnapshot) -notmatch "^$branchB\|${red}:1$") { throw 'Confirmed branch change/add did not atomically replace branch and add the red line.' }
    Write-Pass 'Confirmed A-to-B branch change succeeds when every target-branch cart line is available'

    $cartPage = Invoke-WebRequestLocal '/Bai1/GioHang' $guest
    $addRedAgain = Submit-Form $guest '/Bai1/Them' $cartPage.Body @{maBienThe=$red;maChiNhanh=$branchB;soLuong=2;xacNhanDoiChiNhanh='false'}
    if ((Get-CartSnapshot) -notmatch "^$branchB\|${red}:3$") { throw 'Adding the same color did not aggregate its quantity.' }
    $cartPage = Invoke-WebRequestLocal '/Bai1/GioHang' $guest
    $overAvailable = Submit-Form $guest '/Bai1/Them' $cartPage.Body @{maBienThe=$red;maChiNhanh=$branchB;soLuong=1;xacNhanDoiChiNhanh='false'}
    if ((Get-CartSnapshot) -notmatch "^$branchB\|${red}:3$") { throw 'Over-available aggregate add changed cart quantity.' }
    Write-Pass 'Repeated same-color additions aggregate quantities and server rejects the total above available 3'

    $cartPage = Invoke-WebRequestLocal '/Bai1/GioHang' $guest
    $addBlackFromCart = Submit-Form $guest '/Bai1/Them' $cartPage.Body @{maBienThe=$black;maChiNhanh=$branchB;soLuong=1;xacNhanDoiChiNhanh='false'}
    if ((Get-CartSnapshot) -notmatch "$branchB\|${black}:1") { throw 'Add from cart page did not add the selected black variant.' }
    Write-Pass 'Add from cart page uses the selected branch and variant'

    $snapshotBeforeBrowse = Get-CartSnapshot
    foreach ($path in @("/Xe/viper?maChiNhanh=$branchA&maBienThe=$red","/Xe/viper?maChiNhanh=$branchB&maBienThe=$black","/Xe/viper?maChiNhanh=$branchB&maBienThe=$red",'/Bai1/GioHang')) {
        $get = Invoke-WebRequestLocal $path $guest
        Assert-Status $get 200 "GET $path"
    }
    if ((Get-CartSnapshot) -cne $snapshotBeforeBrowse) { throw 'GET browsing changed branch or cart lines.' }
    Write-Pass 'GET-only branch/color browsing does not mutate the persisted cart'

    $staleDetail = Get-Detail $guest $vehicleId $branchB $red
    Assert-Contains ([Net.WebUtility]::HtmlDecode($staleDetail.Body)) 'Khả dụng: 3 xe' 'Stock before stale-submit check'
    Set-TestStock $red $branchB 2 3
    $stalePost = Submit-Form $guest '/Bai1/Them' $staleDetail.Body @{maBienThe=$red;maXe=$vehicleId;maChiNhanh=$branchB;soLuong=1;xacNhanDoiChiNhanh='false'}
    if ((Get-CartSnapshot) -cne $snapshotBeforeBrowse) { throw 'Stale-stock rejection changed the cart.' }
    $staleError = Invoke-WebRequestLocal $stalePost.Location $guest
    Assert-Contains ([Net.WebUtility]::HtmlDecode($staleError.Body)) 'không vượt tồn khả dụng (2)' 'Stale stock rejection notice'
    Set-TestStock $red $branchB 3 2
    Write-Pass 'Server rechecks stock after page load and rejects a stale over-availability add'

    $externalSession = [Net.CookieContainer]::new()
    $externalLogin = Invoke-WebRequestLocal ('/Auth/Account/Login?returnUrl=' + [Net.WebUtility]::UrlEncode('https://example.invalid/')) $externalSession
    Assert-Status $externalLogin 200 'GET login with external return URL'
    $unsafeLogin = Submit-Form $externalSession '/Auth/Account/Login' $externalLogin @{Email=$email;MatKhau=$password;ReturnUrl='https://example.invalid/'}
    if ($unsafeLogin.Location -notmatch '/Auth/Account/CompleteLogin') { throw 'Login did not pass through CompleteLogin for external-return test.' }
    $externalComplete = Invoke-WebRequestLocal $unsafeLogin.Location $externalSession
    Assert-Status $externalComplete 302 'CompleteLogin external return test'
    $safeTarget = [uri]::new([uri]$base,$externalComplete.Location)
    if ($safeTarget.Host -cne 'localhost' -or $externalComplete.Location -match 'example\.invalid') { throw 'External return URL was not rejected.' }
    Write-Pass 'External return URL is rejected by the HTTP login flow'

    Write-Output "QA IIS Express URL for visual inspection: $base/"
    if ($PauseForBrowser) { [void](Read-Host 'Inspect Chrome desktop and narrow viewport, then press Enter to clean up') }
}
finally {
    $httpReady = $false
    if ($null -ne $process -and -not $process.HasExited) {
        try { Stop-Process -Id $process.Id -Force; $process.WaitForExit() }
        catch { $cleanupErrors.Add('Could not stop this runner IIS Express process.') }
    }

    foreach ($stockKey in @($stockChanges.Keys)) {
        try {
            $row = $stockRows[$stockKey]
            $parts = $stockKey -split '\|'
            $branch = [int]$parts[0]; $variant = [int]$parts[1]
            $currentExpected = [int]$stockExpected[$stockKey]
            $restored = Invoke-QaNonQuery @'
UPDATE dbo.TonKho
SET SoLuongTon=@originalPhysical
WHERE MaChiNhanh=@branch AND MaBienThe=@variant
  AND SoLuongTon=@expectedPhysical AND SoLuongGiu=@originalHeld;
'@ @{originalPhysical=$row.SoLuongTon;branch=$branch;variant=$variant;expectedPhysical=$currentExpected;originalHeld=$row.SoLuongGiu} -SkipEfProbe
            if ($restored -ne 1) { throw 'Stock row no longer matches this test run; manual review required.' }
        }
        catch { $cleanupErrors.Add("Failed to restore test-staged stock row $stockKey.") }
    }
    if ($stockChanges.Count -gt 0 -and $cleanupErrors.Count -eq 0) { Write-Output 'PASS all temporarily staged stock rows restored to their exact baseline values' }

    if ($accountCreated) {
        try {
            $connection = Open-QaConnection
            $transaction = $connection.BeginTransaction()
            try {
                $command = $connection.CreateCommand(); $command.Transaction=$transaction
                $command.CommandText = "IF EXISTS(SELECT 1 FROM dbo.DonHang d JOIN dbo.NguoiDung n ON n.MaNguoiDung=d.MaKhachHang WHERE n.EmailChuan=@email) THROW 51120,N'Test account unexpectedly owns an order; refusing cleanup',1; DELETE c FROM dbo.ChiTietGioHang c JOIN dbo.GioHang g ON g.MaGioHang=c.MaGioHang JOIN dbo.NguoiDung n ON n.MaNguoiDung=g.MaNguoiDung WHERE n.EmailChuan=@email; DELETE g FROM dbo.GioHang g JOIN dbo.NguoiDung n ON n.MaNguoiDung=g.MaNguoiDung WHERE n.EmailChuan=@email; DELETE n FROM dbo.NguoiDung n JOIN dbo.VaiTro r ON r.MaVaiTro=n.MaVaiTro WHERE n.EmailChuan=@email AND r.TenVaiTro='KhachHang'; IF @@ROWCOUNT<>1 THROW 51121,N'Test account cleanup did not affect exactly one customer',1;"
                [void]$command.Parameters.AddWithValue('@email',$email)
                [void]$command.ExecuteNonQuery()
                $transaction.Commit()
                Write-Output 'PASS test-owned customer and cart rows cleaned up; no order was created'
            }
            catch { $transaction.Rollback(); throw }
            finally { $transaction.Dispose() }
            $connection.Dispose()
        }
        catch { $cleanupErrors.Add('Failed to remove the uniquely marked test customer/cart; inspect QA only.') }
    }

    if (Test-Path -LiteralPath $work) {
        $tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
        $resolvedWork = [IO.Path]::GetFullPath($work)
        if ($resolvedWork.StartsWith($tempRoot,[StringComparison]::OrdinalIgnoreCase) -and (Split-Path -Leaf $resolvedWork) -eq "GiaHuy-BranchSelection-$tag") {
            $removed = $false
            for ($attempt=0; $attempt -lt 6 -and -not $removed; $attempt++) {
                try { Remove-Item -LiteralPath $resolvedWork -Recurse -Force -ErrorAction Stop; $removed = $true }
                catch { Start-Sleep -Seconds 1 }
            }
            if (-not $removed -and (Test-Path -LiteralPath $resolvedWork)) { $cleanupErrors.Add('Temporary QA directory remains locked after retries; it was retained for safe manual review.') }
        }
        else { $cleanupErrors.Add('Temporary QA work path failed its safety check and was retained.') }
    }
    [Net.ServicePointManager]::ServerCertificateValidationCallback = $oldCertificateCallback
    $password = $null
    $guest = $null
    $externalSession = $null
    $sqlConnectionString = $null
}

if ($cleanupErrors.Count -gt 0) { throw ($cleanupErrors -join ' ') }
Write-Output ("Completed {0} branch-selection HTTP checks." -f $script:results.Count)
