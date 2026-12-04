// Pattern for a verification pass: numbered screenshots, PASS/FAIL lines, summary.
import { launch, login, api, BASE, OUT } from './e2e-lib.tmp.mjs'

const results = []
const check = (step, ok, observed) => {
  results.push({ step, ok })
  console.log(`${ok ? 'PASS' : 'FAIL'} | ${step} | ${observed}`)
}

const browser = await launch()
try {
  // One context per user. Options: viewport, colorScheme ('dark'), timezoneId.
  const { page } = await login(browser, 'admin', '1q2w3E*')
  await page.goto(`${BASE}/workflows`)
  await page.waitForLoadState('networkidle').catch(() => {})
  check('workflows page loads', page.url().includes('/workflows'), page.url())
  await page.screenshot({ path: `${OUT}/01-workflows.png` })

  // Server-side assertions next to UI ones prove a value is withheld, not just hidden.
  const r = await api(page, 'GET', '/api/app/workflow-definition')
  check('API reachable as admin', r.status === 200, String(r.status))

  // Turkish pass: switch a TEST user's saved language (not admin's), reload, then switch back.
  // await api(page, 'PUT', '/api/app/me/language', { language: 'tr' })
} finally {
  await browser.close()
  const failed = results.filter((x) => !x.ok).length
  console.log(`SUMMARY: ${results.length - failed}/${results.length} passed`)
}
