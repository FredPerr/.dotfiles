---
name: test-playwright
description: Write or extend Playwright E2E tests using a fixed e2e/ structure (page objects, fixtures, data, helpers, global setup). Use when the user asks for E2E tests, Playwright tests, or a new page object.
---
# Playwright E2E

Follow the existing `e2e/` structure. If the project has none, scaffold it as below.

## Structure

```
e2e/
  data/        Static test data (users, constants)
  helpers/     Pure utilities (API calls, storage paths)
  pages/       One page object per page or layout: <name>.page.ts
  fixtures/    Extended `test` with auth and page objects: <name>.fixture.ts
  setup/       global.setup.ts, plus per-concern setup (users.setup.ts)
  teardown/    global.teardown.ts
  tests/       <feature>/<name>.test.ts, grouped by feature
```

`playwright.config.ts`: `testDir: './e2e/tests'`, `globalSetup`, `globalTeardown`, `baseURL` from env, one `chromium` project, traces/screenshots/video kept on failure.

## Rules

- Files are kebab-case with a role suffix: `login.page.ts`, `app-layout.fixture.ts`, `login.test.ts`.
- Tests never contain locators or URLs. They call page object methods.
- Locator priority: `getByRole` > `getByLabel` > `getByText` > `getByTestId`. No CSS or XPath.
- Never use `waitForTimeout`. Rely on web-first assertions (`expect(locator).toBeVisible()`).
- Tests are independent and run in parallel. Do not share state between tests.
- Authenticate once in global setup and reuse `storageState`. Log in through the UI only when testing login.
- Test data comes from `data/`. No inline credentials in tests.
- Each test covers one behavior, named as `should ...` or a plain behavior sentence.
- Import `test` and `expect` from the fixture when the test needs auth, otherwise from `@playwright/test`.

## Page object

Locators are getters, actions are async methods, and `expectLoaded` asserts the URL. `goTo` navigates then calls `expectLoaded`.

```ts
import { expect, Page } from '@playwright/test'

export class LoginPage {
  readonly page: Page

  constructor(page: Page) {
    this.page = page
  }

  get emailInput() {
    return this.page.getByLabel('Email')
  }

  get passwordInput() {
    return this.page.getByLabel('Password')
  }

  get loginButton() {
    return this.page.getByRole('button', { name: 'Login' })
  }

  async expectLoaded() {
    await expect(this.page).toHaveURL('/session/login')
  }

  async goTo() {
    await this.page.goto('/session/login')
    await this.expectLoaded()
  }

  async login(email: string, password: string) {
    await this.emailInput.fill(email)
    await this.passwordInput.fill(password)
    await this.loginButton.click()
  }
}
```

Shared layout (navbar, user menu) gets its own page object. Navigation targets are kept in a map and used by a private `navigate` method.

## Data

`satisfies` keeps keys literal while checking the shape. `slug` names the stored auth file.

```ts
export type E2EUser = { email: string; password: string; slug: string }

export const USERS = {
  default_user: { email: 'e2e-default@example.com', password: '...', slug: 'default-user' },
  admin_user: { email: 'e2e-admin@example.com', password: '...', slug: 'admin-user' },
} satisfies Record<string, E2EUser>
```

```ts
// helpers/storage.helper.ts
export function getAuthStorageStatePath(userSlug: string): string {
  return `playwright/.auth/${userSlug}.json`
}
```

## playwright/.auth

`playwright/.auth/` holds one Playwright `storageState` JSON file per user (cookies and `localStorage` with the session tokens), named `<slug>.json`.

- Global setup generates the files on every run. They are never edited by hand or committed. Add `playwright/.auth` to `.gitignore`.
- Fixtures load a file with `browser.newContext({ storageState: getAuthStorageStatePath(slug) })`, so each test starts already logged in.
- The path is built only through `getAuthStorageStatePath`. Do not hardcode it elsewhere.
- Tokens expire. Regenerating on each run keeps them fresh, so do not cache the folder between runs.
- Users that must start logged out (login, register) are skipped in setup and use the plain `@playwright/test` `page`.

```
playwright/.auth/
  default-user.json
  admin-user.json
```

## Global setup

Seed backend state, create one `storageState` file per user, then close. Teardown reverts the seed.

```ts
// setup/global.setup.ts
import { FullConfig, chromium } from '@playwright/test'
import { setupUsers } from './users.setup'

async function globalSetup(config: FullConfig) {
  const browser = await chromium.launch()
  const page = await browser.newPage()
  await setupUsers(page, config.metadata.apiBaseUrl, config.metadata.frontendUrl)
  await browser.close()
}
export default globalSetup
```

`setupUsers` authenticates each user through the API, writes the tokens to `localStorage`, saves `page.context().storageState({ path: getAuthStorageStatePath(slug) })`, then clears storage. Skip users that must start logged out (registration).

## Fixture

An `userSlug` option selects the authenticated user per test file. The fixture builds a context from that user's storage state.

```ts
import { test as base, expect } from '@playwright/test'
import { AppLayout } from '../pages/app-layout.page'
import { DashboardPage } from '../pages/dashboard.page'
import { getAuthStorageStatePath } from '../helpers/storage.helper'
import { USERS } from '../data/users'

type AppFixtures = { appLayout: AppLayout; userSlug?: string }

export const test = base.extend<AppFixtures>({
  userSlug: [USERS.default_user.slug, { option: true }],
  page: async ({ browser, userSlug }, use) => {
    if (!userSlug) throw new Error('userSlug is required. Use test.use({ userSlug })')
    const context = await browser.newContext({ storageState: getAuthStorageStatePath(userSlug) })
    const page = await context.newPage()
    await new DashboardPage(page).goTo()
    await use(page)
    await context.close()
  },
  appLayout: async ({ page }, use) => {
    const layout = new AppLayout(page)
    await expect(layout.appNavbar).toBeVisible()
    await use(layout)
  },
})
export { expect }
```

## Tests

Unauthenticated flow, using `@playwright/test` directly:

```ts
import { test } from '@playwright/test'
import { LoginPage } from '../../pages/login.page'
import { DashboardPage } from '../../pages/dashboard.page'
import { USERS } from '../../data/users'

test.describe('Login', () => {
  let loginPage: LoginPage

  test.beforeEach(async ({ page }) => {
    loginPage = new LoginPage(page)
    await loginPage.goTo()
  })

  test('valid credentials should login', async ({ page }) => {
    await loginPage.login(USERS.default_user.email, USERS.default_user.password)
    await new DashboardPage(page).expectLoaded()
  })

  test('invalid credentials should not login', async () => {
    await loginPage.login(USERS.default_user.email, 'INVALID_PASSWORD')
    await loginPage.expectLoaded()
  })
})
```

Authenticated flow, using the fixture and a specific user:

```ts
import { expect, test } from '../../fixtures/app-layout.fixture'
import { DashboardPage } from '../../pages/dashboard.page'
import { USERS } from '../../data/users'

test.describe('Navigation for demo tenant', () => {
  let dashboardPage: DashboardPage

  test.use({ userSlug: USERS.demo_tenant_user.slug })

  test.beforeEach(async ({ page }) => {
    dashboardPage = new DashboardPage(page)
    await dashboardPage.goTo()
  })

  test('should see dashboard content', async () => {
    await expect(dashboardPage.seeAllRecommendationsLink).toBeVisible()
  })

  test('should navigate to commitments', async ({ appLayout }) => {
    await appLayout.goToCommitments()
  })
})
```

## Adding a test

1. Find or create the page object in `pages/`. Add only the locators and actions the test needs.
2. Pick the user in `data/users.ts`. Add one if the scenario needs a distinct state, and make sure setup seeds it.
3. Write the test in `tests/<feature>/<name>.test.ts`.
4. Run `npx playwright test <file>` and confirm it passes, then run it twice to check for flakiness.

## Running

```
pnpm playwright test                 # all
pnpm playwright test path/to.test.ts # one file
pnpm playwright test --ui            # debug
```
