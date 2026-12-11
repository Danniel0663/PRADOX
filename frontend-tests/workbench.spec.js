const { test, expect, devices } = require('@playwright/test');

const url = process.env.PRADOX_TEST_URL || 'http://127.0.0.1:8085';

test('demo tracks a daily check-in and updates progress', async ({ page }) => {
  await page.setViewportSize({ width: 1350, height: 870 });
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await page.goto(url);
  await page.getByRole('button', { name: /Explorar con datos de ejemplo/ }).click({ timeout: 35000 });
  await expect(page.getByText('Tomar agua al despertar', { exact: true })).toBeVisible({ timeout: 30000 });
  await expect(page.getByText('1 de 3', { exact: true })).toBeVisible();
  if (process.env.PRADOX_SCREENSHOT) await page.screenshot({ path: process.env.PRADOX_SCREENSHOT });
  await page.getByRole('checkbox', { name: 'Completar Leer diez páginas' }).click();
  await expect(page.getByText('2 de 3', { exact: true })).toBeVisible();
  await page.getByText('Progreso', { exact: true }).click();
  await expect(page.getByText('67% de cumplimiento', { exact: true })).toBeVisible();
  await page.getByText('30 días', { exact: true }).click();
  await expect(page.getByText('2 de 3 sesiones · últimos 30 días', { exact: true })).toBeVisible();
  expect(errors).toEqual([]);
});

test.describe('mobile', () => {
  const { defaultBrowserType, ...mobile } = devices['Pixel 7'];
  test.use(mobile);

  test('creates a scheduled habit and reads its reminder', async ({ page }) => {
    test.setTimeout(65000);
    await page.goto(url);
    await page.getByRole('button', { name: /Explorar con datos de ejemplo/ }).click({ timeout: 35000 });
    await expect(page.getByText('Mis hábitos', { exact: true })).toBeVisible({ timeout: 25000 });
    await page.getByRole('button', { name: /Nuevo hábito/ }).click();
    await page.getByRole('textbox', { name: /Nombre del hábito/ }).fill('Escribir en el diario');
    const time = page.getByRole('textbox', { name: /Recordatorio \(HH:MM\)/ });
    await time.click();
    await expect(time).toBeFocused();
    // Flutter can reconnect the web text input during focus on a touch viewport.
    await expect(async () => {
      await time.fill('00:00');
      await expect(time).toHaveValue('00:00', { timeout: 700 });
    }).toPass({ timeout: 7000 });
    await time.press('Tab');
    const saved = page.waitForResponse(response =>
      response.url().endsWith('/api/habits') && response.request().method() === 'POST');
    await page.getByRole('button', { name: /Guardar hábito/ }).click();
    const creation = await saved;
    expect(creation.status()).toBe(201);
    expect(await creation.json()).toMatchObject({ title: 'Escribir en el diario', reminder: '00:00:00' });
    await expect(page.getByText('Escribir en el diario', { exact: true })).toBeVisible();
    await page.getByRole('tab', { name: /Recordatorios/ }).click({ timeout: 7000 });
    await expect(page.getByText('Recordatorios pendientes', { exact: true })).toBeVisible();
    try {
      await expect(page.getByRole('button', { name: /Marcar aviso como leído/ })).toBeVisible();
      expect(await page.locator('body').ariaSnapshot()).toContain('Escribir en el diario');
      await page.getByRole('button', { name: /Marcar aviso como leído/ }).click();
      await expect.poll(() => page.locator('body').ariaSnapshot()).toContain('Leído');
    } catch (error) {
      console.log(await page.locator('body').ariaSnapshot());
      throw error;
    }
    expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(412);
  });
});
