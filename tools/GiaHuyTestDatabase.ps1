function New-GiaHuyTestConnection($Project, [string]$Database) {
    if ($Database -cnotmatch '\AQuanLyXeDien_TeamQA_[A-Za-z0-9_]+\z') {
        throw 'Specify an existing, disposable local database named QuanLyXeDien_TeamQA_*.'
    }

    [xml]$config = Get-Content -LiteralPath (Join-Path $Project 'ConnectionStrings.example.config') -Raw
    $entry = $config.SelectSingleNode("/connectionStrings/add[@name='QuanLyXeDienEntities']")
    $template = $entry.GetAttribute('connectionString')
    $provider = "Data Source=.;Initial Catalog=$Database;Integrated Security=True;MultipleActiveResultSets=True;TrustServerCertificate=True;Application Name=GiaHuyQA"
    $prefix = $template.Substring(0, $template.IndexOf('provider connection string=', [StringComparison]::OrdinalIgnoreCase))
    $entry.SetAttribute('connectionString', $prefix + 'provider connection string="' + $provider + '"')
    return $config
}
