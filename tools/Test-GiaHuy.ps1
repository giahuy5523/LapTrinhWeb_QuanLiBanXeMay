param([Parameter(Mandatory=$true)][string]$Database)

$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'GiaHuyTestDatabase.ps1')
$project=Join-Path $PSScriptRoot '..\LapTrinhWeb_QuanLiBanXeMay'
$connection=New-GiaHuyTestConnection $project $Database
$bin=Join-Path $project 'bin'
$exe=Join-Path $bin 'Test-GiaHuy.exe'
$refs=@('System.dll','System.Core.dll','System.Web.dll','System.Data.dll','System.Transactions.dll','System.ComponentModel.DataAnnotations.dll',"$bin\System.Web.Mvc.dll","$bin\EntityFramework.dll","$bin\LapTrinhWeb_QuanLiBanXeMay.dll")
$args=@('/nologo','/target:exe',"/out:$exe") + ($refs | ForEach-Object { "/reference:$_" }) + @("$PSScriptRoot\Test-GiaHuy.cs")
& 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe' @args
if ($LASTEXITCODE -ne 0) { throw 'Test compilation failed' }
$config=[xml]'<configuration><startup><supportedRuntime version="v4.0" sku=".NETFramework,Version=v4.8" /></startup></configuration>'
[void]$config.configuration.AppendChild($config.ImportNode($connection.DocumentElement,$true))
$config.Save("$exe.config")
& $exe $Database
if ($LASTEXITCODE -ne 0) { throw 'Integration tests failed' }
