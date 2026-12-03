param(
    [string]$Server = 'LAPTOP-V8O0L1BT',
    [string]$Database = 'QuanLyXeDien_TeamQA_ThreeRoles_5a866789a8'
)

$ErrorActionPreference = 'Stop'

$expectedServer = 'LAPTOP-V8O0L1BT'
$expectedDatabase = 'QuanLyXeDien_TeamQA_ThreeRoles_5a866789a8'
if ($Server -cne $expectedServer) { throw "Unexpected SQL Server. Expected $expectedServer." }
if ($Database -cne $expectedDatabase) { throw "Unexpected catalog. Expected $expectedDatabase." }

$credential = Get-Credential -UserName '' -Message 'Enter the QA SQL login and password (do not use sa).'
if ($null -eq $credential -or [string]::IsNullOrWhiteSpace($credential.UserName)) {
    throw 'A dedicated QA SQL login is required; sa is not allowed.'
}
if ($credential.UserName -ieq 'sa') { throw 'sa is prohibited for this read-only runner.' }

$passwordPointer = [IntPtr]::Zero
$connection = $null
try {
    $passwordPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($credential.Password)
    $plainPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordPointer)

    $builder = [System.Data.SqlClient.SqlConnectionStringBuilder]::new()
    $builder['Data Source'] = $Server
    $builder['Initial Catalog'] = $Database
    $builder['User ID'] = $credential.UserName
    $builder['Password'] = $plainPassword
    $builder['Encrypt'] = $true
    $builder['TrustServerCertificate'] = $true
    $builder['Connect Timeout'] = 10
    $builder['Application Name'] = 'GiaHuyQA-ReadOnly-Preflight'
    $connection = [System.Data.SqlClient.SqlConnection]::new($builder.ConnectionString)
    $connection.Open()

    $command = $connection.CreateCommand()
    $command.CommandText = @'
SET NOCOUNT ON;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
IF CONVERT(nvarchar(128), SERVERPROPERTY('ServerName')) <> @ExpectedServer
    THROW 51100, N'Connected SQL Server does not match the approved instance.', 1;
IF DB_NAME() <> @ExpectedDatabase
    THROW 51101, N'Connected catalog does not match the approved QA catalog.', 1;

SELECT
    CONVERT(nvarchar(128), SERVERPROPERTY('ServerName')) AS ServerName,
    DB_NAME() AS CatalogName,
    ORIGINAL_LOGIN() AS OriginalLogin,
    CURRENT_USER AS CurrentDatabaseUser,
    CONVERT(nvarchar(128), ep.value) AS SchemaMarker
FROM sys.extended_properties ep
WHERE ep.class = 0 AND ep.name = N'QuanLyXeDienSchemaVersion';

SELECT d.MaDonHang, d.MaChiNhanh, d.TrangThai, tt.TrangThai AS TrangThaiThanhToan, d.NgayDat
FROM dbo.DonHang d
LEFT JOIN dbo.ThanhToan tt ON tt.MaDonHang = d.MaDonHang
WHERE d.MaDonHang IN (7, 8)
ORDER BY d.MaDonHang;

SELECT t.MaChiNhanh, t.MaBienThe, t.SoLuongTon, t.SoLuongGiu,
       t.SoLuongCoTheBan
FROM dbo.v_TonKhoKhaDung t
WHERE EXISTS (
    SELECT 1
    FROM dbo.ChiTietDonHang cd
    JOIN dbo.DonHang dh ON dh.MaDonHang = cd.MaDonHang
    WHERE cd.MaDonHang IN (7, 8) AND cd.MaBienThe = t.MaBienThe
      AND dh.MaChiNhanh = t.MaChiNhanh
)
ORDER BY t.MaChiNhanh, t.MaBienThe;
'@
    $command.Parameters.Add('@ExpectedServer', [System.Data.SqlDbType]::NVarChar, 128).Value = $expectedServer
    $command.Parameters.Add('@ExpectedDatabase', [System.Data.SqlDbType]::NVarChar, 128).Value = $expectedDatabase
    $command.CommandTimeout = 15

    $reader = $command.ExecuteReader()
    try {
        foreach ($resultName in 'Connection and marker', 'Orders 7 and 8', 'Related available inventory') {
            "--- $resultName ---"
            $table = [System.Data.DataTable]::new()
            $table.Load($reader)
            if ($table.Rows.Count -eq 0) { '(no rows)' }
            else { $table | Format-Table -AutoSize | Out-String }
        }
    }
    finally { $reader.Dispose() }
}
finally {
    if ($null -ne $connection) { $connection.Dispose() }
    if ($passwordPointer -ne [IntPtr]::Zero) {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($passwordPointer)
    }
    if ($null -ne $credential) { $credential.Password.Dispose() }
    $plainPassword = $null
}
