# install-skills.ps1 — все внешние скиллы методики (интервью + UI) + ui-design из кита.
# Windows 11, PowerShell 5.1. Идемпотентен: существующие скиллы пропускает; -Update — обновить из GitHub.
# Запуск: powershell -ExecutionPolicy Bypass -File install-skills.ps1
param(
    [string]$KitRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$MattSkillsDir = "",
    [switch]$Update
)
$ErrorActionPreference = "Continue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
function Say($msg, $color = "Gray") { Write-Host $msg -ForegroundColor $color }

# 1. Каталог внешних скиллов: параметр -> .agents -> .claude -> создаём .agents
if (-not $MattSkillsDir) {
    foreach ($c in @("$env:USERPROFILE\.agents\skills", "$env:USERPROFILE\.claude\skills")) {
        if (Test-Path $c) { $MattSkillsDir = $c; break }
    }
    if (-not $MattSkillsDir) { $MattSkillsDir = "$env:USERPROFILE\.agents\skills" }
}
New-Item -ItemType Directory -Force -Path $MattSkillsDir | Out-Null
Say "Внешние скиллы: $MattSkillsDir" Cyan

# 2. ui-design из кита -> конфиг opencode
$ocSkills = "$env:USERPROFILE\.config\opencode\skills"
New-Item -ItemType Directory -Force -Path $ocSkills | Out-Null
$src = Join-Path $KitRoot "global\skills\ui-design"
if (Test-Path $src) {
    Copy-Item $src (Join-Path $ocSkills "ui-design") -Recurse -Force
    Say "OK  ui-design -> $ocSkills\ui-design" Green
} else {
    Say "ПРОПУСК: не найден $src (обнови кит из архива)" Yellow
}

# 3. Внешние скиллы: имя -> источник -> файлы (папки целиком, со всеми FORMAT/refs)
$matt = "https://raw.githubusercontent.com/mattpocock/skills/main/skills"
$skills = @(
    @{ Name = "grilling"; Base = "$matt/productivity/grilling";
       Files = @("SKILL.md", "agents/openai.yaml") },
    @{ Name = "domain-modeling"; Base = "$matt/engineering/domain-modeling";
       Files = @("SKILL.md", "ADR-FORMAT.md", "GLOSSARY-FORMAT.md", "agents/openai.yaml") },
    @{ Name = "grill-with-docs"; Base = "$matt/engineering/grill-with-docs";
       Files = @("SKILL.md", "agents/openai.yaml") },
    @{ Name = "codebase-design"; Base = "$matt/engineering/codebase-design";
       Files = @("SKILL.md", "DEEPENING.md", "DESIGN-IT-TWICE.md", "agents/openai.yaml") },
    @{ Name = "prototype"; Base = "$matt/engineering/prototype";
       Files = @("SKILL.md", "LOGIC.md", "UI.md", "agents/openai.yaml") },
    @{ Name = "frontend-design";
       Base = "https://raw.githubusercontent.com/anthropics/claude-plugins-official/main/plugins/frontend-design/skills/frontend-design";
       Files = @("SKILL.md", "LICENSE.txt") },
    @{ Name = "web-design-guidelines";
       Base = "https://raw.githubusercontent.com/vercel-labs/agent-skills/main/skills/web-design-guidelines";
       Files = @("SKILL.md", "references/command.md") }
)
$installed = 0; $skipped = 0; $failed = 0
foreach ($s in $skills) {
    $dst = Join-Path $MattSkillsDir $s.Name
    if ((Test-Path (Join-Path $dst "SKILL.md")) -and -not $Update) {
        Say "=   $($s.Name) — уже есть, не трогаю (обновить: -Update)" DarkGray
        $skipped++; continue
    }
    $ok = $true
    foreach ($f in $s.Files) {
        $target = Join-Path $dst $f
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
        try {
            Invoke-WebRequest -UseBasicParsing -Uri "$($s.Base)/$f" -OutFile $target
            if ((Get-Item $target).Length -le 0) { $ok = $false }
        } catch {
            $ok = $false
            Say "    ошибка загрузки: $f" Red
        }
    }
    if ($ok) { Say "OK  $($s.Name)" Green; $installed++ }
    else { Say "ERR $($s.Name) — не докачался, проверь сеть и перезапусти" Yellow; $failed++ }
}

# 4. Итог
Say ""
Say "Итог: установлено $installed, пропущено (уже есть) $skipped, ошибок $failed" Cyan
Say "Проверка: новая сессия opencode -> @grilling, @grill-with-docs, @ui-design, @prototype в автодополнении." Cyan
Say "Коллизий нет: code-review/tdd Мэтта install-global.ps1 переименовывает в *-matt." Cyan
