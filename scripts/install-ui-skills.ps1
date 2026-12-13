# install-ui-skills.ps1 — ставит UI-скиллы: ui-design из кита + frontend-design (Anthropic),
# web-design-guidelines (Vercel) и prototype (Matt Pocock) из GitHub. Windows 11, PowerShell 5.1. Идемпотентен.
# Запуск: powershell -ExecutionPolicy Bypass -File install-ui-skills.ps1
param(
    [string]$KitRoot = (Split-Path -Parent $PSScriptRoot),
    [string]$MattSkillsDir = ""
)
$ErrorActionPreference = "Continue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Say($msg, $color = "Gray") { Write-Host $msg -ForegroundColor $color }

# 1. Куда ставить скиллы Мэтта/внешние: явный параметр -> .agents -> .claude -> создаём .agents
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

# 3. Внешние скиллы: файл -> куда
$downloads = @(
    @{ Url = "https://raw.githubusercontent.com/anthropics/claude-plugins-official/main/plugins/frontend-design/skills/frontend-design/SKILL.md";
       Dst = "$MattSkillsDir\frontend-design\SKILL.md" },
    @{ Url = "https://raw.githubusercontent.com/anthropics/claude-plugins-official/main/plugins/frontend-design/skills/frontend-design/LICENSE.txt";
       Dst = "$MattSkillsDir\frontend-design\LICENSE.txt" },
    @{ Url = "https://raw.githubusercontent.com/vercel-labs/agent-skills/main/skills/web-design-guidelines/SKILL.md";
       Dst = "$MattSkillsDir\web-design-guidelines\SKILL.md" },
    @{ Url = "https://raw.githubusercontent.com/vercel-labs/agent-skills/main/skills/web-design-guidelines/references/command.md";
       Dst = "$MattSkillsDir\web-design-guidelines\references\command.md" },
    @{ Url = "https://raw.githubusercontent.com/mattpocock/skills/main/skills/engineering/prototype/SKILL.md";
       Dst = "$MattSkillsDir\prototype\SKILL.md" },
    @{ Url = "https://raw.githubusercontent.com/mattpocock/skills/main/skills/engineering/prototype/LOGIC.md";
       Dst = "$MattSkillsDir\prototype\LOGIC.md" },
    @{ Url = "https://raw.githubusercontent.com/mattpocock/skills/main/skills/engineering/prototype/UI.md";
       Dst = "$MattSkillsDir\prototype\UI.md" },
    @{ Url = "https://raw.githubusercontent.com/mattpocock/skills/main/skills/engineering/prototype/agents/openai.yaml";
       Dst = "$MattSkillsDir\prototype\agents\openai.yaml" }
)
$fail = 0
foreach ($d in $downloads) {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $d.Dst) | Out-Null
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $d.Url -OutFile $d.Dst
        if ((Get-Item $d.Dst).Length -gt 0) { Say "OK  $($d.Dst)" Green }
        else { Say "ПУСТОЙ ФАЙЛ: $($d.Dst)" Yellow; $fail++ }
    } catch {
        Say "ОШИБКА загрузки: $($d.Url)" Red; $fail++
    }
}

# 4. Итог
Say ""
Say "Итог:" Cyan
foreach ($s in @("$ocSkills\ui-design\SKILL.md", "$MattSkillsDir\frontend-design\SKILL.md", "$MattSkillsDir\web-design-guidelines\SKILL.md", "$MattSkillsDir\prototype\SKILL.md")) {
    if (Test-Path $s) { Say "  [+] $s" Green } else { Say "  [-] $s" Red }
}
if ($fail -gt 0) { Say "Были ошибки ($fail) — проверь сеть и перезапусти скрипт." Yellow }
Say "Проверка: новая сессия opencode -> @ui-design, @frontend-design, @web-design-guidelines, @prototype." Cyan
