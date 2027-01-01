<#
.SYNOPSIS
Sets up only the Elivagar prompt and the colors of Windows Terminal on Windows.

.DESCRIPTION
Installs oh-my-posh and the font Maple Mono NF, starts the prompt in PowerShell and selects the
Elivagar colors in Windows Terminal. Nothing else of the dotfiles is installed. Every change belongs
to the current user, so administrator rights are not needed. It is safe to run the script again.

.PARAMETER Variant
auto follows the dark or light mode of Windows; dark and light keep one variant.

.PARAMETER NoFont
Skips the font. The prompt needs a Nerd Font for its round blocks and icons.

.PARAMETER DryRun
Shows every step and changes nothing.

.PARAMETER Uninstall
Removes the prompt, the colors and the font, and brings back the previous settings.

.EXAMPLE
powershell -ExecutionPolicy Bypass -File install.ps1 -DryRun
#>
[CmdletBinding()]
param(
    [ValidateSet('auto', 'dark', 'light')] [string] $Variant = 'auto',
    [switch] $NoFont,
    [switch] $DryRun,
    [switch] $Uninstall
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'  # The progress bar makes downloads slow in Windows PowerShell.

$RAW_URL = 'https://raw.githubusercontent.com/Dreknar/elivagar/main'
$FONT_URL = 'https://github.com/subframe7536/Maple-font/releases/download/v7.9/MapleMono-NF.zip'
$FONT_SHA256 = '59098b87c895d871635d37680e88000ae2b2b25b55428195b228ec589e35fb89'
$FONT_FACE = 'Maple Mono NF'
$FONT_STYLES = 'Regular', 'Italic', 'Bold', 'BoldItalic'
$FONT_KEY = 'Software\Microsoft\Windows NT\CurrentVersion\Fonts'
$PACKAGE = 'JanDeDobbeleer.OhMyPosh'
$MINIMUM_VERSION = [version] '33.0'
$BLOCK_START = '# >>> elivagar >>>'
$BLOCK_END = '# <<< elivagar <<<'

$DATA_FOLDER = Join-Path $env:LOCALAPPDATA 'Elivagar'
$STATE_FILE = Join-Path $DATA_FOLDER 'previous_settings.json'
$FONT_FOLDER = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
$FRAGMENT_FOLDER = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\Elivagar'
$TERMINAL_SETTINGS = @(
    'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
    'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json'
    'Microsoft\Windows Terminal\settings.json'
) | ForEach-Object { Join-Path $env:LOCALAPPDATA $_ }

# The file that the PowerShell profile loads.
$PROMPT_SCRIPT = @'
# Written by install.ps1 of Elivagar.
$elivagar_variant = '__VARIANT__'
if ($elivagar_variant -eq 'auto') {
    $elivagar_mode = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction Ignore
    $elivagar_variant = if ($elivagar_mode.AppsUseLightTheme -eq 0) { 'dark' } else { 'light' }
}
if (Get-Command oh-my-posh -ErrorAction Ignore) {
    oh-my-posh init pwsh --config "$PSScriptRoot\$elivagar_variant.omp.json" | Invoke-Expression
}
Remove-Variable elivagar_variant, elivagar_mode -ErrorAction Ignore
'@

# The signs are numbers, because Windows PowerShell reads a script without a byte order mark as ANSI. The fonts of
# the old console have all of them.
$CHECK_MARK = [char] 0x221A

function write_step([string] $text) {
    Write-Host "`n> " -ForegroundColor Cyan -NoNewline
    Write-Host $text -ForegroundColor White
}
function write_done([string] $text) {
    Write-Host "  $CHECK_MARK " -ForegroundColor Green -NoNewline
    Write-Host $text
}
function write_warning([string] $text) { Write-Host "  ! $text" -ForegroundColor Yellow }

# A frame with a title and a second line.
function write_box([string] $title, [string] $text, [string] $color) {
    $width = [Math]::Max(58, [Math]::Max($title.Length, $text.Length) + 4)
    $rule = [string] [char] 0x2500 * $width
    $edge = [char] 0x2502
    Write-Host "`n$([char] 0x250C)$rule$([char] 0x2510)" -ForegroundColor $color
    foreach ($line in @(@($title, 'White'), @($text, 'Gray'))) {
        Write-Host "$edge  " -ForegroundColor $color -NoNewline
        Write-Host $line[0].PadRight($width - 2) -ForegroundColor $line[1] -NoNewline
        Write-Host $edge -ForegroundColor $color
    }
    Write-Host "$([char] 0x2514)$rule$([char] 0x2518)" -ForegroundColor $color
}

# Runs the action, or only names it with -DryRun. The action sees the variables of this function before
# those of its own function, so the names here must stay unique.
function invoke_change([string] $change_title, [scriptblock] $change_action) {
    if ($DryRun) { Write-Host "  - would $change_title"; return }
    & $change_action
    write_done $change_title
}

# --- Text files ---

# Latin-1 keeps every byte of UTF-8 and ANSI files, and the added text is plain ASCII.
function get_file_encoding([string] $path) {
    $bytes = [IO.File]::ReadAllBytes($path)
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) { return [Text.Encoding]::Unicode }
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF) { return [Text.Encoding]::BigEndianUnicode }
    return [Text.Encoding]::GetEncoding(28591)
}

function read_text([string] $path) {
    return [IO.File]::ReadAllText($path, (get_file_encoding $path))
}

function save_text([string] $path, [string] $text) {
    $encoding = if (Test-Path -LiteralPath $path) { get_file_encoding $path } else { New-Object Text.UTF8Encoding $false }
    New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
    [IO.File]::WriteAllText($path, $text, $encoding)
}

# --- settings.json ---
# Windows Terminal allows comments in this file. These functions change single values in the text,
# so comments and the order of the settings stay as they are.

# Returns the index of the first character that is not a space or a part of a comment.
function skip_blank([string] $text, [int] $index) {
    while ($index -lt $text.Length) {
        if ([char]::IsWhiteSpace($text[$index]) -or [int] $text[$index] -in 0xEF, 0xBB, 0xBF, 0xFEFF) { $index++; continue }
        $pair = $text.Substring($index, [Math]::Min(2, $text.Length - $index))
        if ($pair -eq '//') { $end = $text.IndexOf("`n", $index); $length = 1 }
        elseif ($pair -eq '/*') { $end = $text.IndexOf('*/', $index); $length = 2 }
        else { break }
        $index = if ($end -lt 0) { $text.Length } else { $end + $length }
    }
    return $index
}

function find_string_end([string] $text, [int] $index) {
    for ($index++; $index -lt $text.Length; $index++) {
        if ($text[$index] -eq '\') { $index++ } elseif ($text[$index] -eq '"') { return $index + 1 }
    }
    throw 'a text in the file has no end'
}

# Returns the index after the value that starts at the given index.
function find_value_end([string] $text, [int] $index) {
    if ($text[$index] -eq '"') { return find_string_end $text $index }
    if ($text[$index] -notin '{', '[') {
        while ($index -lt $text.Length -and $text[$index] -notmatch '[\s,\]}/]') { $index++ }
        return $index
    }
    $depth = 0
    while ($index -lt $text.Length) {
        $index = skip_blank $text $index
        if ($index -ge $text.Length) { break }
        if ($text[$index] -eq '"') { $index = find_string_end $text $index; continue }
        if ($text[$index] -in '{', '[') { $depth++ }
        if ($text[$index] -in '}', ']') { $depth-- }
        $index++
        if ($depth -eq 0) { return $index }
    }
    throw 'an object in the file has no end'
}

# Finds a member of the object that starts at the given index. Returns nothing when it is missing.
function find_member([string] $text, [int] $object_start, [string] $name) {
    $index = skip_blank $text ($object_start + 1)
    while ($index -lt $text.Length -and $text[$index] -ne '}') {
        if ($text[$index] -ne '"') { throw 'the file is not a valid JSON object' }
        $key_start = $index
        $index = find_string_end $text $index
        $key = $text.Substring($key_start + 1, $index - $key_start - 2)
        $index = skip_blank $text $index
        if ($index -ge $text.Length -or $text[$index] -ne ':') { throw 'the file is not a valid JSON object' }
        $value_start = skip_blank $text ($index + 1)
        $value_end = find_value_end $text $value_start
        if ($key -ceq $name) { return @{ key_start = $key_start; value_start = $value_start; value_end = $value_end } }
        $index = skip_blank $text $value_end
        if ($index -lt $text.Length -and $text[$index] -eq ',') { $index = skip_blank $text ($index + 1) }
    }
}

# Returns the JSON text of a setting, or nothing. The path is a list of names.
function get_setting([string] $text, [string[]] $path) {
    $start = skip_blank $text 0
    foreach ($name in $path) {
        if ($text[$start] -ne '{') { throw "the setting '$($path -join '.')' has an unknown form" }
        $member = find_member $text $start $name
        # An empty return is no real null, and Windows PowerShell saves it as {} in JSON.
        if (-not $member) { return $null }
        $start = $member.value_start
    }
    return $text.Substring($start, $member.value_end - $start)
}

# Returns the text with the setting changed. Missing objects on the path are created.
function set_setting([string] $text, [string[]] $path, [string] $value) {
    $start = skip_blank $text 0
    for ($level = 0; $level -lt $path.Count; $level++) {
        if ($text[$start] -ne '{') { throw "the setting '$($path -join '.')' has an unknown form" }
        $member = find_member $text $start $path[$level]
        if (-not $member) { break }
        $start = $member.value_start
    }
    if ($member) { return $text.Substring(0, $start) + $value + $text.Substring($member.value_end) }

    for ($last = $path.Count - 1; $last -gt $level; $last--) { $value = "{ ""$($path[$last])"": $value }" }
    $indent = "`n" + ' ' * (4 * ($level + 1))
    $next = skip_blank $text ($start + 1)
    $end = if ($text[$next] -eq '}') { $indent.Substring(0, $indent.Length - 4) } else { ',' }
    $rest = $text.Substring($start + 1)
    if ($end -ne ',') { $rest = $rest.TrimStart() }
    return $text.Substring(0, $start + 1) + "$indent""$($path[$level])"": $value$end" + $rest
}

function remove_setting([string] $text, [string[]] $path) {
    $start = skip_blank $text 0
    foreach ($name in $path) {
        $member = find_member $text $start $name
        if (-not $member) { return $text }
        $start = $member.value_start
    }
    $before = $text.Substring(0, $member.key_start)
    $after = $text.Substring($member.value_end)
    $comma = skip_blank $after 0
    if ($after[$comma] -eq ',') { return $before.TrimEnd() + $after.Substring($comma + 1) }
    return ($before.TrimEnd() -replace ',$') + $after
}

# --- oh-my-posh ---

function update_path {
    $folders = 'Machine', 'User' | ForEach-Object { [Environment]::GetEnvironmentVariable('Path', $_) }
    $env:Path = ((@($env:Path) + $folders + "$env:LOCALAPPDATA\Microsoft\WindowsApps") -join ';')
}

function test_prompt_version {
    if (-not (Get-Command oh-my-posh -ErrorAction Ignore)) { return $false }
    $version = "$(oh-my-posh version)" -replace '[^\d.].*$'
    return ($version -as [version]) -ge $MINIMUM_VERSION
}

function install_prompt {
    write_step 'oh-my-posh'
    if (test_prompt_version) { write_done 'installed already'; return }
    $is_present = [bool] (Get-Command oh-my-posh -ErrorAction Ignore)
    $verb = if ($is_present) { 'upgrade' } else { 'install' }
    invoke_change "$verb oh-my-posh with winget" {
        if (-not (Get-Command winget -ErrorAction Ignore)) {
            throw 'winget is missing. Install "App Installer" from the Microsoft Store and run the script again.'
        }
        winget $verb --exact --id $PACKAGE --source winget --accept-package-agreements --accept-source-agreements |
            Out-Host
        update_path
        if (-not (test_prompt_version)) {
            throw "oh-my-posh $MINIMUM_VERSION or later was not found. Open a new window and run the script again."
        }
    }
}

function get_theme_file([string] $name, [string] $target) {
    $source = if ($PSScriptRoot) { Join-Path $PSScriptRoot "themes/$name" }
    if ($source -and (Test-Path -LiteralPath $source)) {
        [IO.File]::WriteAllBytes($target, [IO.File]::ReadAllBytes($source))
    } else {
        Invoke-WebRequest -UseBasicParsing "$RAW_URL/themes/$name" -OutFile $target
    }
}

function install_themes {
    write_step "themes, variant $Variant"
    invoke_change "write the themes to $DATA_FOLDER and $FRAGMENT_FOLDER" {
        New-Item -ItemType Directory -Force $DATA_FOLDER, $FRAGMENT_FOLDER | Out-Null
        foreach ($name in 'dark', 'light') {
            get_theme_file "$name/elivagar.omp.json" (Join-Path $DATA_FOLDER "$name.omp.json")
        }
        get_theme_file 'windows_terminal.json' (Join-Path $FRAGMENT_FOLDER 'elivagar.json')
        save_text (Join-Path $DATA_FOLDER 'prompt.ps1') $PROMPT_SCRIPT.Replace('__VARIANT__', $Variant)
    }
}

# --- PowerShell profiles ---

function get_shells {
    $documents = [Environment]::GetFolderPath('MyDocuments')
    foreach ($shell in @(@('powershell', 'WindowsPowerShell'), @('pwsh', 'PowerShell'))) {
        if ($Uninstall -or (Get-Command $shell[0] -ErrorAction Ignore)) {
            @{ command = $shell[0]; profile = "$documents\$($shell[1])\Microsoft.PowerShell_profile.ps1" }
        }
    }
}

function remove_block([string] $text) {
    $pattern = '(?s)(\r?\n)?' + [regex]::Escape($BLOCK_START) + '.*?' + [regex]::Escape($BLOCK_END) + '(\r?\n)?'
    return [regex]::Replace($text, $pattern, '')
}

function install_profile($shell) {
    write_step "prompt in $($shell.command)"
    $lines = $BLOCK_START, '$elivagar_prompt = "$env:LOCALAPPDATA\Elivagar\prompt.ps1"',
        'if (Test-Path $elivagar_prompt) { . $elivagar_prompt }', $BLOCK_END
    $text = if (Test-Path -LiteralPath $shell.profile) { remove_block (read_text $shell.profile) } else { '' }
    if ($text -and -not $text.EndsWith("`n")) { $text += "`r`n" }
    if ($text) { $text += "`r`n" }
    invoke_change "add the prompt to $($shell.profile)" {
        save_text $shell.profile ($text + ($lines -join "`r`n") + "`r`n")
    }
    if ($text -match '(?m)^[^#\r\n]*oh-my-posh\s+init') {
        write_warning "another oh-my-posh theme is in $($shell.profile); the Elivagar prompt loads after it, so remove the old line"
    }
}

# Windows PowerShell does not load a profile until local scripts are allowed.
function allow_profile($shell) {
    $process_policy = $env:PSExecutionPolicyPreference
    $env:PSExecutionPolicyPreference = $null
    try {
        $read_policy = { "$(& $shell.command -NoProfile -Command 'Get-ExecutionPolicy')".Trim() }
        if ((& $read_policy) -notin 'Restricted', 'AllSigned') { return }
        invoke_change "allow local scripts for this user in $($shell.command) (execution policy RemoteSigned)" {
            & $shell.command -NoProfile -Command 'Set-ExecutionPolicy RemoteSigned -Scope CurrentUser -Force'
            if ((& $read_policy) -in 'Restricted', 'AllSigned') {
                write_warning "a policy of this computer blocks scripts, so $($shell.command) will not show the prompt"
            }
        }
    } finally {
        $env:PSExecutionPolicyPreference = $process_policy
    }
}

# --- Font ---

function send_font_change {
    if (-not ('Elivagar.FontApi' -as [type])) {
        Add-Type -Namespace Elivagar -Name FontApi -MemberDefinition @'
[DllImport("gdi32.dll", CharSet = CharSet.Unicode)] public static extern int AddFontResourceW(string path);
[DllImport("gdi32.dll", CharSet = CharSet.Unicode)] public static extern bool RemoveFontResourceW(string path);
[DllImport("user32.dll")] public static extern bool SendNotifyMessageW(IntPtr window, uint message, IntPtr first, IntPtr second);
'@
    }
    foreach ($path in $args[1]) { [Elivagar.FontApi]::($args[0]).Invoke($path) | Out-Null }
    [Elivagar.FontApi]::SendNotifyMessageW([IntPtr] 0xFFFF, 0x001D, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
}

function test_font {
    foreach ($hive in 'HKLM:', 'HKCU:') {
        $key = Get-Item "$hive\$FONT_KEY" -ErrorAction Ignore
        if ($key -and ($key.GetValueNames() -match "^$FONT_FACE (Regular )?\(")) { return $true }
    }
    return $false
}

function install_font {
    write_step "font $FONT_FACE"
    if (test_font) { write_done 'installed already'; return }
    invoke_change "download $FONT_URL and install $($FONT_STYLES.Count) styles for this user" {
        $folder = Join-Path ([IO.Path]::GetTempPath()) "elivagar_$([guid]::NewGuid().ToString('N'))"
        New-Item -ItemType Directory $folder | Out-Null
        try {
            $archive = Join-Path $folder 'font.zip'
            Invoke-WebRequest -UseBasicParsing $FONT_URL -OutFile $archive
            if ((Get-FileHash $archive -Algorithm SHA256).Hash -ne $FONT_SHA256) { throw 'the font has a wrong checksum' }
            Expand-Archive $archive (Join-Path $folder 'font')
            New-Item -ItemType Directory -Force $FONT_FOLDER | Out-Null
            if (-not (Test-Path "HKCU:\$FONT_KEY")) { New-Item "HKCU:\$FONT_KEY" -Force | Out-Null }
            $paths = foreach ($style in $FONT_STYLES) {
                $path = Join-Path $FONT_FOLDER "MapleMono-NF-$style.ttf"
                Copy-Item (Join-Path $folder "font\MapleMono-NF-$style.ttf") $path -Force
                $title = $style -replace 'BoldItalic', 'Bold Italic'
                Set-ItemProperty "HKCU:\$FONT_KEY" "$FONT_FACE $title (TrueType)" $path
                $path
            }
            save_text (Join-Path $DATA_FOLDER 'font_installed') ''
            send_font_change 'AddFontResourceW' $paths
        } finally {
            Remove-Item -Recurse -Force $folder
        }
    }
}

function uninstall_font {
    if (-not (Test-Path (Join-Path $DATA_FOLDER 'font_installed'))) { return }
    write_step "font $FONT_FACE"
    invoke_change 'remove the font' {
        $paths = $FONT_STYLES | ForEach-Object { Join-Path $FONT_FOLDER "MapleMono-NF-$_.ttf" }
        foreach ($style in $FONT_STYLES) {
            $title = $style -replace 'BoldItalic', 'Bold Italic'
            Remove-ItemProperty "HKCU:\$FONT_KEY" "$FONT_FACE $title (TrueType)" -ErrorAction Ignore
        }
        send_font_change 'RemoveFontResourceW' $paths
        foreach ($path in $paths) {
            try { Remove-Item -LiteralPath $path -Force } catch { write_warning "a program still uses $path; delete it later" }
        }
    }
}

# --- Windows Terminal ---

function get_terminal_values {
    $scheme = switch ($Variant) {
        'dark' { '"Elivagar Dark"' }
        'light' { '"Elivagar Light"' }
        default { '{ "dark": "Elivagar Dark", "light": "Elivagar Light" }' }
    }
    $values = @(@{ path = 'profiles', 'defaults', 'colorScheme'; value = $scheme })
    if ($Variant -eq 'auto') { $values += @{ path = @('theme'); value = '"system"' } }
    if (-not $NoFont) { $values += @{ path = 'profiles', 'defaults', 'font', 'face'; value = """$FONT_FACE""" } }
    return $values
}

# State: settings file -> setting -> its previous JSON text (null when it was missing) and the text set here.
function read_state {
    $state = @{}
    if (-not (Test-Path $STATE_FILE)) { return $state }
    foreach ($file in ([IO.File]::ReadAllText($STATE_FILE) | ConvertFrom-Json).PSObject.Properties) {
        $state[$file.Name] = @{}
        foreach ($setting in $file.Value.PSObject.Properties) {
            $state[$file.Name][$setting.Name] = @{ previous = $setting.Value.previous; current = $setting.Value.current }
        }
    }
    return $state
}

# Brings back the settings that still have the value set by this script.
function restore_settings([string] $text, $settings) {
    foreach ($name in $settings.Keys) {
        $path = $name.Split('.')
        if ((get_setting $text $path) -cne $settings[$name].current) { continue }
        if ($null -ne $settings[$name].previous) { $text = set_setting $text $path $settings[$name].previous; continue }
        $text = remove_setting $text $path
        $parent = $path[0..($path.Count - 2)]
        if ($parent[-1] -eq 'font' -and (get_setting $text $parent) -match '^\{\s*\}$') { $text = remove_setting $text $parent }
    }
    return $text
}

function configure_terminal {
    write_step 'Windows Terminal'
    $files = @($TERMINAL_SETTINGS | Where-Object { Test-Path -LiteralPath $_ })
    if (-not $files) {
        write_warning 'no settings of Windows Terminal were found; open it once and run the script again'
        return
    }
    $state = read_state
    foreach ($file in $files) {
        try {
            $original = read_text $file
            $text = $original
            if ($state[$file]) { $text = restore_settings $text $state[$file] }
            $settings = @{}
            foreach ($entry in get_terminal_values) {
                $previous = get_setting $text $entry.path
                if ($previous -match 'Elivagar') { $previous = $null }
                $settings[$entry.path -join '.'] = @{ previous = $previous; current = $entry.value }
                $text = set_setting $text $entry.path $entry.value
            }
        } catch {
            write_warning "$file was left as it is: $_"
            continue
        }
        invoke_change "select the colors$(if (-not $NoFont) { ' and the font' }) in $file" {
            $state[$file] = $settings
            [IO.File]::WriteAllText($STATE_FILE, ($state | ConvertTo-Json -Depth 5))
            if ($text -cne $original) {
                if (-not (Test-Path -LiteralPath "$file.elivagar.bak")) { Copy-Item -LiteralPath $file "$file.elivagar.bak" }
                save_text $file $text
            }
        }
    }
}

function restore_terminal {
    write_step 'Windows Terminal'
    $state = read_state
    foreach ($file in $state.Keys) {
        if (-not (Test-Path -LiteralPath $file)) { continue }
        invoke_change "bring back the previous settings in $file" {
            try {
                save_text $file (restore_settings (read_text $file) $state[$file])
                Remove-Item -LiteralPath "$file.elivagar.bak" -ErrorAction Ignore
            } catch {
                write_warning "$file was left as it is: $_"
            }
        }
    }
}

# --- Main ---

function install_all {
    write_box 'Elivagar' 'The prompt and the colors for Windows' 'Cyan'
    install_prompt
    install_themes
    foreach ($shell in get_shells) {
        install_profile $shell
        allow_profile $shell
    }
    if (-not $NoFont) { install_font }
    configure_terminal
    if ($DryRun) {
        write_box 'Nothing was changed' 'Run the script without -DryRun to do all of this.' 'Green'
    } else {
        write_box "$CHECK_MARK The prompt and the colors are ready" 'Close Windows Terminal and open it again.' 'Green'
    }
}

function uninstall_all {
    write_box 'Elivagar' 'Removal of the prompt and the colors' 'Cyan'
    restore_terminal
    foreach ($shell in get_shells) {
        if (-not (Test-Path -LiteralPath $shell.profile)) { continue }
        $text = read_text $shell.profile
        $rest = remove_block $text
        if ($rest -ceq $text) { continue }
        write_step "prompt in $($shell.command)"
        invoke_change "remove the prompt from $($shell.profile)" {
            if ($rest.Trim()) { save_text $shell.profile $rest } else { Remove-Item -LiteralPath $shell.profile }
        }
    }
    uninstall_font
    write_step 'themes'
    invoke_change "delete $DATA_FOLDER and $FRAGMENT_FOLDER" {
        Remove-Item -Recurse -Force $DATA_FOLDER, $FRAGMENT_FOLDER -ErrorAction Ignore
    }
    if ($DryRun) {
        write_box 'Nothing was changed' 'Run the script without -DryRun to do all of this.' 'Green'
    } else {
        write_box "$CHECK_MARK Elivagar is removed" "oh-my-posh stays; to remove it: winget uninstall $PACKAGE" 'Green'
    }
}

if (-not $env:LOCALAPPDATA) { throw 'This script is for Windows. On macOS and Linux, use install.sh.' }
if ($Uninstall) { uninstall_all } else { install_all }
