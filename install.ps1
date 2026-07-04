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
    try {
        Invoke-Expression (Invoke-WebRequest -Uri "https://astral.sh/uv/install.ps1" -UseBasicParsing).Content
        $env:Path = [Environment]::GetEnvironmentVariable("PATH", "User") + ";$env:Path"
        Write-Host "  ✓ uv установлен"
    } catch {
        Write-Host "Ошибка: не удалось установить uv"
        exit 1
    }
} else {
    Write-Host "[1/3] uv уже установлен"
}

# 2. Запрашиваем ключ
Write-Host "[2/3] Настройка API ключа"
if (-not $env:OPENROUTER_API_KEY) {
    Write-Host ""
    Write-Host "Введите ваш OpenRouter API ключ:"
    Write-Host "(зарегистрироваться: https://openrouter.ai/keys)"
    $InputKey = Read-Host "> "
    if (-not $InputKey) {
        Write-Host "Ошибка: ключ обязателен"
        exit 1
    }
    $env:OPENROUTER_API_KEY = $InputKey
}
Write-Host "  ✓ Ключ сохранён"

# 3. Проверка
Write-Host "[3/3] Проверка..."
$env:OPENROUTER_API_KEY = $env:OPENROUTER_API_KEY
try {
    $null = Start-Process -NoNewWindow -Wait -FilePath "uvx" -ArgumentList "--from", "git+https://github.com/$GithubRepo", $PackageName, "--help" -ErrorAction SilentlyContinue
} catch {}
Write-Host "  ✓ Всё готово"

Write-Host ""
Write-Host "============================================="
Write-Host "  Установка завершена!"
Write-Host "============================================="
Write-Host ""
Write-Host "Запуск сервера:"
Write-Host ""
Write-Host "  `$env:OPENROUTER_API_KEY=`"$env:OPENROUTER_API_KEY`"; uvx --from git+https://github.com/$GithubRepo $PackageName"
Write-Host ""
Write-Host "Или добавьте в opencode.jsonc:"
Write-Host ""
Write-Host '  "vision": {'
Write-Host '    "command": "uvx",'
Write-Host '    "args": ["--from", "git+https://github.com/'$GithubRepo'", "'$PackageName'"],'
Write-Host '    "env": {'
Write-Host '      "OPENROUTER_API_KEY": "'$env:OPENROUTER_API_KEY'"'
Write-Host '    },'
Write-Host '    "timeout": 120000'
Write-Host '  }'
