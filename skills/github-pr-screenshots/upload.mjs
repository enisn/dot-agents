// Uploads image files to GitHub as user attachments (https://github.com/user-attachments/assets/...)
// through a visible browser the user signs in to once. The gh CLI and REST API cannot do this upload.
//
// Usage:
//   node upload.mjs --repo owner/name --pr 123 [--out map.json] [--login-timeout 900] [--hydrate-seconds 10]
//                   file1.png [file2.png ...]
//
// Files go through the PR's new-comment box, one at a time; the comment is never submitted and the box is
// cleared afterwards, also on failure. Prints a JSON array of { file, url } (and writes it to --out when given).
// The box is attached through its own input[type=file] when the form still has one (the older markup), else
// through GitHub's "Paste, drop, or click to add files" button and the file chooser it opens (the React box,
// which has no file input until clicked).
import { chromium } from 'playwright-core'
import { mkdirSync, writeFileSync, existsSync } from 'node:fs'
import { homedir } from 'node:os'
import { basename, join, resolve } from 'node:path'

const args = process.argv.slice(2)
const option = (name, fallback) => {
  const index = args.indexOf(`--${name}`)
  if (index === -1) return fallback
  const [, value] = args.splice(index, 2)
  return value
}
const repo = option('repo')
const pr = option('pr')
const out = option('out')
const loginTimeoutSeconds = Number(option('login-timeout', '900'))
const hydrateSeconds = Number(option('hydrate-seconds', '10'))
const profileDir = option(
  'profile',
  join(homedir(), '.local', 'share', 'claude-github-browser')
)
const files = args.map((file) => resolve(file))

if (!repo || !pr || files.length === 0) {
  console.error('Usage: node upload.mjs --repo owner/name --pr 123 [--out map.json] file...')
  process.exit(2)
}
for (const file of files) {
  if (!existsSync(file)) {
    console.error(`Missing file: ${file}`)
    process.exit(2)
  }
}

// The profile holds the user's GitHub session cookies: keep it private to the user.
mkdirSync(profileDir, { recursive: true, mode: 0o700 })

const ATTACHMENT_URL = /https:\/\/github\.com\/user-attachments\/assets\/[0-9a-f-]+/g
const prUrl = `https://github.com/${repo}/pull/${pr}`

const context = await chromium.launchPersistentContext(profileDir, {
  headless: false,
  viewport: { width: 1280, height: 900 },
})
const page = context.pages()[0] ?? (await context.newPage())

const signedInAs = async () =>
  page
    .locator('meta[name="user-login"]')
    .first()
    .getAttribute('content', { timeout: 5000 })
    .catch(() => null)

let textarea = null
try {
  await page.goto(prUrl)
  if (!(await signedInAs())) {
    await page.goto(`https://github.com/login?return_to=${encodeURIComponent(`/${repo}/pull/${pr}`)}`)
    console.error('Sign in to GitHub in the opened browser window; waiting…')
    const deadline = Date.now() + loginTimeoutSeconds * 1000
    while (!(await signedInAs())) {
      if (Date.now() > deadline) throw new Error('Timed out waiting for GitHub sign-in.')
      await page.waitForTimeout(2000)
    }
    await page.goto(prUrl)
  }
  console.error(`Signed in to GitHub as ${await signedInAs()}.`)

  textarea = page
    .locator('#new_comment_field, textarea[placeholder*="comment" i], textarea[aria-label*="comment" i]')
    .last()
  await textarea.waitFor({ state: 'attached', timeout: 60000 }).catch(() => {
    throw new Error(`No new-comment box found on ${prUrl} (GitHub's markup may have changed).`)
  })
  // The uploader only works once the page has hydrated; attaching earlier times out with no URL.
  // ('networkidle' never settles on GitHub, so wait for 'load' plus a fixed pause.)
  await page.waitForLoadState('load')
  await page.waitForTimeout(hydrateSeconds * 1000)

  const formInput = textarea.locator('xpath=ancestor::form[1]').locator('input[type="file"]').first()
  const addFiles = page.getByRole('button', { name: /click to add files/i }).last()
  let attach
  if ((await formInput.count()) > 0) {
    console.error('Attaching through the comment form\'s file input.')
    attach = (file) => formInput.setInputFiles(file)
  } else if ((await addFiles.count()) > 0) {
    console.error('Attaching through the "click to add files" button.')
    attach = async (file) => {
      const [fileChooser] = await Promise.all([
        page.waitForEvent('filechooser', { timeout: 15000 }),
        addFiles.click(),
      ]).catch((error) => {
        throw new Error(`Clicking "click to add files" opened no file chooser: ${error.message}`)
      })
      await fileChooser.setFiles(file)
    }
  } else {
    throw new Error(
      'The comment box has neither an input[type=file] in its form nor a "click to add files" button; ' +
        'inspect the new-comment form on the PR page.'
    )
  }

  const results = []
  // GitHub writes <!-- Failed to upload "name" --> into the box when an upload fails; without this check
  // the loop would wait out the whole timeout. Retry the file a few times, then stop with a clear error.
  const FAILED_UPLOAD = /<!--\s*Failed to upload[^>]*-->/g
  for (const file of files) {
    let url = null
    for (let attempt = 1; attempt <= 3 && !url; attempt++) {
      const before = new Set((await textarea.inputValue()).match(ATTACHMENT_URL) ?? [])
      await attach(file)
      const deadline = Date.now() + 240000
      let failed = false
      while (!url && !failed) {
        if (Date.now() > deadline) throw new Error(`Upload timed out: ${basename(file)}`)
        await page.waitForTimeout(500)
        const value = await textarea.inputValue()
        url = (value.match(ATTACHMENT_URL) ?? []).find((u) => !before.has(u)) ?? null
        if (!url && FAILED_UPLOAD.test(value)) {
          failed = true
          FAILED_UPLOAD.lastIndex = 0
          console.error(`GitHub reported a failed upload for ${basename(file)} (attempt ${attempt} of 3).`)
          await textarea.fill(value.replace(FAILED_UPLOAD, '').trimEnd() + '\n')
          await page.waitForTimeout(3000)
        }
      }
    }
    if (!url) throw new Error(`Upload failed three times: ${basename(file)}`)
    results.push({ file: basename(file), url })
    console.error(`${basename(file)} → ${url}`)
  }

  const json = JSON.stringify(results, null, 2)
  if (out) writeFileSync(out, json)
  console.log(json)
} finally {
  // Never post the scratch comment; clearing through fill() also clears GitHub's saved draft, so do it on
  // failure too.
  if (textarea && (await textarea.count().catch(() => 0)) > 0) {
    await textarea.fill('').catch((error) => console.error(`Could not clear the comment box: ${error.message}`))
    await page.waitForTimeout(500)
  }
  await context.close()
}
