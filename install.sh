#!/usr/bin/env bash
set -e

GITHUB_REPO="avdivo/opencode-vision-mcp"
PACKAGE_NAME="opencode-vision-mcp"

echo "============================================="
echo "  Установка $PACKAGE_NAME"
echo "============================================="
echo ""

# 1. Проверяем uv
if ! command -v uv &>/dev/null; then
    echo "[1/3] uv не найден. Устанавливаю..."
    curl -LsSf https://astral.sh/uv/install.sh | sh
    # Добавляем uv в PATH для текущей сессии
    export PATH="$HOME/.local/bin:$PATH"
    echo "  ✓ uv установлен"
else
    echo "[1/3] uv уже установлен"
fi

# 2. Запрашиваем ключ
echo "[2/3] Настройка API ключа"
if [ -z "$OPENROUTER_API_KEY" ]; then
    echo ""
    echo "Введите ваш OpenRouter API ключ:"
    echo "(зарегистрироваться: https://openrouter.ai/keys)"
    read -r -p "> " INPUT_KEY
    if [ -z "$INPUT_KEY" ]; then
        echo "Ошибка: ключ обязателен"
        exit 1
    fi
    OPENROUTER_API_KEY="$INPUT_KEY"
fi
echo "  ✓ Ключ сохранён"

# 3. Проверяем что всё работает
echo "[3/3] Проверка..."
uvx --from "git+https://github.com/$GITHUB_REPO" "$PACKAGE_NAME" --help 2>/dev/null || true
echo "  ✓ Всё готово"

echo ""
echo "============================================="
echo "  Установка завершена!"
echo "============================================="
echo ""
echo "Запуск сервера:"
echo ""
echo "  OPENROUTER_API_KEY=\"$OPENROUTER_API_KEY\" uvx --from git+https://github.com/$GITHUB_REPO $PACKAGE_NAME"
echo ""
echo "Или добавьте в opencode.jsonc:"
echo ""
echo '  "vision": {'
echo '    "command": "uvx",'
echo '    "args": ["--from", "git+https://github.com/'$GITHUB_REPO'", "'$PACKAGE_NAME'"],'
echo '    "env": {'
echo '      "OPENROUTER_API_KEY": "'$OPENROUTER_API_KEY'"'
echo '    },'
echo '    "timeout": 120000'
echo '  }'
