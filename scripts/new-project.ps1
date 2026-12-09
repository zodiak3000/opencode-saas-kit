#Requires -Version 5.1
<#
  Создаёт новый проект из шаблона на Windows.
  Запуск:
    powershell -ExecutionPolicy Bypass -File scripts\new-project.ps1 -Target C:\github\my-saas
#>
param(
  [Parameter(Mandatory = $true)][string]$Target
)
$ErrorActionPreference = "Stop"
$KitDir   = Split-Path -Parent $PSScriptRoot
$Template = Join-Path $KitDir "template"

if ((Test-Path $Target) -and (Get-ChildItem $Target -Force | Select-Object -First 1)) {
  throw "Каталог $Target не пуст - прерываю, чтобы ничего не затереть."
}

New-Item -ItemType Directory -Force $Target | Out-Null
Copy-Item -Recurse -Force (Join-Path $Template "*") $Target
Set-Location $Target

# git пишет предупреждения (LF/CRLF) в stderr; PS 5.1 при EAP=Stop превращает их
# в завершающую ошибку. На время git-блока - Continue, коды возврата проверяем сами.
$ErrorActionPreference = "Continue"
git init -b main 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { git init 2>&1 | Out-Null; git checkout -b main 2>&1 | Out-Null }
git add -A 2>&1 | Out-Null
git commit -m "chore: bootstrap agent-ready project template" 2>&1 | Out-Null
$commitCode = $LASTEXITCODE
$ErrorActionPreference = "Stop"
if ($commitCode -ne 0) {
  Write-Host "Первый коммит не сделан (настрой git: user.name / user.email) - файлы в индексе."
}

Write-Host ""
Write-Host "Проект создан: $Target"
Write-Host "Дальше:"
Write-Host "  1. Заполни TODO: AGENTS.md (стек+ВЕРСИИ), docs/project.md, docs/ontology.md"
Write-Host "  2. Адаптируй Makefile под стек; make setup; make check - должен быть зелёным"
Write-Host "     (make на Windows: winget install GnuWin32.Make)"
Write-Host "  3. pnpm add -D lefthook; npx lefthook install"
Write-Host "  4. GitHub: branch protection на main (require CI), environments staging/production"
Write-Host "  5. opencode .  ->  /spec 'первая фича'"
Write-Host ""
Write-Host "Автоустановка всего недостающего (определит стек сам):"
Write-Host ("  powershell -ExecutionPolicy Bypass -File " + (Join-Path $KitDir "scripts\bootstrap.ps1") + " -Project " + $Target)
