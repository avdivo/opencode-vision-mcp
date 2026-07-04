import json
import sys
import os
import base64
import traceback
import requests

API_KEY = os.environ.get("OPENROUTER_API_KEY", "")
PRIMARY_MODEL = os.environ.get("VISION_MODEL", "google/gemma-4-31b-it")
FALLBACK_MODEL = os.environ.get("VISION_FALLBACK_MODEL", "qwen/qwen3-vl-32b-instruct")
OPENROUTER_URL = "https://openrouter.ai/api/v1/chat/completions"


def encode_image(file_path: str) -> str:
    with open(file_path, "rb") as f:
        data = f.read()
    ext = os.path.splitext(file_path)[1].lower()
    mime = {
        ".jpg": "image/jpeg",
        ".jpeg": "image/jpeg",
        ".png": "image/png",
        ".webp": "image/webp",
        ".gif": "image/gif",
        ".bmp": "image/bmp",
    }.get(ext, "image/png")
    b64 = base64.b64encode(data).decode("utf-8")
    return f"data:{mime};base64,{b64}"


def try_model(model: str, file_path: str, prompt: str) -> tuple:
    data_uri = encode_image(file_path)
    payload = {
        "model": model,
        "messages": [
            {
                "role": "user",
                "content": [
                    {"type": "text", "text": prompt},
                    {"type": "image_url", "image_url": {"url": data_uri}},
                ],
            }
        ],
        "max_tokens": 2000,
    }
    headers = {
        "Authorization": f"Bearer {API_KEY}",
        "Content-Type": "application/json",
    }
    resp = requests.post(OPENROUTER_URL, json=payload, headers=headers, timeout=30)
    if resp.status_code != 200:
        return None, f"Ошибка API ({resp.status_code})"
    result = resp.json()
    msg = result.get("choices", [{}])[0].get("message", {})
    content = msg.get("content", "")
    if not content:
        return None, "(пустой ответ)"
    return content, None


def analyze_image(
    file_path: str, prompt: str = "Опиши, что изображено на картинке"
) -> str:
    if not os.path.isfile(file_path):
        return f"Ошибка: файл не найден: {file_path}"
    if not API_KEY:
        return (
            "Ошибка: не задан OPENROUTER_API_KEY. "
            "Укажите его в переменной окружения или в env секции opencode.jsonc"
        )
    content, err = try_model(PRIMARY_MODEL, file_path, prompt)
    if content is not None:
        return content
    fallback_err = err
    content, err = try_model(FALLBACK_MODEL, file_path, prompt)
    if content is not None:
        return f"{content}\n\n(основная модель {PRIMARY_MODEL} не ответила, использована {FALLBACK_MODEL})"
    return f"Ошибка: основная модель ({PRIMARY_MODEL}): {fallback_err}; запасная ({FALLBACK_MODEL}): {err}"


def send_response(id, result):
    msg = {"jsonrpc": "2.0", "id": id, "result": result}
    sys.stdout.write(json.dumps(msg, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def send_error(id, code, message, data=None):
    err = {"jsonrpc": "2.0", "id": id, "error": {"code": code, "message": message}}
    if data:
        err["error"]["data"] = data
    sys.stdout.write(json.dumps(err, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def send_log(msg):
    payload = {
        "jsonrpc": "2.0",
        "method": "notifications/message",
        "params": {"level": "info", "data": msg},
    }
    sys.stdout.write(json.dumps(payload, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def handle_request(req):
    method = req.get("method")
    params = req.get("params", {})
    id = req.get("id")

    if method == "initialize":
        send_response(
            id,
            {
                "protocolVersion": "2024-11-05",
                "capabilities": {"tools": {}},
                "serverInfo": {"name": "opencode-vision-mcp", "version": "1.0.0"},
            },
        )
        return True

    elif method in ("notifications/initialized", "notifications/cancelled"):
        return True

    elif method == "ping":
        if id is not None:
            send_response(id, {})
        return True

    elif method == "tools/list":
        send_response(
            id,
            {
                "tools": [
                    {
                        "name": "read_image",
                        "description": (
                            "Анализирует изображение: распознаёт текст, объекты, сцены. "
                            "Принимает путь к файлу и опциональный вопрос."
                        ),
                        "inputSchema": {
                            "type": "object",
                            "properties": {
                                "file_path": {
                                    "type": "string",
                                    "description": (
                                        "Абсолютный путь к файлу изображения "
                                        "(.jpg, .png, .webp, .bmp)"
                                    ),
                                },
                                "prompt": {
                                    "type": "string",
                                    "description": (
                                        "Вопрос или инструкция по картинке "
                                        "(по умолчанию: 'Опиши, что изображено на картинке')"
                                    ),
                                },
                            },
                            "required": ["file_path"],
                        },
                    }
                ]
            },
        )
        return True

    elif method == "tools/call":
        name = params.get("name")
        args = params.get("arguments", {})
        if name == "read_image":
            file_path = args.get("file_path", "")
            prompt = args.get("prompt", "Опиши, что изображено на картинке")
            if not file_path:
                send_error(id, -32000, "Параметр 'file_path' обязателен")
                return True
            result = analyze_image(file_path, prompt)
            send_response(id, {"content": [{"type": "text", "text": result}]})
        else:
            send_error(id, -32601, f"Инструмент '{name}' не найден")
        return True

    else:
        if id is not None:
            send_error(id, -32601, f"Метод '{method}' не поддерживается")
        return True


def main():
    if not API_KEY:
        send_log("Предупреждение: OPENROUTER_API_KEY не задан")
    buffer = ""
    for line in sys.stdin:
        buffer += line
        while True:
            try:
                obj, idx = json.JSONDecoder().raw_decode(buffer)
                buffer = buffer[idx:].lstrip()
                handle_request(obj)
            except json.JSONDecodeError:
                break
            except Exception as e:
                send_log(f"Unhandled error: {traceback.format_exc()}")


if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        err_data = {"error": str(e), "traceback": traceback.format_exc()}
        sys.stderr.write(json.dumps(err_data, ensure_ascii=False) + "\n")
        sys.stderr.flush()
