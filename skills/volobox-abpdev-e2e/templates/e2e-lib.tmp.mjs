// Volobox e2e helper: real-form sign-in, bearer-token capture, authenticated API calls.
// Copy into react/ as *.tmp.mjs (module resolution for @playwright/test follows the script path),
// and delete it when done.
import { chromium } from '@playwright/test'
export const BASE = 'http://localhost:5173'
// Set E2E_OUT to a folder in the session scratchpad; never under react/e2e/.output (wiped per run).
export const OUT = process.env.E2E_OUT ?? '/tmp/volobox-e2e'

export async function launch() {
  return chromium.launch({ headless: true })
}

async function fillStable(locator, value) {
  for (let i = 0; i < 20; i++) {
    await locator.fill(value)
    await new Promise((r) => setTimeout(r, 150))
    if ((await locator.inputValue()) === value) return
  }
  throw new Error('field did not keep value')
}

export async function login(browser, userName, password, opts = {}) {
  const context = await browser.newContext({
    viewport: opts.viewport ?? { width: 1440, height: 900 },
    colorScheme: opts.colorScheme ?? 'light',
    ignoreHTTPSErrors: true,
    locale: opts.locale ?? 'en-US',
    timezoneId: opts.timezoneId ?? 'Europe/Istanbul',
  })
  if (opts.language) {
    await context.addInitScript((lng) => { try { window.localStorage.setItem('volobox.language', lng) } catch {} }, opts.language)
  }
  const page = await context.newPage()
  page.on('request', (request) => {
    const header = request.headers()['authorization']
    if (header && header.startsWith('Bearer ')) page.__accessToken = header.slice(7)
  })
  await page.goto(BASE + '/')
  const loginButton = page.getByRole('button', { name: /^(login|giriş yap)$/i })
  await loginButton.waitFor({ state: 'visible', timeout: 60000 })
  await loginButton.click()
  await page.waitForURL(/Account\/Login/i, { timeout: 60000 })
  const user = page.locator('input[name="LoginInput.UserNameOrEmailAddress"], #LoginInput_UserNameOrEmailAddress').first()
  const pass = page.locator('input[name="LoginInput.Password"], #LoginInput_Password').first()
  await user.waitFor({ state: 'visible', timeout: 60000 })
  await fillStable(user, userName)
  await fillStable(pass, password)
  await page.locator('button[type="submit"][name="Action"], button[type="submit"]').first().click()
  await page.waitForURL((url) => url.toString().startsWith(BASE) && !/Account\/Login|signin-oidc|callback/i.test(url.toString()), { timeout: 60000 })
  await page.waitForLoadState('networkidle', { timeout: 60000 }).catch(() => {})
  return { context, page }
}

export async function token(page) {
  for (let i = 0; i < 50 && !page.__accessToken; i++) await page.waitForTimeout(200)
  if (page.__accessToken) return page.__accessToken
  return page.evaluate(() => {
    for (const store of [window.sessionStorage, window.localStorage]) {
      for (let i = 0; i < store.length; i++) {
        const key = store.key(i)
        if (key && key.startsWith('oidc.user:')) {
          return JSON.parse(store.getItem(key)).access_token
        }
      }
    }
    return null
  })
}

export async function api(page, method, path, body) {
  const accessToken = await token(page)
  return page.evaluate(
    async ({ method, path, body, accessToken }) => {
      const res = await fetch(path, {
        method,
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json',
          'X-Requested-With': 'XMLHttpRequest',
        },
        body: body ? JSON.stringify(body) : undefined,
      })
      const text = await res.text()
      let json = null
      try { json = JSON.parse(text) } catch {}
      return { status: res.status, json, text: json ? undefined : text.slice(0, 400) }
    },
    { method, path, body, accessToken }
  )
}
