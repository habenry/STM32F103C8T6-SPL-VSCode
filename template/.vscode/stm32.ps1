param(
    [ValidateSet('Build','Rebuild','Check','Flash','Compare','CopyLesson')]
    [string]$Action = 'Build',
    [string]$NewName
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$lesson = Split-Path -Leaf $project
$image = 'build/firmware.bin'

function Copy-Lesson {
    if ($NewName -notmatch '^\d+-\d+_[\p{L}\p{Nd}_+ -]+$' -or $NewName -ne $NewName.Trim()) {
        throw '请用课号_名称，例如 6-2_定时器外部时钟，不能包含路径。'
    }
    $dest = Join-Path (Split-Path -Parent $project) $NewName
    if (Test-Path -LiteralPath $dest) { throw "目录已存在，不会覆盖：$dest" }
    New-Item -ItemType Directory -Path $dest | Out-Null
    foreach ($item in 'User','System','Hardware','Library','Start','.vscode','CMakeLists.txt','CMakePresets.json','.gitignore','打开工程.code-workspace') {
        Copy-Item -LiteralPath (Join-Path $project $item) -Destination $dest -Recurse
    }
    Write-Host "新工程：$dest"
    Write-Host '当前窗口仍是原工程。请在 VS Code 中打开这个新文件夹再改代码。'
}

function Build-Firmware {
    $configure = @('cmake','--preset','f103')
    $build = @('cmake','--build','--preset','f103')
    if ($Action -eq 'Rebuild') {
        $configure += '--fresh'
        $build += '--clean-first'
    }
    & $cube @configure
    if ($LASTEXITCODE) { throw 'CMake 配置失败。请检查 STM32Cube 工具包及工程路径。' }
    & $cube @build
    if ($LASTEXITCODE) { throw '编译失败。请从终端第一条 error 开始检查。' }

    # The SPL medium-density table contains 16 core and 43 external vectors.
    $bytes = [IO.File]::ReadAllBytes((Join-Path $project $image))
    if ($bytes.Length -lt 0x10C -or $bytes.Length -gt 65536 -or
        [BitConverter]::ToUInt32($bytes, 0) -ne 0x20005000) { throw 'C8 固件长度或初始栈顶不正确。' }
    foreach ($i in 1..58) {
        $vector = [BitConverter]::ToUInt32($bytes, $i * 4)
        if ($i -in 7,8,9,10,13 -and $vector -eq 0) { continue }
        if (($vector -band 1) -eq 0 -or $vector -lt 0x0800010D -or $vector -ge (0x08000000 + $bytes.Length)) {
            throw "中断向量 $i 无效。"
        }
    }
    Write-Host "[$lesson] 编译及向量检查通过。Flash: $($bytes.Length) / 65536 B。"
}

function Invoke-Programmer([string[]]$Options) {
    $lines = & $cube programmer @Options
    $exitCode = $LASTEXITCODE
    $log = ($lines -join "`n") -replace '\x1b\[[0-9;]*m', ''
    Write-Host $log
    if ($exitCode -ne 0 -or $log -match '(?im)^\s*Error\s*:') { throw 'STM32CubeProgrammer 执行失败，请查看上方日志。' }
    return $log
}

function Get-Target {
    $list = Invoke-Programmer @('-l','st-link-only')
    $probes = [regex]::Matches($list, '(?im)^[ \t]*ST-?LINK\s+(?:SN|S/N|Serial Number)\s*:[ \t]*(.*)$')
    if ($probes.Count -ne 1 -or $probes[0].Groups[1].Value.Trim() -notmatch '^[0-9a-f]+$') {
        throw '未识别到唯一 ST-Link。请只连接一支，检查 USB 线和驱动。'
    }
    $sn = $probes[0].Groups[1].Value.Trim()
    $info = Invoke-Programmer @('-c','port=SWD',"sn=$sn",'freq=1000','mode=HOTPLUG')
    # Programmer 2.24 prints NVM size. Do not rely on a fallback "(default)" size.
    if ($info -notmatch 'Device\s+ID\s*:\s*0x0*410\b' -or
        $info -notmatch '(?im)^\s*(?:NVM|Flash)\s+size\s*:\s*64\s*K(?:i?B|Bytes)\s*$') {
        throw '未确认 0x410 和 64 KB Flash。请核对芯片丝印和工具日志，停止操作。'
    }
    return $sn
}

Push-Location -LiteralPath $project
try {
    Write-Host "[$lesson] $Action"
    if ($Action -eq 'CopyLesson') { Copy-Lesson; return }
    $cube = Join-Path $HOME '.local\stm32cube\bin\cube.exe'
    if (-not (Test-Path -LiteralPath $cube)) { $cube = (Get-Command cube.exe -CommandType Application).Source }
    if ($Action -ne 'Check') { Build-Firmware }
    if ($Action -in 'Build','Rebuild') { return }

    $sn = Get-Target
    if ($Action -eq 'Check') { Write-Host '已识别目标，未写入。'; return }
    $connection = @('-c','port=SWD',"sn=$sn",'freq=1000')
    if ($Action -eq 'Compare') {
        # Attach only when the board contents match this ELF's load image.
        $readback = 'build/compare-' + [guid]::NewGuid().ToString('N') + '.bin'
        try {
            $size = '0x{0:X}' -f (Get-Item -LiteralPath $image).Length
            $null = Invoke-Programmer ($connection + @('mode=HOTPLUG','-u','0x08000000',$size,$readback))
            if ((Get-FileHash -LiteralPath $readback).Hash -ne (Get-FileHash -LiteralPath $image).Hash) {
                throw '板上程序与本课不同。请取消调试，先运行“STM32: 烧录并运行”。'
            }
        } finally {
            if (Test-Path -LiteralPath $readback) { Remove-Item -LiteralPath $readback }
        }
        Write-Host '固件比对通过，可以附加调试。'
        return
    }
    if ($Action -eq 'Flash') {
        $hash = (Get-FileHash -LiteralPath $image).Hash
        Write-Host "[$lesson] $image -> STM32F103C8T6 @ 0x08000000 | ST-Link $sn"
        $answer = Read-Host '确认板卡、供电和负载安全？将覆盖程序并复位运行。输入 Y 确认，其他键取消'
        if ($answer -ne 'Y') { Write-Host '已取消，未写入。'; return }
        if ($hash -ne (Get-FileHash -LiteralPath $image).Hash) { throw '等待期间固件改变，请重新执行。' }
        $result = Invoke-Programmer ($connection + @('-w',$image,'0x08000000','-v','-rst'))
        if ($result -notmatch 'verified successfully|verification (?:successful|passed)') {
            throw '未识别到校验成功信息。请先检查日志，不要重复写入。'
        }
        Write-Host '校验通过，已发送复位命令。请观察板上现象。'
    }
} finally {
    Pop-Location
}
