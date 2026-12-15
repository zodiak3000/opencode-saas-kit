#!/usr/bin/env python3
"""partial-complete.py — точное продолжение фрагмента через Partial Mode (Alibaba Model Studio / DashScope).

Модель продолжает ТЕКСТ-ПРЕФИКС бесшовно (assistant prefill, "partial": true):
дописывание функции, продолжение текста в том же стиле, жёсткий старт формата.
Работает только с DashScope-совместимым endpoint и поддерживаемыми моделями Qwen
(non-thinking). Ответ API содержит ТОЛЬКО продолжение; --join склеивает префикс+продолжение.

Настройка (PowerShell, один раз):
  [Environment]::SetEnvironmentVariable("DASHSCOPE_API_KEY", "sk-...", "User")
  [Environment]::SetEnvironmentVariable("DASHSCOPE_BASE_URL",
      "https://<WorkspaceId>.ap-southeast-1.maas.aliyuncs.com/compatible-mode/v1", "User")
  (base_url своего региона/воркспейса — из консоли Model Studio; после — новый терминал)

Примеры:
  python scripts/partial-complete.py --prefix-file fragment.py --instruction "Допиши функцию, только код"
  python scripts/partial-complete.py --prefix "def fib(n):\n    if n <= 1:\n        return n\n    else:\n" --join
  python scripts/partial-complete.py --prefix-file article.md --instruction "Продолжи в том же стиле, 2 абзаца" --model qwen-plus

Ключ читается ТОЛЬКО из переменной окружения DASHSCOPE_API_KEY (не из аргументов, не из файлов).
Зависимостей нет — стандартная библиотека Python 3.8+.
Docs: https://docs.modelstudio.console.alibabacloud.com/en/model-studio/partial-mode
"""
import argparse
import json
import os
import sys
import urllib.error
import urllib.request


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")

    p = argparse.ArgumentParser(description="Продолжение префикса через Partial Mode (DashScope)")
    src = p.add_mutually_exclusive_group(required=True)
    src.add_argument("--prefix", help="текст-префикс строкой")
    src.add_argument("--prefix-file", help="файл с префиксом (UTF-8)")
    p.add_argument("--instruction", default="Продолжи фрагмент точно в том же стиле и формате. Не добавляй ничего лишнего.",
                   help="инструкция модели (user-сообщение)")
    p.add_argument("--model", default="qwen-plus", help="модель из поддерживаемых Partial Mode (default: qwen-plus)")
    p.add_argument("--max-tokens", type=int, default=2048, help="лимит токенов продолжения")
    p.add_argument("--join", action="store_true", help="вывести префикс + продолжение, а не только продолжение")
    p.add_argument("--base-url", default=os.environ.get("DASHSCOPE_BASE_URL", ""),
                   help="OpenAI-совместимый endpoint (или env DASHSCOPE_BASE_URL)")
    args = p.parse_args()

    api_key = os.environ.get("DASHSCOPE_API_KEY", "")
    if not api_key:
        print("ОШИБКА: не задана переменная окружения DASHSCOPE_API_KEY.", file=sys.stderr)
        print("Задай её (User-уровень) и открой новый терминал. Ключ: консоль Model Studio -> API keys.", file=sys.stderr)
        return 2
    base = args.base_url.rstrip("/")
    if not base:
        print("ОШИБКА: не задан DASHSCOPE_BASE_URL (или --base-url).", file=sys.stderr)
        print("Формат: https://<WorkspaceId>.<region>.maas.aliyuncs.com/compatible-mode/v1", file=sys.stderr)
        return 2

    if args.prefix_file:
        with open(args.prefix_file, encoding="utf-8") as f:
            prefix = f.read()
    else:
        prefix = args.prefix
    if not prefix:
        print("ОШИБКА: пустой префикс.", file=sys.stderr)
        return 2

    body = {
        "model": args.model,
        "max_tokens": args.max_tokens,
        "messages": [
            {"role": "user", "content": args.instruction},
            {"role": "assistant", "content": prefix, "partial": True},
        ],
    }
    req = urllib.request.Request(
        base + "/chat/completions",
        data=json.dumps(body).encode("utf-8"),
        headers={"Authorization": "Bearer " + api_key, "Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=180) as resp:
            data = json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        detail = e.read().decode("utf-8", errors="replace")[:800]
        print(f"ОШИБКА API {e.code}: {detail}", file=sys.stderr)
        if e.code in (401, 403):
            print("Проверь ключ и регион: ключи различаются по регионам, у воркспейса свой base_url.", file=sys.stderr)
        return 1
    except (urllib.error.URLError, TimeoutError) as e:
        print(f"ОШИБКА сети: {e}", file=sys.stderr)
        return 1

    try:
        continuation = data["choices"][0]["message"]["content"]
    except (KeyError, IndexError, TypeError):
        print("ОШИБКА: неожиданный формат ответа API.", file=sys.stderr)
        return 1

    sys.stdout.write(prefix + continuation if args.join else continuation)
    if not continuation.endswith("\n"):
        sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
