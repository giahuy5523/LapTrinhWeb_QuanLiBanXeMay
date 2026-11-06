param([switch]$FromEdmx)
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '..\LapTrinhWeb_QuanLiBanXeMay'
if ($FromEdmx) {
    [xml]$source = Get-Content "$root\Models\QuanLyXeDien.edmx"
    $parts = @('StorageModels','ConceptualModels','Mappings')
    $extensions = @('ssdl','csdl','msl')
    for ($i=0; $i -lt 3; $i++) {
        $doc = [xml]::new()
        [void]$doc.AppendChild($doc.ImportNode($source.Edmx.Runtime.($parts[$i]).FirstChild,$true))
        $doc.Save("$root\Models\QuanLyXeDien.$($extensions[$i])")
    }
}
[xml]$csdl = Get-Content "$root\Models\QuanLyXeDien.csdl"
$types = @{Int32='int'; Int64='long'; String='string'; Boolean='bool'; Decimal='decimal'; DateTime='DateTime'; Binary='byte[]'; Double='double'; Guid='Guid'; Byte='byte'; Int16='short'}
$code = [Text.StringBuilder]::new()
[void]$code.AppendLine('using System; using System.Collections.Generic; using System.Data.Entity; using System.Data.Entity.Infrastructure;')
[void]$code.AppendLine('namespace LapTrinhWeb_QuanLiBanXeMay.Models {')
[void]$code.AppendLine('public partial class QuanLyXeDienEntities : DbContext {')
[void]$code.AppendLine('static QuanLyXeDienEntities() { Database.SetInitializer<QuanLyXeDienEntities>(null); }')
[void]$code.AppendLine('public QuanLyXeDienEntities() : base("name=QuanLyXeDienEntities") { Configuration.LazyLoadingEnabled = false; Configuration.ProxyCreationEnabled = false; }')
[void]$code.AppendLine('public QuanLyXeDienEntities(string connection) : base(connection) { Configuration.LazyLoadingEnabled = false; Configuration.ProxyCreationEnabled = false; }')
[void]$code.AppendLine('protected override void OnModelCreating(DbModelBuilder builder) { throw new UnintentionalCodeFirstException(); }')
foreach ($set in $csdl.Schema.EntityContainer.EntitySet) { [void]$code.AppendLine("public DbSet<$($set.Name)> $($set.Name) { get; set; }") }
[void]$code.AppendLine('}')
foreach ($entity in $csdl.Schema.EntityType) {
    [void]$code.AppendLine("public partial class $($entity.Name) {")
    foreach ($p in $entity.Property) {
        $type = $types[$p.Type]
        if (!$type) { throw "Unknown type $($p.Type)" }
        if ($p.Nullable -ne 'false' -and $type -notin @('string','byte[]')) { $type += '?' }
        [void]$code.AppendLine("public $type $($p.Name) { get; set; }")
    }
    foreach ($nav in $entity.NavigationProperty) {
        $association = $csdl.Schema.Association | Where-Object Name -eq ($nav.Relationship.Split('.')[-1])
        $end = $association.End | Where-Object Role -eq $nav.ToRole
        $type = $end.Type.Split('.')[-1]
        if ($end.Multiplicity -eq '*') { [void]$code.AppendLine("public virtual ICollection<$type> $($nav.Name) { get; set; } = new HashSet<$type>();") }
        else { [void]$code.AppendLine("public virtual $type $($nav.Name) { get; set; }") }
    }
    [void]$code.AppendLine('}')
}
[void]$code.AppendLine('}')
[IO.File]::WriteAllText("$root\Models\QuanLyXeDien.Context.cs", $code.ToString())
$edmx = [xml]'<edmx:Edmx Version="2.0" xmlns:edmx="http://schemas.microsoft.com/ado/2008/10/edmx"><edmx:Runtime><edmx:StorageModels/><edmx:ConceptualModels/><edmx:Mappings/></edmx:Runtime><edmx:Designer><edmx:Connection><DesignerInfoPropertySet xmlns="http://schemas.microsoft.com/ado/2008/10/edmx"><DesignerProperty Name="MetadataArtifactProcessing" Value="EmbedInOutputAssembly" /></DesignerInfoPropertySet></edmx:Connection><edmx:Options><edmx:DesignerInfoPropertySet><edmx:DesignerProperty Name="CodeGenerationStrategy" Value="None" /></edmx:DesignerInfoPropertySet></edmx:Options><edmx:Diagrams /></edmx:Designer></edmx:Edmx>'
$runtime = $edmx.DocumentElement.FirstChild
$files = @('ssdl','csdl','msl')
for ($i=0; $i -lt 3; $i++) {
    [xml]$part = Get-Content "$root\Models\QuanLyXeDien.$($files[$i])"
    [void]$runtime.ChildNodes[$i].AppendChild($edmx.ImportNode($part.DocumentElement,$true))
}
$edmx.Save("$root\Models\QuanLyXeDien.edmx")
