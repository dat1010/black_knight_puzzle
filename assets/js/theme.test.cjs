const { test } = require('node:test')
const assert = require('node:assert/strict')
const { readFileSync } = require('node:fs')
const { join } = require('node:path')
const vm = require('node:vm')

const source = readFileSync(join(__dirname, 'app.js'), 'utf8')
const layout = readFileSync(join(__dirname, '../../lib/black_knight_puzzle_web/components/layouts/root.html.heex'), 'utf8')
const bootstrap = layout.match(/<script>([\s\S]*?)<\/script>/)
assert.ok(bootstrap, 'The root layout must initialize the theme inline')

function element() {
  const attributes = new Map()
  const listeners = new Map()
  const classes = new Set()
  return {
    value: '',
    dataset: {},
    setAttribute: (key, value) => attributes.set(key, value),
    getAttribute: key => attributes.get(key) ?? null,
    removeAttribute: key => attributes.delete(key),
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

async function start({ saved = null, storage = 'available' } = {}) {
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
        },
        removeItem(key) {
          if (storage === 'write-error') throw new Error('Write denied')
          values.delete(key)
        }
      }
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
  vm.runInContext(bootstrap[1], context)
  const initialTheme = root.getAttribute('data-theme')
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
  return { initialTheme, root, select, burger, menu, values, writes, windowListeners, topbarCalls }
}

test('the inline theme script precedes the stylesheet and app bundle', () => {
  assert.ok(bootstrap.index < layout.indexOf('rel="stylesheet"'))
  assert.ok(bootstrap.index < layout.indexOf('/assets/app.js'))
})

for (const theme of ['light', 'dark']) {
  test(`${theme} can be set from System and is restored before the app loads`, async () => {
    const page = await start()
    assert.equal(page.select.value, 'system')
    page.select.value = theme
    page.select.dispatch('change')
    assert.equal(page.root.getAttribute('data-theme'), theme)
    assert.equal(page.select.value, theme)
    assert.deepEqual(page.writes, [['theme', theme]])
    const restored = await start({ saved: page.values.get('theme') })
    assert.equal(restored.initialTheme, theme)
    assert.equal(restored.root.getAttribute('data-theme'), theme)
    assert.equal(restored.select.value, theme)
    assert.deepEqual(restored.writes, [])
  })
}

test('absent and invalid preferences leave theme selection to the system', async () => {
  for (const saved of [null, '', 'invalid', 'DARK']) {
    const page = await start({ saved })
    assert.equal(page.initialTheme, null)
    assert.equal(page.root.getAttribute('data-theme'), null)
    assert.equal(page.select.value, 'system')
    assert.deepEqual(page.writes, [])
  }
})

test('selecting System clears the saved override for the next page', async () => {
  const page = await start({ saved: 'dark' })
  page.select.value = 'system'
  page.select.dispatch('change')
  assert.equal(page.root.getAttribute('data-theme'), null)
  assert.equal(page.values.has('theme'), false)

  const restored = await start({ saved: page.values.get('theme') ?? null })
  assert.equal(restored.initialTheme, null)
  assert.equal(restored.select.value, 'system')
})

test('storage failures do not prevent startup or subsequent selections', async () => {
  for (const storage of ['unavailable', 'read-error', 'write-error']) {
    const page = await start({ storage })
    assert.equal(page.initialTheme, null)
    assert.equal(page.select.value, 'system')
    for (const theme of ['light', 'dark', 'system']) {
      page.select.value = theme
      page.select.dispatch('change')
      assert.equal(page.root.getAttribute('data-theme'), theme === 'system' ? null : theme)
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
