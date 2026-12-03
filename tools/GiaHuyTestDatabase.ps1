function New-GiaHuyTestConnection($Project, [string]$Database, [string]$Server = 'LAPTOP-V8O0L1BT') {
    if ($Database -cnotmatch '\AQuanLyXeDien_TeamQA_[A-Za-z0-9_]+\z') {
        throw 'Specify an existing, disposable local database named QuanLyXeDien_TeamQA_*.'
    }
    if ($Server -cne 'LAPTOP-V8O0L1BT') {
        throw 'Specify the verified local QA SQL Server instance.'
    }

    [xml]$config = Get-Content -LiteralPath (Join-Path $Project 'ConnectionStrings.example.config') -Raw
    $entry = $config.SelectSingleNode("/connectionStrings/add[@name='QuanLyXeDienEntities']")
    $template = $entry.GetAttribute('connectionString')
    $provider = "Data Source=$Server;Initial Catalog=$Database;Integrated Security=True;MultipleActiveResultSets=True;Encrypt=True;TrustServerCertificate=True;Application Name=GiaHuyQA"
    $prefix = $template.Substring(0, $template.IndexOf('provider connection string=', [StringComparison]::OrdinalIgnoreCase))
    $entry.SetAttribute('connectionString', $prefix + 'provider connection string="' + $provider + '"')
    return $config
}
