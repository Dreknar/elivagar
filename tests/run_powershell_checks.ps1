<#
Checks install.ps1 and the prompt in Windows PowerShell and PowerShell 7, without winget: oh-my-posh has to be
installed already. It changes the settings of the current user, so it is meant for GitHub Actions.
#>
$ErrorActionPreference = 'Stop'
if (-not (Get-Command oh-my-posh -ErrorAction Ignore)) { throw 'Install oh-my-posh first.' }
$repository = Split-Path $PSScriptRoot
$installer = Join-Path $repository 'install.ps1'
$settings_file = "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
$font_key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
$shell = (Get-Process -Id $PID).Path

$settings = @'
{
    // A comment with "quotes" and { brackets
    "$schema": "https://aka.ms/terminal-profiles-schema",
    "theme": "dark", /* kept */
    "profiles": {
        "defaults": {},
        "list": [ { "name": "Za\u017c\u00f3\u0142\u0107 }", "hidden": false } ]
    },
    "schemes": []
}
'@

function assert_that([bool] $condition, [string] $text) {
    if (-not $condition) { throw "FAILED: $text" }
    Write-Host "  ok  $text"
}

function run_installer {
    & $shell -NoProfile -ExecutionPolicy Bypass -File $installer @args | Out-Host
    assert_that ($LASTEXITCODE -eq 0) "install.ps1 $args"
}

function read_settings { [IO.File]::ReadAllText($settings_file) }

function get_profiles {
    $documents = [Environment]::GetFolderPath('MyDocuments')
    'WindowsPowerShell', 'PowerShell' | ForEach-Object { "$documents\$_\Microsoft.PowerShell_profile.ps1" }
}

New-Item -ItemType Directory -Force (Split-Path $settings_file) | Out-Null
[IO.File]::WriteAllText($settings_file, $settings)
$old_profile = @(get_profiles)[0]
New-Item -ItemType Directory -Force (Split-Path $old_profile) | Out-Null
$old_text = "# $([char] 0x17C)`r`n`$old_value = 1"
[IO.File]::WriteAllText($old_profile, $old_text)

Write-Host '==> -DryRun changes nothing'
run_installer -DryRun
assert_that ((read_settings) -ceq $settings) 'settings.json is the same'
assert_that (-not (Test-Path "$env:LOCALAPPDATA\Elivagar")) 'no files were written'
assert_that ([IO.File]::ReadAllText($old_profile) -ceq $old_text) 'the profile is the same'

Write-Host '==> installation'
powershell -NoProfile -Command 'Set-ExecutionPolicy Restricted -Scope CurrentUser -Force -ErrorAction SilentlyContinue'
run_installer
$first = read_settings
assert_that ([IO.File]::ReadAllText($old_profile).StartsWith($old_text)) 'the old profile text stays'
$defaults = (($first -replace '(?m)^\s*//.*$' -replace '/\*.*?\*/') | ConvertFrom-Json).profiles.defaults
assert_that ($defaults.colorScheme.dark -eq 'Elivagar Dark' -and $defaults.colorScheme.light -eq 'Elivagar Light') 'colors'
assert_that ($defaults.font.face -eq 'Maple Mono NF') 'font in Windows Terminal'
assert_that ($first -match '// A comment' -and $first -match '"theme": "system", /\* kept \*/') 'comments stay'
assert_that ((Get-Item $font_key).GetValueNames() -contains 'Maple Mono NF Bold Italic (TrueType)') 'font in the registry'
Add-Type -AssemblyName System.Drawing
assert_that ((New-Object Drawing.Font 'Maple Mono NF', 12).Name -eq 'Maple Mono NF') 'Windows finds the font'
run_installer
if ((read_settings) -cne $first) { Write-Host "$first`n--- second run ---`n$(read_settings)" }
assert_that ((read_settings) -ceq $first) 'the second run changes nothing in settings.json'

Write-Host '==> prompt'
$env:PSExecutionPolicyPreference = $null
foreach ($name in 'powershell', 'pwsh') {
    $output = (& $name -Command '$env:POSH_CONFIG; $old_value; prompt') -join "`n"
    assert_that ($output -match 'Elivagar.(dark|light)\.omp\.json') "$name loads the theme"
    assert_that ($output -match "$([char] 27)\[") "$name draws the prompt"
    if ($name -eq 'powershell') { assert_that ($output -match '(?m)^1\r?$') 'the old profile still works' }
}

Write-Host '==> variants'
run_installer -Variant light
assert_that ((read_settings) -match '"colorScheme": "Elivagar Light"' -and (read_settings) -match '"theme": "dark"') 'light'

Write-Host '==> without a copy of the repository'
Remove-Item "$env:LOCALAPPDATA\Elivagar\dark.omp.json"
& ([scriptblock]::Create([IO.File]::ReadAllText($installer))) -Variant dark | Out-Host
assert_that ((Get-Item "$env:LOCALAPPDATA\Elivagar\dark.omp.json").Length -gt 1000) 'the themes were downloaded'
assert_that ((read_settings) -match '"colorScheme": "Elivagar Dark"') 'dark'

Write-Host '==> removal'
run_installer -Uninstall
assert_that ((read_settings) -replace '\s' -ceq ($settings -replace '\s')) 'settings.json is back'
assert_that ([IO.File]::ReadAllText($old_profile).Trim() -ceq $old_text) 'the old profile is back'
assert_that (-not (Test-Path @(get_profiles)[1])) 'the new profile is gone'
assert_that (-not (Test-Path "$env:LOCALAPPDATA\Elivagar")) 'the files are gone'
assert_that ((Get-Item $font_key).GetValueNames() -notcontains 'Maple Mono NF Regular (TrueType)') 'the font is gone'
Write-Host 'all checks passed'
