[CmdletBinding(DefaultParameterSetName='Paths')]
param(
    [string]$Root,
    [Parameter(ParameterSetName='Lessons', Mandatory)] [switch]$List,
    [Parameter(ParameterSetName='One', Mandatory)] [ValidatePattern('^\d+-\d+$')] [string]$Lesson,
    [switch]$Plain
)

$ErrorActionPreference = 'Stop'
if (-not $Root) {
    $link = Join-Path $PSScriptRoot '..\..\..\..\STM32资料.lnk'
    if (-not (Test-Path -LiteralPath $link -PathType Leaf)) {
        throw '工作区没有 STM32资料.lnk。请用 -Root 指定解压后的资料根目录。'
    }
    $shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut((Resolve-Path -LiteralPath $link).Path)
    $Root = $shortcut.TargetPath
}
if (-not $Root -or -not (Test-Path -LiteralPath $Root -PathType Container)) {
    throw "无效的资料目录：$Root。请检查快捷方式或传入 -Root。"
}
$Root = (Get-Item -LiteralPath $Root).FullName

function Find-Folder([string]$Name) {
    $dir = Join-Path $Root $Name
    $nested = Join-Path $dir $Name
    if (Test-Path -LiteralPath $nested -PathType Container) { return $nested }
    return $dir
}

function Existing([string]$Path) {
    if (Test-Path -LiteralPath $Path) { return $Path }
}

$variant = if ($Plain) { 'STM32Project-无注释版' } else { 'STM32Project-有注释版' }
$course = Join-Path (Find-Folder '程序源码') $variant
$wiring = Join-Path $course '1-1 接线图'
if ($PSCmdlet.ParameterSetName -eq 'Paths') {
    $modules = Find-Folder '模块资料'
    $board = Join-Path $modules '1-STM32F103C8T6核心板'
    $spl = Join-Path (Find-Folder '固件库') 'STM32F10x_StdPeriph_Lib_V3.5.0'
    if (Test-Path -LiteralPath "$spl\STM32F10x_StdPeriph_Lib_V3.5.0\Libraries") {
        $spl = Join-Path $spl 'STM32F10x_StdPeriph_Lib_V3.5.0'
    }
    [pscustomobject]@{
        Root = $Root
        Manuals = Existing (Find-Folder '参考文档')
        Schematic = Existing (Join-Path $board 'STM32F103C8T6核心板原理图.pdf')
        Modules = Existing $modules
        Course = Existing $course
        Wiring = Existing $wiring
        SPL = if (Test-Path -LiteralPath "$spl\Libraries") { $spl }
        Slides = Existing (Join-Path (Find-Folder '课件PPT') 'STM32入门教程.pptx')
    }
    return
}

$folders = Get-ChildItem -LiteralPath $course -Directory | Where-Object {
    $_.Name -match '^\d+-\d+\s' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'Project.uvprojx') -PathType Leaf)
} | Sort-Object { [int]($_.Name -split '-')[0] }, { [int]($_.Name -split '[- ]')[1] }
$found = $false
foreach ($dir in $folders) {
    $id, $title = $dir.Name -split '\s+', 2
    if ($Lesson -and $Lesson -ne $id) { continue }
    $found = $true
    # 2-1 的图名与工程名不同，按完整编号匹配。
    $drawing = if (Test-Path -LiteralPath $wiring) {
        Get-ChildItem -LiteralPath $wiring -File -Filter "$id *.jpg" | Select-Object -ExpandProperty FullName
    }
    [pscustomobject]@{
        Id = $id
        Title = $title
        Directory = $dir.FullName
        Project = Join-Path $dir.FullName 'Project.uvprojx'
        Main = Existing (Join-Path $dir.FullName 'User\main.c')
        Diagram = $drawing
    }
}
if (-not $found) { throw "在 $course 中没有匹配的 Keil 工程：$Lesson。可用 -List 查询课号。" }
