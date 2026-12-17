$ErrorActionPreference = 'Stop'

$Root = Split-Path -Parent $PSScriptRoot
$appPath = Join-Path $Root 'lib\app.dart'
if (-not (Test-Path -LiteralPath $appPath)) { throw "app.dart not found: $appPath" }

$text = [IO.File]::ReadAllText($appPath, [Text.Encoding]::UTF8)
$anchor = '    _setupTray();'
$idx = $text.IndexOf($anchor)
if ($idx -lt 0) { throw 'anchor "    _setupTray();" not found in lib/app.dart' }

$inject = @'
    Future.delayed(const Duration(seconds: 8), () async {
      print("TESTZH open prefs start");
      try {
        await _showPreferences();
        print("TESTZH open prefs returned");
      } catch (e, st) {
        print("TESTZH open prefs error: " + e.toString());
        print(st.toString());
      }
    });
'@

$text = $text.Insert($idx, $inject + "`r`n")
[IO.File]::WriteAllText($appPath, $text, (New-Object Text.UTF8Encoding($false)))
Write-Host 'TESTZH: auto-open preferences patch applied'
