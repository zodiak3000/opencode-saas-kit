#Requires -Version 5.1
<#
  Еженедельная автоматизация kit:
  1) по каждому проекту — обход @improve-codebase-architecture (только отчёт, без гриллинга)
     + сбор «сигналов kit» → docs/reviews/weekly-DATE.md в проекте;
  2) ревизия глобального конфига по скиллу kit-steward → proposals/weekly-DATE.md
     с предложениями что добавить / убрать / объединить. Конфиг НЕ меняется.

  Применение предложений: в opencode → /kit propose (посмотреть) → /kit apply 1,3,5.

  Первый запуск (регистрация задачи на понедельник 09:00, список проектов сохраняется):
    powershell -ExecutionPolicy Bypass -File weekly-review.ps1 -Projects C:\github\birthday -Register
  Ручной прогон без планировщика:
    powershell -ExecutionPolicy Bypass -File weekly-review.ps1
  Изменить день/время: -Register -Day Friday -Time 18:30 (день — по-английски).

  Примечание: задача выполняется под текущим пользователем и только при входе в систему;
  opencode run использует модель из глобального конфига.
#>
param(
  [string[]]$Projects,
  [switch]$Register,
  [string]$Day = "Monday",
  [string]$Time = "09:00",
  [string]$TaskName = "OpenCode Weekly Kit Review"
)
$ErrorActionPreference = "Stop"

# Каталог конфига opencode
$Cfg = ""
try { $Cfg = (& opencode debug paths config 2>$null | Select-Object -First 1).Trim() } catch {}
if ($Cfg -match '\.jsonc?$') { $Cfg = Split-Path -Parent $Cfg }
if (-not $Cfg) { $Cfg = Join-Path $env:USERPROFILE ".config\opencode" }

$ProjectsFile = Join-Path $Cfg "kit-projects.json"
if ($Projects) {
  ConvertTo-Json -InputObject @($Projects) | Set-Content $ProjectsFile -Encoding UTF8
  Write-Host "Список проектов сохранён: $ProjectsFile"
}

if ($Register) {
  $scriptPath = $MyInvocation.MyCommand.Path
  $action = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`""
  $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $Day -At $Time
  Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger `
    -Description "Weekly opencode kit review: architecture survey + config proposals" -Force | Out-Null
  Write-Host "Задача зарегистрирована: '$TaskName' — еженедельно, $Day $Time."
  Write-Host "Проверка: Get-ScheduledTask -TaskName '$TaskName'; ручной запуск: Start-ScheduledTask -TaskName '$TaskName'"
  exit 0
}

# Список проектов
if (-not (Test-Path $ProjectsFile)) {
  throw "Нет списка проектов. Запусти: weekly-review.ps1 -Projects C:\github\project1, C:\github\project2 -Register"
}
$List = @(Get-Content $ProjectsFile -Raw | ConvertFrom-Json)
if ($List.Count -eq 0) { throw "Список проектов пуст: $ProjectsFile" }

$Date = Get-Date -Format "yyyy-MM-dd"
$LogDir = Join-Path $Cfg "reports"
New-Item -ItemType Directory -Force $LogDir | Out-Null
$ReportPaths = @()

foreach ($p in $List) {
  if (-not (Test-Path $p)) { Write-Host "ПРОПУСК (нет каталога): $p"; continue }
  $reportRel = "docs/reviews/weekly-$Date.md"
  $reportAbs = Join-Path $p $reportRel
  $log = Join-Path $LogDir ("weekly-" + $Date + "-" + (Split-Path $p -Leaf) + ".log")
  Write-Host "=== Обход проекта: $p ==="

  $prompt = @"
Еженедельный обзор. Работай в режиме read-only для кода: единственный файл, который ты создаёшь, — отчёт $reportRel (создай каталог при необходимости). Не коммить, не меняй другие файлы, не задавай вопросов — тебе никто не ответит.

1. Загрузи скилл @improve-codebase-architecture и проведи обход: направление — горячие точки из git log за последнюю неделю (нет активности — шире). ТОЛЬКО отчёт, без гриллинга. Отчёт сохрани в MARKDOWN (не HTML): по каждому кандидату — файлы, проблема, решение, польза, сила рекомендации (Strong / Worth exploring / Speculative); в конце — топ-рекомендация.
2. Добавь раздел «Сигналы kit»: что мешало работе за неделю — просмотри docs/progress.md, git log, свежие отчёты ревью. Ищи: отказы permissions, отсутствующие/неудобные скиллы, правила, которые нарушались, процедуры, повторённые вручную. Каждый сигнал — с фактом-подтверждением.
3. Если скилл improve-codebase-architecture недоступен — сделай обзор сам по его принципам (глубокие модули, deletion test, горячие точки) и отметь это в отчёте.

Итог: файл $reportRel. В ответ выведи 5 строк саммари.
"@
  Push-Location $p
  $ErrorActionPreference = "Continue"   # stderr opencode — не повод рвать прогон
  try {
    opencode run $prompt *>&1 | Tee-Object -FilePath $log
    if ($LASTEXITCODE -ne 0) { Write-Host "opencode завершился с кодом $LASTEXITCODE (лог: $log)" }
  } catch { Write-Host "ОШИБКА запуска opencode в ${p}: $_" }
  $ErrorActionPreference = "Stop"
  Pop-Location
  if (Test-Path $reportAbs) { $ReportPaths += $reportAbs }
}

# Фаза 2: ревизия глобального конфига
Write-Host "=== Ревизия конфига: $Cfg ==="
$reportsJoined = if ($ReportPaths) { $ReportPaths -join "; " } else { "(отчётов проектов нет)" }
$log2 = Join-Path $LogDir ("weekly-" + $Date + "-config.log")

$prompt2 = @"
Еженедельная ревизия глобального конфига opencode. Загрузи скилл kit-steward. Ты находишься в каталоге конфига.

Входные данные:
- отчёты проектов за неделю: $reportsJoined
- git log этого каталога за 7 дней (если репо есть)
- текущие AGENTS.md, agents/, commands/, skills/, opencode.jsonc

Задача: создай proposals/weekly-$Date.md — предложения что ДОБАВИТЬ, что УБРАТЬ, что ОБЪЕДИНИТЬ/ПЕРЕНЕСТИ, по формату скилла kit-steward (таблица + точный текст каждого изменения + сигнал-обоснование + риск). Кандидаты без сигнала не предлагай. Проверь бюджет AGENTS.md (≤70 строк) и дубли ID скиллов.

САМ КОНФИГ НЕ МЕНЯЙ: никаких правок AGENTS.md/скиллов/агентов/команд — только файл proposals. Не коммить. В ответ выведи 5 строк саммари: сколько предложений и топ-3.
"@
Push-Location $Cfg
$ErrorActionPreference = "Continue"
try {
  opencode run $prompt2 *>&1 | Tee-Object -FilePath $log2
} catch { Write-Host "ОШИБКА ревизии конфига: $_" }
$ErrorActionPreference = "Stop"
Pop-Location

Write-Host ""
Write-Host "Готово. Предложения: $Cfg\proposals\weekly-$Date.md"
Write-Host "Разбор и применение: открой opencode → /kit propose → /kit apply <номера>"
