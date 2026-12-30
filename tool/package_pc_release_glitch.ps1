# Gathers what a PC release of this fork needs in build/pc-release: the installer, the
# package the app updates itself with, and the latest.json it reads. All three
# go in the same release; without latest.json no installed app sees it.
#   ./tool/build_windows_installer.ps1
#   ./tool/package_pc_release_glitch.ps1 -Tag pc-0.9.619-2 -Notes 'What changed'
param([Parameter(Mandatory)][string]$Tag, [string]$Notes = '')
$ErrorActionPreference = 'Stop'
if ($Tag -notmatch '^[a-zA-Z0-9][a-zA-Z0-9._-]*$') { throw "Invalid tag: $Tag" }
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$root = Split-Path $PSScriptRoot
$release = Join-Path $root 'build\windows\x64\runner\Release'
$dist = Join-Path $root 'build\pc-release'
if ((Get-Content -LiteralPath (Join-Path $root 'pubspec.yaml') -Raw) -notmatch '(?m)^version:\s*([^\s+]+)\+(\d+)') { throw 'No version in pubspec.yaml' }
$version = $Matches[1]
$build = [int]$Matches[2]
$built = (Get-Item -LiteralPath (Join-Path $release 'mangayomi-glitch.exe')).VersionInfo.ProductVersion
if ($built -ne "$version+$build") { throw "The app was built as $built, not $version+$build" }
if (!(Test-Path -LiteralPath (Join-Path $release 'data\app.so') -PathType Leaf)) { throw 'Missing data\app.so in Release build' }
$installer = Join-Path $root "build\windows\x64\installer\Release\Mangayomi-x86_64-$version+$build-Installer.exe"
if (!(Test-Path -LiteralPath $installer)) { throw "Missing $installer" }

New-Item -ItemType Directory -Force -Path $dist | Out-Null
Get-ChildItem -LiteralPath $dist -File | Remove-Item
Copy-Item -LiteralPath $installer -Destination (Join-Path $dist "Mangayomi-Glitch-$version-Instalador.exe")
$name = "mangayomi-glitch-$version-windows-x64.zip"
$zip = Join-Path $dist $name
$archive = [IO.Compression.ZipFile]::Open($zip, 'Create')
try {
    $dirs = [Collections.Generic.Queue[string]]::new()
    $dirs.Enqueue('')
    while ($dirs.Count -gt 0) {
        $rel = $dirs.Dequeue()
        $dir = if ($rel) { Join-Path $release $rel } else { $release }
        foreach ($item in Get-ChildItem -LiteralPath $dir) {
            $path = if ($rel) { Join-Path $rel $item.Name } else { $item.Name }
            if ($item.PSIsContainer) {
                $dirs.Enqueue($path)
                continue
            }
            $entry = $path.Replace('\', '/')
            # The updater refuses anything else, such as CMake's native_assets.json.
            if ($entry -cnotlike 'data/*' -and $entry -notmatch '^[^/]+\.dll$' -and $entry -cne 'mangayomi-glitch.exe') { continue }
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $item.FullName, $entry, 'Optimal') | Out-Null
        }
    }
} finally { $archive.Dispose() }

$page = 'https://github.com/Niko-Vanetti/mangayomi-glitch/releases'
$url = "$page/download/$Tag/$name"
$feed = [ordered]@{
    version = $version
    buildNumber = $build
    tag = $Tag
    htmlUrl = "$page/tag/$Tag"
    notes = $Notes
    assets = @($url)
    packages = @{ windows = [ordered]@{
        url = $url
        size = (Get-Item -LiteralPath $zip).Length
        sha256 = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLower()
    } }
    publishedAt = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ', [Globalization.CultureInfo]::InvariantCulture)
}
[IO.File]::WriteAllText((Join-Path $dist 'latest.json'), ($feed | ConvertTo-Json -Depth 5))
Get-ChildItem -LiteralPath $dist | Select-Object Name, Length
