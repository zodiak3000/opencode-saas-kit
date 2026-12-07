import { test, expect } from '@playwright/test';

// Смоук-сценарий: работает локально (webServer поднимет dev) и против staging
// (E2E_BASE_URL=https://staging... make test-e2e). Первый e2e из списка
// ключевых сценариев docs/project.md — дальше пополняется по скиллу tdd.
test('healthz: сервис жив и отдаёт версию', async ({ request }) => {
  const res = await request.get('/healthz');
  expect(res.status()).toBe(200);
  const body = await res.json();
  expect(body.status).toBe('ok');
  expect(body.version).toBeTruthy();
});
