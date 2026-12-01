param([string]$Carpeta)
$errores = 0
foreach ($f in Get-ChildItem -Path $Carpeta -Filter '*.ps1' | Sort-Object Name) {
    $tok = $null; $err = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tok, [ref]$err)
    foreach ($e in $err) {
        $errores++
        '{0} línea {1}: {2}' -f $f.Name, $e.Extent.StartLineNumber, $e.Message
    }
}
"Errores de sintaxis: $errores"
