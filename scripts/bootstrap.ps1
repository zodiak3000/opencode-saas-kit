#Requires -Version 5.1
<#
  Bootstrap: сам определяет стек проекта и доустанавливает недостающие инструменты.
  Windows 11, PowerShell 5.1+. Идемпотентен: установленное не трогает.

  Запуск (в каталоге проекта или с -Project):
    powershell -ExecutionPolicy Bypass -File C:\github\opencode-saas-kit\scripts\bootstrap.ps1
    powershell ... bootstrap.ps1 -Project C:\github\ai-content-zavod
    powershell ... bootstrap.ps1 -DryRun          # только план, ничего не ставит
    powershell ... bootstrap.ps1 -Stack python    # принудительный стек (auto|python|node)
    powershell ... bootstrap.ps1 -WithDocker      # заодно Docker Desktop (большой)

  Примечания: winget может показать UAC-окно (машинные установщики) — подтверди.
  После установки PATH обновляется внутри сессии; новый терминал тоже подхватит.
#>
param(
  [string]$Project = (Get-Location).Path,
  [ValidateSet("auto", "python", "node")][string]$Stack = "auto",
  [switch]$DryRun,
  [switch]$WithDocker
)
# Установка ПО: предупреждения в stderr не должны рвать скрипт (уроки PS 5.1)
$ErrorActionPreference = "Continue"

function Refresh-Path {
  $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
              [Environment]::GetEnvironmentVariable('Path', 'User')
}
function Have([string]$cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }

$Script:Results = @()
function Note([string]$name, [string]$status) {
  $Script:Results += ("{0,-12} {1}" -f $name, $status)
  Write-Host "  $name : $status"
}

function Install-Winget([string]$id, [string]$cmd) {
  if (Have $cmd) { Note $cmd "уже есть"; return $true }
  if ($DryRun) { Note $cmd "ПЛАН: winget $id"; return $false }
  Write-Host "Ставлю $id ..."
  winget install --id $id -e --silent --accept-source-agreements --accept-package-agreements 2>&1 | Out-Null
  Refresh-Path
  if (Have $cmd) { Note $cmd "установлен (winget)"; return $true }
  Note $cmd "НЕ удался winget $id"
  return $false
}

if (-not (Have winget)) {
  Write-Host "winget не найден. Обнови 'App Installer' из Microsoft Store и повтори."
  exit 1
}
if (-not (Test-Path $Project)) { Write-Host "Нет каталога проекта: $Project"; exit 1 }
$Project = (Resolve-Path $Project).Path
Push-Location $Project

# ---------- 1. Определение стека ----------
$hasPy   = (Test-Path pyproject.toml) -or (Test-Path requirements.txt) -or
           (Test-Path requirements-dev.txt) -or (Test-Path setup.py) -or (Test-Path uv.lock)
$hasNode = Test-Path package.json
if ($Stack -eq "auto") {
  if ($hasPy -and $hasNode) { $Stack = "both" }
  elseif ($hasPy)   { $Stack = "python" }
  elseif ($hasNode) { $Stack = "node" }
  elseif ((Test-Path Makefile) -and (Select-String -Path Makefile -Pattern "python|pytest" -Quiet)) { $Stack = "python" }
  elseif ((Test-Path Makefile) -and (Select-String -Path Makefile -Pattern "pnpm|npm|node" -Quiet)) { $Stack = "node" }
  else {
    Write-Host "Стек не определён (нет package.json / pyproject.toml / requirements). Укажи: -Stack python|node"
    Pop-Location; exit 1
  }
}
Write-Host "Проект: $Project"
Write-Host "Стек:   $Stack"
Write-Host ""

# ---------- 2. Общие инструменты ----------
Write-Host "== Общие инструменты =="
Install-Winget "Git.Git" "git" | Out-Null

# make: winget-пакет капризный — проверяем файл, чиним PATH, fallback scoop
if (Have make) { Note "make" "уже есть" }
elseif ($DryRun) { Note "make" "ПЛАН: winget GnuWin32.Make (fallback scoop)" }
else {
  winget install --id GnuWin32.Make -e --silent --accept-source-agreements --accept-package-agreements 2>&1 | Out-Null
  Refresh-Path
  $makeExe = "C:\Program Files (x86)\GnuWin32\bin\make.exe"
  if ((Test-Path $makeExe) -and -not (Have make)) {
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($userPath -notlike "*GnuWin32*") {
      [Environment]::SetEnvironmentVariable('Path', $userPath + ";C:\Program Files (x86)\GnuWin32\bin", 'User')
    }
    Refresh-Path
  }
  if (-not (Have make)) {
    Write-Host "winget-make не встал — пробую scoop ..."
    if (-not (Have scoop)) {
      Set-ExecutionPolicy -Scope CurrentUser RemoteSigned -Force
      Invoke-Expression (Invoke-RestMethod get.scoop.sh)
      Refresh-Path
    }
    scoop install make 2>&1 | Out-Null
    Refresh-Path
  }
  if (Have make) { Note "make" "установлен" } else { Note "make" "НЕ установлен (поставь вручную: scoop install make)" }
}

# Полезный минимальный набор из методики (маленькие, безвредные)
Install-Winget "GitHub.cli" "gh" | Out-Null
Install-Winget "BurntSushi.ripgrep.MSVC" "rg" | Out-Null
Install-Winget "jqlang.jq" "jq" | Out-Null

# Docker: проверяем, ставим только по флагу (большой, с лицензией)
if (Have docker) { Note "docker" "уже есть" }
elseif ($WithDocker) { Install-Winget "Docker.DockerDesktop" "docker" | Out-Null }
else { Note "docker" "нет (нужен для БД в интеграционных тестах; -WithDocker)" }

# ---------- 3. Стековые инструменты ----------
if ($Stack -in @("python", "both")) {
  Write-Host ""
  Write-Host "== Python =="
  $pyOk = $false
  if (Have python) { $pyOk = ((python --version 2>&1) -match "Python 3\.") }
  if (-not $pyOk) {
    if ($DryRun) { Note "python" "ПЛАН: winget Python.Python.3.12" }
    else {
      winget install --id Python.Python.3.12 -e --silent --accept-source-agreements --accept-package-agreements 2>&1 | Out-Null
      Refresh-Path
      $pyOk = (Have python) -and ((python --version 2>&1) -match "Python 3\.")
      if ($pyOk) { Note "python" "установлен" } else { Note "python" "НЕ установлен" }
    }
  } else { Note "python" "уже есть" }

  if ($pyOk -and -not $DryRun) {
    foreach ($tool in @("ruff", "mypy", "pytest", "lefthook")) {
      $mod = if ($tool -eq "lefthook") { "lefthook" } else { $tool }
      python -m pip show $mod 2>&1 | Out-Null
      if ($LASTEXITCODE -ne 0) {
        Write-Host "pip install $tool ..."
        python -m pip install --quiet $tool 2>&1 | Out-Null
        Refresh-Path
      }
      Note $tool $(if ($LASTEXITCODE -eq 0 -or (Have $tool)) { "готов" } else { "проверь вручную" })
    }
    # зависимости проекта
    if (Test-Path requirements-dev.txt) { python -m pip install -r requirements-dev.txt 2>&1 | Out-Null; Note "deps" "requirements-dev.txt" }
    elseif (Test-Path requirements.txt)   { python -m pip install -r requirements.txt 2>&1 | Out-Null; Note "deps" "requirements.txt" }
    elseif (Test-Path pyproject.toml)     { python -m pip install -e ".[dev]" 2>&1 | Out-Null
                                            if ($LASTEXITCODE -ne 0) { python -m pip install -e . 2>&1 | Out-Null }
                                            Note "deps" "pyproject (editable)" }
    else { Note "deps" "нет requirements/pyproject — создай (opencode поможет)" }
  }
}

if ($Stack -in @("node", "both")) {
  Write-Host ""
  Write-Host "== Node/TypeScript =="
  Install-Winget "OpenJS.NodeJS.LTS" "node" | Out-Null
  if (Have node) {
    if (-not (Have pnpm)) {
      if ($DryRun) { Note "pnpm" "ПЛАН: npm i -g pnpm" }
      else { npm install -g pnpm 2>&1 | Out-Null; Refresh-Path
             Note "pnpm" $(if (Have pnpm) { "установлен" } else { "НЕ установлен" }) }
    } else { Note "pnpm" "уже есть" }
    if (-not $DryRun) {
      if (Test-Path package.json) { pnpm install 2>&1 | Out-Null; Note "deps" "pnpm install" }
      pnpm add -D lefthook 2>&1 | Out-Null   # идемпотентно
      Note "lefthook" "готов (dev-зависимость)"
    }
  }
}

# opencode: проверяем; ставим через npm, если node есть
if (Have opencode) { Note "opencode" "уже есть" }
elseif (Have npm) {
  if ($DryRun) { Note "opencode" "ПЛАН: npm i -g opencode-ai" }
  else { npm install -g opencode-ai 2>&1 | Out-Null; Refresh-Path
         Note "opencode" $(if (Have opencode) { "установлен" } else { "поставь вручную: opencode.ai" }) }
}
else { Note "opencode" "нет — поставь: https://opencode.ai (или после Node: npm i -g opencode-ai)" }

# ---------- 4. Настройка проекта ----------
if (-not $DryRun) {
  Write-Host ""
  Write-Host "== Проект =="
  if ((Test-Path lefthook.yml) -or (Test-Path lefthook.yaml)) {
    if (Have lefthook) { lefthook install 2>&1 | Out-Null; Note "hooks" "lefthook install" }
    elseif (Have pnpm) { npx lefthook install 2>&1 | Out-Null; Note "hooks" "npx lefthook install" }
    else { Note "hooks" "lefthook недоступен — хуки не включены" }
  }
  # смоук главного гейта (не роняем скрипт: TODO шаблона — нормально)
  if ((Test-Path Makefile) -and (Have make)) {
    if (($Stack -eq "python") -and (Select-String -Path Makefile -Pattern "pnpm|vitest" -Quiet)) {
      Note "make check" "ПРОПУСК: Makefile шаблонный (TS), а стек Python — переведи его (opencode: 'сделай Makefile под Python: ruff/mypy/pytest')"
    } else {
      Write-Host "Смоук: make check ..."
      make check 2>&1 | Select-Object -Last 15 | Out-Host
      Note "make check" $(if ($LASTEXITCODE -eq 0) { "зелёный" } else { "красный (см. вывод выше; TODO шаблона — нормально)"})
    }
  }
}

Pop-Location
Write-Host ""
Write-Host "== Итог =="
$Script:Results | ForEach-Object { Write-Host $_ }
Write-Host ""
Write-Host "Дальше: открой НОВЫЙ терминал (PATH), cd $Project, opencode ."
if ($DryRun) { Write-Host "(это был DryRun — ничего не устанавливалось)" }
