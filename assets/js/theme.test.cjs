const { test } = require('node:test')
const assert = require('node:assert/strict')
const { readFileSync } = require('node:fs')
const { join } = require('node:path')
const vm = require('node:vm')

const source = readFileSync(join(__dirname, 'app.js'), 'utf8')

function element() {
  const attributes = new Map()
  const listeners = new Map()
  const classes = new Set()
  return {
    value: '',
    dataset: {},
    setAttribute: (key, value) => attributes.set(key, value),
    getAttribute: key => attributes.get(key),
    addEventListener: (name, callback) => listeners.set(name, callback),
    dispatch: name => listeners.get(name)?.(),
    classList: {
      contains: name => classes.has(name),
      toggle(name, force = !classes.has(name)) {
        if (force) classes.add(name)
        else classes.delete(name)
        return force
      }
    }
  }
}

async function start({ saved = null, dark = false, detection = 'available', storage = 'available' } = {}) {
  const root = element()
  const select = element()
  const burger = element()
  const menu = element()
  burger.dataset.target = 'navbarBasicExample'
  burger.setAttribute('aria-expanded', 'false')
  const values = new Map(saved === null ? [] : [['theme', saved]])
  const writes = []
  const windowListeners = new Map()
  let themeAtConnect
  const window = {
    addEventListener: (name, callback) => windowListeners.set(name, callback),
    get localStorage() {
      if (storage === 'unavailable') throw new Error('Storage denied')
      return {
        getItem(key) {
          if (storage === 'read-error') throw new Error('Read denied')
          return values.get(key) ?? null
        },
        setItem(key, value) {
          if (storage === 'write-error') throw new Error('Write denied')
          writes.push([key, value])
          values.set(key, value)
        }
      }
    }
  }
  if (detection !== 'missing') {
    window.matchMedia = query => {
      if (detection === 'throws') throw new Error('Detection denied')
      assert.equal(query, '(prefers-color-scheme: dark)')
      return { matches: dark }
    }
  }
  const document = {
    documentElement: root,
    getElementById: id => ({ 'theme-select': select, navbarBasicExample: menu })[id],
    querySelector: selector => {
      assert.equal(selector, "meta[name='csrf-token']")
      return { getAttribute: () => 'csrf-token' }
    },
    querySelectorAll: selector => {
      assert.equal(selector, '.navbar-burger')
      return [burger]
    }
  }
  class LiveSocket {
    constructor(path, socket, options) {
      assert.equal(path, '/live')
      assert.equal(options.params._csrf_token, 'csrf-token')
      assert.ok(options.hooks.ChessHook)
      assert.ok(options.hooks.LiveToast)
    }
    connect() { themeAtConnect = root.getAttribute('data-theme') }
  }
  const topbarCalls = []
  const topbar = {
    config() {},
    show: delay => topbarCalls.push(['show', delay]),
    hide: () => topbarCalls.push(['hide'])
  }
  const imports = {
    phoenix_html: {},
    '../css/app.css': {},
    phoenix: { Socket: class {} },
    phoenix_live_view: { LiveSocket },
    '../vendor/topbar': { default: topbar },
    live_toast: { createLiveToastHook: (duration, maxItems) => {
      assert.equal(duration, 1000)
      assert.equal(maxItems, 3)
      return {}
    } },
    './chess_hook': { default: {} }
  }
  const context = vm.createContext({ window, document })
  const app = new vm.SourceTextModule(source, { context })
  await app.link(specifier => {
    assert.ok(Object.hasOwn(imports, specifier), `Unexpected import: ${specifier}`)
    const exports = imports[specifier]
    return new vm.SyntheticModule(Object.keys(exports), function () {
      for (const [name, value] of Object.entries(exports)) this.setExport(name, value)
    }, { context })
  })
  await app.evaluate()
  assert.equal(themeAtConnect, root.getAttribute('data-theme'))
  assert.ok(window.liveSocket)
  return { root, select, burger, menu, values, writes, windowListeners, topbarCalls }
}

for (const theme of ['light', 'dark']) {
  test(`${theme} selection persists and overrides the opposite OS preference`, async () => {
    const page = await start({ dark: theme === 'light' })
    page.select.value = theme
    page.select.dispatch('change')
    assert.equal(page.root.getAttribute('data-theme'), theme)
    assert.equal(page.select.value, theme)
    assert.deepEqual(page.writes, [['theme', theme]])
    const restored = await start({ saved: page.values.get('theme'), dark: theme === 'light' })
    assert.equal(restored.root.getAttribute('data-theme'), theme)
    assert.equal(restored.select.value, theme)
    assert.deepEqual(restored.writes, [])
  })
}

test('absent and invalid preferences follow the OS without saving a default', async () => {
  for (const saved of [null, '', 'invalid', 'DARK']) {
    for (const dark of [false, true]) {
      const page = await start({ saved, dark })
      assert.equal(page.root.getAttribute('data-theme'), dark ? 'dark' : 'light')
      assert.equal(page.select.value, dark ? 'dark' : 'light')
      assert.deepEqual(page.writes, [])
    }
  }
})

test('unavailable preference detection falls back to light', async () => {
  for (const detection of ['missing', 'throws']) {
    const page = await start({ detection })
    assert.equal(page.root.getAttribute('data-theme'), 'light')
    assert.equal(page.select.value, 'light')
    assert.deepEqual(page.writes, [])
  }
})

test('storage failures do not prevent startup or subsequent selections', async () => {
  for (const storage of ['unavailable', 'read-error', 'write-error']) {
    const page = await start({ storage, dark: true })
    assert.equal(page.root.getAttribute('data-theme'), 'dark')
    assert.equal(page.select.value, 'dark')
    for (const theme of ['light', 'dark']) {
      page.select.value = theme
      page.select.dispatch('change')
      assert.equal(page.root.getAttribute('data-theme'), theme)
      assert.equal(page.select.value, theme)
    }
  }
})

test('mobile navigation and loading indicators retain their event wiring', async () => {
  const page = await start()
  for (const open of [true, false]) {
    page.burger.dispatch('click')
    assert.equal(page.burger.classList.contains('is-active'), open)
    assert.equal(page.menu.classList.contains('is-active'), open)
    assert.equal(page.burger.getAttribute('aria-expanded'), String(open))
  }
  page.windowListeners.get('phx:page-loading-start')()
  page.windowListeners.get('phx:page-loading-stop')()
  assert.deepEqual(page.topbarCalls, [['show', 300], ['hide']])
})
