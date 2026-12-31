[CmdletBinding()]
param(
    [string]$Source = '\\Mac\ReMinal',
    [string]$Destination = 'C:\Users\macbookpro\Desktop\temp\sexy_terminal'
)

$ErrorActionPreference = 'Stop'

$requiredFiles = @(
    'flutter\pubspec.yaml'
    'flutter\assets\daemon-binaries\sexy_terminald-windows-x86_64.exe'
    'packages\sexy_terminal_core\pubspec.yaml'
    'sexy_terminal_daemon\sexy_terminald\Cargo.toml'
)

foreach ($file in $requiredFiles) {
    if (-not (Test-Path -LiteralPath (Join-Path $Source $file) -PathType Leaf)) {
        throw "Missing source file: $Source\$file"
    }
}

New-Item -ItemType Directory -Path $Destination -Force | Out-Null

foreach ($file in '.fvmrc', '.gitignore', 'AGENTS.md', 'LICENSE', 'README.md', 'USAGE.md') {
    Copy-Item -LiteralPath (Join-Path $Source $file) -Destination $Destination -Force
}

$directories = @(
    'flutter'
    'packages\sexy_terminal_core'
    'sexy_terminal_daemon\sexy_terminald'
)
$copyOptions = @(
    '/E', '/XJ', '/R:2', '/W:1', '/NFL', '/NDL', '/NJH', '/NJS', '/NP'
    '/XD', '.git', '.dart_tool', '.fvm', '.gradle', '.idea', '.plugin_symlinks',
    '.vscode', 'build', 'ephemeral', 'Pods', 'target'
    '/XF', '.DS_Store', '.flutter-plugins', '.flutter-plugins-dependencies', 'local.properties'
)

foreach ($directory in $directories) {
    $from = Join-Path $Source $directory
    $to = Join-Path $Destination $directory
    Write-Host "Copying $directory"
    robocopy.exe $from $to @copyOptions
    if ($LASTEXITCODE -ge 8) {
        throw "Robocopy failed for $directory with exit code $LASTEXITCODE."
    }
}

Write-Host "Windows source is ready at $Destination"
exit 0
