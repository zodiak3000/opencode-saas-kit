// partial-complete.ts — плагин opencode (V2 Plugin API): нативный инструмент partial_complete.
// Partial Mode (Alibaba Model Studio / DashScope): модель бесшовно продолжает переданный префикс.
// Установка: файл в ~/.config/opencode/plugins/ (install-global.ps1 копирует сам), перезапуск opencode.
// Требует переменные окружения: DASHSCOPE_API_KEY и DASHSCOPE_BASE_URL (OpenAI-совместимый endpoint
// своего региона/воркспейса, вида https://<WorkspaceId>.<region>.maas.aliyuncs.com/compatible-mode/v1).
// Docs: https://docs.modelstudio.console.alibabacloud.com/en/model-studio/partial-mode
import { Plugin } from "@opencode/plugin"

export default Plugin.define({
  id: "partial-complete",
  async setup(ctx) {
    await ctx.tool.transform((editor) => {
      editor.add({
        name: "partial_complete",
        description:
          "Бесшовно продолжить текстовый префикс через Partial Mode (Qwen/DashScope): " +
          "дописать код с заданного места, продолжить текст в том же стиле, начать ответ с нужного формата. " +
          "Возвращает только продолжение (join=true — префикс+продолжение). " +
          "Требует env DASHSCOPE_API_KEY и DASHSCOPE_BASE_URL.",
        input: {
          type: "object",
          properties: {
            prefix: {
              type: "string",
              description: "Текст-префикс, который модель продолжит ровно с этого места",
            },
            instruction: {
              type: "string",
              description: "Инструкция модели (user-сообщение). По умолчанию: продолжить в том же стиле и формате",
            },
            model: {
              type: "string",
              description: "Модель DashScope с поддержкой Partial Mode (non-thinking). По умолчанию qwen-plus",
            },
            join: {
              type: "boolean",
              description: "true — вернуть префикс+продолжение; false/omitempty — только продолжение",
            },
            max_tokens: {
              type: "number",
              description: "Лимит токенов продолжения (по умолчанию 2048)",
            },
          },
          required: ["prefix"],
          additionalProperties: false,
        },
        execute: async (input, context) => {
          const p = input as {
            prefix: string
            instruction?: string
            model?: string
            join?: boolean
            max_tokens?: number
          }
          const apiKey = process.env.DASHSCOPE_API_KEY
          const base = (process.env.DASHSCOPE_BASE_URL ?? "").replace(/\/+$/, "")
          if (!apiKey || !base) {
            return {
              content:
                "ОШИБКА: не заданы переменные окружения DASHSCOPE_API_KEY / DASHSCOPE_BASE_URL. " +
                "Задай их на уровне пользователя (User) и перезапусти opencode из нового терминала. " +
                "Ключ и base_url — из консоли Alibaba Model Studio (ключи различаются по регионам).",
            }
          }
          if (!p.prefix) {
            return { content: "ОШИБКА: пустой префикс (prefix)." }
          }
          let resp: Response
          try {
            resp = await fetch(base + "/chat/completions", {
              method: "POST",
              headers: {
                Authorization: "Bearer " + apiKey,
                "Content-Type": "application/json",
              },
              body: JSON.stringify({
                model: p.model ?? "qwen-plus",
                max_tokens: p.max_tokens ?? 2048,
                messages: [
                  {
                    role: "user",
                    content:
                      p.instruction ??
                      "Продолжи фрагмент точно в том же стиле и формате. Не добавляй ничего лишнего.",
                  },
                  { role: "assistant", content: p.prefix, partial: true },
                ],
              }),
              signal: context.signal,
            })
          } catch (e) {
            return { content: "ОШИБКА сети при запросе к DashScope: " + String(e) }
          }
          if (!resp.ok) {
            const detail = (await resp.text().catch(() => "")).slice(0, 800)
            return { content: "ОШИБКА API " + resp.status + ": " + detail }
          }
          const data = (await resp.json().catch(() => null)) as
            | { choices?: { message?: { content?: string } }[] }
            | null
          const continuation = data?.choices?.[0]?.message?.content
          if (typeof continuation !== "string") {
            return { content: "ОШИБКА: неожиданный формат ответа API (нет choices[0].message.content)." }
          }
          return { content: p.join ? p.prefix + continuation : continuation }
        },
      })
    })
  },
})
