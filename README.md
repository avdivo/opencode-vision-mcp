# opencode-vision-mcp

MCP-сервер для распознавания изображений. Отправляет картинку в OpenRouter AI и возвращает текстовое описание.

Использует две модели для надёжности: быструю (primary) и запасную (fallback).

## Установка и запуск

### 1. Установите `uv` (если ещё нет)

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

### 2. Получите ключ OpenRouter

Зарегистрируйтесь на [openrouter.ai](https://openrouter.ai/), создайте API-ключ.
Пополните баланс (хватит $1 надолго — ~5000 скриншотов).

### 3. Запустите одной командой

```bash
OPENROUTER_API_KEY="sk-or-v1-..." uvx opencode-vision-mcp
```

### 4. Или добавьте в opencode.jsonc

```jsonc
{
  "mcp": {
    "vision": {
      "command": "uvx",
      "args": ["opencode-vision-mcp"],
      "env": {
        "OPENROUTER_API_KEY": "sk-or-v1-..."
      },
      "timeout": 120000
    }
  }
}
```

## Настройка (опционально)

Модели можно переопределить через переменные окружения:

| Переменная | По умолчанию | Описание |
|-----------|-------------|---------|
| `OPENROUTER_API_KEY` | — | **Обязательно.** Ключ API OpenRouter |
| `VISION_MODEL` | `google/gemma-4-31b-it` | Основная модель |
| `VISION_FALLBACK_MODEL` | `qwen/qwen3-vl-32b-instruct` | Запасная модель |

```bash
OPENROUTER_API_KEY="sk-or-v1-..." \
  VISION_MODEL="google/gemma-4-31b-it" \
  VISION_FALLBACK_MODEL="qwen/qwen3-vl-32b-instruct" \
  uvx opencode-vision-mcp
```

## Как это работает

Сервер читает stdin/stdout по протоколу JSON-RPC (MCP).

Инструмент: `read_image(file_path, prompt?)`

- `file_path` — путь к изображению
- `prompt` — вопрос по картинке (по умолчанию "Опиши, что изображено на картинке")

Сервер:
1. Кодирует изображение в base64
2. Отправляет в OpenRouter (primary модель)
3. Если primary не ответила за 30 секунд — шлёт fallback модели
4. Возвращает текстовый ответ

## Цена

- Primary модель: ~$0.0002 за скриншот
- Fallback модель: ~$0.0004 за скриншот
- primary срабатывает в большинстве случаев
