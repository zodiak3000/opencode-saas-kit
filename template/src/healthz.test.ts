import { describe, expect, it } from 'vitest';
import { healthz } from './healthz';

// Пример юнит-теста: поведенческий ассерт через публичный интерфейс.
// В реальной работе по скиллу tdd этот тест пишется ПЕРВЫМ и падает (red),
// затем пишется реализация (green). Факт red→green — доказательство в PR.
describe('healthz', () => {
  it('возвращает ok и версию сборки', () => {
    expect(healthz('1.2.3')).toEqual({ status: 'ok', version: '1.2.3' });
  });
});
