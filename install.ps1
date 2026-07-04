#Requires -Version 5.1

$GithubRepo = "avdivo/opencode-vision-mcp"
$PackageName = "opencode-vision-mcp"

Write-Host "============================================="
Write-Host "  Установка $PackageName"
Write-Host "============================================="
Write-Host ""

# 1. Проверяем uv
$uvPath = Get-Command "uv" -ErrorAction SilentlyContinue
if (-not $uvPath) {
    Write-Host "[1/3] uv не найден. Устанавливаю..."
    Invoke-Expression (Invoke-WebRequest -Uri "https://astral.sh/uv/install.ps1" -UseBasicParsing).Content
    $env:Path = [Environment]::GetEnvironmentVariable("PATH", "User") + ";$env:Path"
    Write-Host "  ✓ uv установлен"
} else {
    Write-Host "[1/3] uv уже установлен"
}

# 2. Устанавливаем пакет
Write-Host "[2/3] Установка $PackageName..."
uv tool install --from "git+https://github.com/$GithubRepo" $PackageName
if ($LASTEXITCODE -ne 0) {
    Write-Host "Ошибка: не удалось установить пакет"
    exit 1
}
Write-Host "  ✓ Пакет установлен"

# 3. Спрашиваем ключ
Write-Host "[3/3] Настройка API ключа"
if (-not $env:OPENROUTER_API_KEY) {
    Write-Host ""
    Write-Host "Введите ваш OpenRouter API ключ:"
    Write-Host "(https://openrouter.ai/keys)"
    $InputKey = Read-Host "> "
    if (-not $InputKey) {
        Write-Host "Ошибка: ключ обязателен"
        exit 1
    }
    $env:OPENROUTER_API_KEY = $InputKey
}
Write-Host "  ✓ Ключ сохранён"

Write-Host ""
Write-Host "============================================="
Write-Host "  Установка завершена!"
Write-Host "============================================="
Write-Host ""
Write-Host "Сервер установлен в систему как команда:"
Write-Host "  $PackageName"
Write-Host ""
Write-Host "Запуск:"
Write-Host ""
Write-Host "  `$env:OPENROUTER_API_KEY=`"$env:OPENROUTER_API_KEY`"; $PackageName"
Write-Host ""
Write-Host "Или добавьте в opencode.jsonc:"
Write-Host ""
Write-Host '  "vision": {'
Write-Host '    "command": "'$PackageName'",'
Write-Host '    "env": {'
Write-Host '      "OPENROUTER_API_KEY": "'$env:OPENROUTER_API_KEY'"'
Write-Host '    },'
Write-Host '    "timeout": 120000'
Write-Host '  }'
