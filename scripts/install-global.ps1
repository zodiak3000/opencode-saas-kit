#Requires -Version 5.1
<#
  Установка глобального слоя opencode-saas-kit на Windows (действует на ВСЕ проекты).
  - копирует global/* в каталог конфига opencode (перезаписанные файлы сохраняет как *.bak)
  - ищет скиллы Мэтта Покока (.agents/skills, .claude/skills, config/skills, корень комплекта
    или -MattSkillsPath) и переименовывает code-review -> code-review-matt, tdd -> tdd-matt
    (ID скилла = имя папки), чтобы версии kit и Мэтта жили обе, без скрытых дублей.

  Запуск (из любой папки):
    powershell -ExecutionPolicy Bypass -File C:\github\opencode-saas-kit\scripts\install-global.ps1
    powershell -ExecutionPolicy Bypass -File ...\install-global.ps1 -MattSkillsPath "C:\github\skills-matt"
#>
param(
  [string]$MattSkillsPath = ""
)
$ErrorActionPreference = "Stop"
$KitDir = Split-Path -Parent $PSScriptRoot
$Src    = Join-Path $KitDir "global"
if (-not (Test-Path $Src)) { throw "Не найдена папка global комплекта: $Src" }

# 1) Каталог конфига opencode: спросить у самого opencode, иначе стандартный путь
$Cfg = ""
try { $Cfg = (& opencode debug paths config 2>$null | Select-Object -First 1).Trim() } catch {}
if ($Cfg -match '\.jsonc?$') { $Cfg = Split-Path -Parent $Cfg }
if (-not $Cfg) { $Cfg = Join-Path $env:USERPROFILE ".config\opencode" }
New-Item -ItemType Directory -Force $Cfg | Out-Null
Write-Host "Конфиг opencode: $Cfg"

# 2) Поиск набора Мэтта (характерные папки ask-matt / grill-with-docs)
$Candidates = @()
if ($MattSkillsPath) { $Candidates += $MattSkillsPath }
$Candidates += (Join-Path $env:USERPROFILE ".agents\skills")
$Candidates += (Join-Path $env:USERPROFILE ".claude\skills")
$Candidates += (Join-Path $Cfg "skills")
$Candidates += $KitDir

function Test-MattSet([string]$p) {
  (Test-Path (Join-Path $p "ask-matt")) -or (Test-Path (Join-Path $p "grill-with-docs"))
}

$MattDir = $null
foreach ($c in $Candidates) {
  if ((Test-Path $c) -and (Test-MattSet $c)) { $MattDir = (Resolve-Path $c).Path; break }
}

# 3) Переименование коллизий ДО копирования kit (переименовываем только чужие версии)
if ($MattDir) {
  Write-Host "Скиллы Мэтта найдены: $MattDir"
  foreach ($n in @("code-review", "tdd")) {
    $old = Join-Path $MattDir $n
    $new = Join-Path $MattDir "$n-matt"
    if (-not (Test-Path $old)) { continue }
    if (Test-Path $new) { continue }
    $oldSkill = Join-Path $old "SKILL.md"
    $kitSkill = Join-Path $Src "skills\$n\SKILL.md"
    $isKit = (Test-Path $oldSkill) -and
             ((Get-FileHash $oldSkill).Hash -eq (Get-FileHash $kitSkill).Hash)
    if (-not $isKit) {
      Rename-Item $old "$n-matt"
      Write-Host "  переименован: $n -> $n-matt (коллизия ID с kit)"
    }
  }
} else {
  Write-Host "Скиллы Мэтта в стандартных папках не найдены."
  if (-not $MattSkillsPath) {
    Write-Host "Если они в другой папке - запусти с -MattSkillsPath 'C:\путь\к\скиллам'"
  }
}

# 4) Копирование глобального слоя с бэкапом перезаписываемых файлов
Get-ChildItem -Recurse -File $Src | ForEach-Object {
  $rel = $_.FullName.Substring($Src.Length + 1)
  $dst = Join-Path $Cfg $rel
  if (Test-Path $dst) { Copy-Item $dst "$dst.bak" -Force }
  New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
  Copy-Item $_.FullName $dst -Force
}
Write-Host "Глобальный слой установлен: AGENTS.md, агенты, команды, скиллы, конфиг."

# 4b) Каталог конфига — git-репо: история правил, откат, еженедельный анализ
if ((Get-Command git -ErrorAction SilentlyContinue) -and -not (Test-Path (Join-Path $Cfg ".git"))) {
  Push-Location $Cfg
  try { git init -b main 2>&1 | Out-Null } catch { try { git init 2>&1 | Out-Null } catch {} }
  try { git add -A 2>&1 | Out-Null } catch {}
  try { git commit -m "chore: bootstrap opencode config (kit install)" 2>&1 | Out-Null } catch {}
  if ($LASTEXITCODE -eq 0) { Write-Host "Каталог конфига — git-репо: история правил и откат." }
  else { Write-Host "git-репо заведён; первый коммит сделай сам (настрой user.name / user.email)." }
  Pop-Location
}

# 5) Подключение папки Мэтта, если она вне стандартных мест
if ($MattDir) {
  if ($MattDir -eq (Resolve-Path $KitDir).Path) {
    $suggest = Join-Path (Split-Path -Parent $KitDir) "skills-matt"
    Write-Host ""
    Write-Host "ВНИМАНИЕ: скиллы Мэтта лежат вперемешку с файлами комплекта."
    Write-Host "Вынеси их в отдельную папку (команды ниже), затем подключи путь:"
    Write-Host ("  New-Item -ItemType Directory -Force '" + $suggest + "' | Out-Null")
    Write-Host ("  Get-ChildItem '" + $KitDir + "' -Directory | Where-Object { Test-Path (Join-Path `$_.FullName 'SKILL.md') } | Move-Item -Destination '" + $suggest + "'")
    Write-Host ("Добавь в " + $Cfg + "\opencode.jsonc:")
    Write-Host ('  "skills": ["' + ($suggest -replace '\\', '/') + '"]')
  } elseif ($MattDir -notlike (Join-Path $env:USERPROFILE "*")) {
    $fwd = $MattDir -replace '\\', '/'
    Write-Host ""
    Write-Host "Добавь в $Cfg\opencode.jsonc явный путь к скиллам Мэтта:"
    Write-Host ('  "skills": ["' + $fwd + '"]')
  }
}

Write-Host ""
Write-Host "Проверка: открой opencode в любом проекте и спроси:"
Write-Host '  "перечисли доступные тебе скиллы с описаниями"'
