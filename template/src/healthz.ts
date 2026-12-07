// Минимальный пример (заменяется реальным стеком на шаге адаптации).
// Парный тест: src/healthz.test.ts — демонстрирует, где живут юнит-тесты.
export function healthz(version: string = process.env.npm_package_version ?? '0.0.0') {
  return { status: 'ok' as const, version };
}
