#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$SplRoot,
    [ValidatePattern('^\d+-\d+_[\p{L}\p{Nd}_+ -]+$')][string]$Name = '0-1_PC13'
)

$ErrorActionPreference = 'Stop'
if ($Name -ne $Name.Trim() -or $Name -match '[\r\n]') { throw 'Invalid lesson name.' }
$dest = Join-Path (Join-Path $PSScriptRoot 'lessons') $Name
if (Test-Path -LiteralPath $dest) { throw "Refusing to overwrite: $dest" }
$sdk = (Get-Item -LiteralPath $SplRoot).FullName
$cm3 = Join-Path $sdk 'Libraries/CMSIS/CM3'
$device = Join-Path $cm3 'DeviceSupport/ST/STM32F10x'
$drivers = Join-Path $sdk 'Libraries/STM32F10x_StdPeriph_Driver'
$user = Join-Path $sdk 'Project/STM32F10x_StdPeriph_Template'
$template = Join-Path $PSScriptRoot 'template'

function Source([string]$dir, [string]$file) {
    $path = Join-Path $dir $file
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing $path. Point -SplRoot at SPL V3.5.0 containing Libraries and Project."
    }
    return $path
}

$header = Source $device 'stm32f10x.h'
if (!(Select-String -LiteralPath $header -Pattern '@version\s+V3\.5\.0\b' -Quiet)) {
    throw 'Expected the STM32F10x standard peripheral library V3.5.0.'
}
$startFiles = @($header, (Source $device 'system_stm32f10x.c'), (Source $device 'system_stm32f10x.h'),
                (Source $cm3 'CoreSupport/core_cm3.h'))
$userFiles = 'stm32f10x_conf.h','stm32f10x_it.c','stm32f10x_it.h' | ForEach-Object { Source $user $_ }
$driverFiles = foreach ($module in ('adc bkp can cec crc dac dbgmcu dma exti flash fsmc gpio i2c iwdg pwr rcc rtc sdio spi tim usart wwdg misc' -split ' ')) {
    $stem = if ($module -eq 'misc') { 'misc' } else { "stm32f10x_$module" }
    Source $drivers "inc/$stem.h"
    Source $drivers "src/$stem.c"
}

# Patch only the in-memory copies of ST's original GCC startup and CMSIS files.
$core = [IO.File]::ReadAllText((Source $cm3 'CoreSupport/core_cm3.c'))
$boot = [IO.File]::ReadAllText((Source $device 'startup/gcc_ride7/startup_stm32f10x_md.s'))
$strex = [regex]'("strex[bh]? %0, %2, \[%1\]" : )"=r"( \(result\) : "r" \(addr\), "r" \(value\) )\);'
if ($strex.Matches($core).Count -ne 3) { throw 'Unexpected core_cm3.c. Use unmodified SPL V3.5.0.' }
$core = $strex.Replace($core, '$1"=&r"$2: "memory" );')
function Replace-Once([string]$text, [string]$pattern, [string]$replacement) {
    $rx = [regex]::new($pattern, [Text.RegularExpressions.RegexOptions]::Multiline)
    if ($rx.Matches($text).Count -ne 1) { throw 'Unexpected GCC startup. Use unmodified SPL V3.5.0.' }
    return $rx.Replace($text, $replacement)
}
$boot = Replace-Once $boot '(^[ \t]*\.section[ \t]+\.text\.Reset_Handler)(?=\r?$)' '$1,"ax",%progbits'
$boot = Replace-Once $boot '^[ \t]*bx[ \t]+lr[ \t]*(?=\r?$)' '1:  b   1b'
$nl = if ($boot.Contains("`r`n")) { "`r`n" } else { "`n" }
$boot = Replace-Once $boot '^Default_Handler:' "    .type   Default_Handler, %function${nl}    .thumb_func${nl}Default_Handler:"

New-Item -ItemType Directory -Path $dest | Out-Null
foreach ($folder in 'Start','User','Library','System','Hardware') {
    New-Item -ItemType Directory -Path (Join-Path $dest $folder) | Out-Null
}
foreach ($item in '.vscode','.gitignore','CMakeLists.txt','CMakePresets.json','Start/stm32f103c8.ld','User/main.c') {
    Copy-Item -LiteralPath (Join-Path $template $item) -Destination (Join-Path $dest $item) -Recurse
}
$workspace = Get-ChildItem -LiteralPath $template -Filter '*.code-workspace' -File
Copy-Item -LiteralPath $workspace.FullName -Destination $dest
Copy-Item -LiteralPath $startFiles -Destination (Join-Path $dest 'Start')
Copy-Item -LiteralPath $userFiles -Destination (Join-Path $dest 'User')
Copy-Item -LiteralPath $driverFiles -Destination (Join-Path $dest 'Library')
[IO.File]::WriteAllText((Join-Path $dest 'Start/core_cm3.c'), $core)
[IO.File]::WriteAllText((Join-Path $dest 'Start/startup_stm32f10x_md.s'), $boot)

# Prefer the tested bundle paths. Only select an alternative when it is unambiguous.
$bundles = Join-Path $env:LOCALAPPDATA 'stm32cube/bundles'
$configs = 'CMakePresets.json','.vscode/settings.json','.vscode/c_cpp_properties.json','.vscode/launch.json'
foreach ($config in $configs) {
    $path = Join-Path $dest $config
    $json = [IO.File]::ReadAllText($path)
    $adapted = [regex]::Replace($json, 'stm32cube/bundles/([a-z0-9-]+)/([0-9.]+\+st\.\d+)/bin', {
        param($match)
        $id = $match.Groups[1].Value
        $dir = Join-Path $bundles $id
        if (Test-Path -LiteralPath (Join-Path $dir ($match.Groups[2].Value + '/bin'))) { return $match.Value }
        $available = @(Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -match '^[0-9.]+\+st\.\d+$' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'bin'))
        })
        if ($available.Count -ne 1) {
            Write-Warning "Check $config against 'cube bundle list': $id"
            return $match.Value
        }
        Write-Host "Using installed bundle: $id@$($available[0].Name)"
        return "stm32cube/bundles/$id/$($available[0].Name)/bin"
    })
    if ($adapted -ne $json) {
        $null = ConvertFrom-Json -InputObject $adapted
        [IO.File]::WriteAllText($path, $adapted)
    }
}
Write-Host ('Open: ' + (Join-Path $dest $workspace.Name))
