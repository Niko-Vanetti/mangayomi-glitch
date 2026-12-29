$ErrorActionPreference = 'Stop'
$release = 'build/windows/x64/runner/Release'
$installer = 'build/windows/x64/installer/Release'
$binary = 'mangayomi-glitch.exe'
if (!(Test-Path "$release/$binary")) { throw "Missing $release/$binary" }

# inno_bundle derives the executable from the Dart package name, not CMake.
dart run inno_bundle --no-app --no-installer
if ($LASTEXITCODE -ne 0) { throw 'Could not generate the Inno Setup script' }
$script = "$installer/inno-script.iss"
$content = (Get-Content -LiteralPath $script -Raw -Encoding UTF8).Replace('mangayomi.exe', $binary)
$content = $content.Replace('Name: "{autoprograms}\Mangayomi";', 'Name: "{autoprograms}\Mangayomi Glitch";')
if (!$content.Contains('Name: "{autoprograms}\Mangayomi Glitch"; Filename: "{app}\mangayomi-glitch.exe"')) {
    throw 'Unexpected Start menu shortcut in Inno Setup script'
}
Set-Content -LiteralPath $script -Value $content -Encoding utf8BOM -NoNewline
$iscc = Get-Command ISCC.exe -ErrorAction SilentlyContinue
$compiler = if ($iscc) { $iscc.Source } else { "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" }
& $compiler $script
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup failed' }
