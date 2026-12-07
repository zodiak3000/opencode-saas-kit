import { defineConfig } from 'vitest/config';

export default defineConfig({
  test: {
    // Юнит — рядом с кодом; контрактные тесты модулей — в __tests__; интеграция — packages/
    include: [
      'src/**/*.test.ts',
      'modules/**/__tests__/**/*.test.ts',
      'packages/**/*.test.ts',
    ],
    environment: 'node',
    // Интеграционные тесты ходят в РЕАЛЬНУЮ тестовую БД (docker compose), не в моки.
    // В CI DATABASE_URL уже задан на service-контейнер Postgres.
    env: {
      DATABASE_URL:
        process.env.DATABASE_URL ?? 'postgresql://app:app@localhost:5432/app_test',
    },
    testTimeout: 10_000,
  },
});
