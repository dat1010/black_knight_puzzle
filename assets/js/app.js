// If you want to use Phoenix channels, run `mix help phx.gen.channel`
// to get started and then uncomment the line below.
// import "./user_socket.js"

// You can include dependencies in two ways.
//
// The simplest option is to put them in assets/vendor and
// import them using relative paths:
//
//     import "../vendor/some-package.js"
//
// Alternatively, you can `npm install some-package --prefix assets` and import
// them using a path starting with the package name:
//
//     import "some-package"
//

// Include phoenix_html to handle method=PUT/DELETE in forms and buttons.
import "phoenix_html"
import "../css/app.css";

// Establish Phoenix Socket and LiveView configuration.
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import topbar from "../vendor/topbar"
import { createLiveToastHook } from 'live_toast'
import ChessHook from './chess_hook'

// A saved choice overrides the OS, but an OS default is not an explicit choice.
const themeSelect = document.getElementById("theme-select")
const validTheme = value => value === "light" || value === "dark"
const applyTheme = theme => {
  document.documentElement.setAttribute("data-theme", theme)
  if (themeSelect) themeSelect.value = theme
}

let theme
try {
  const savedTheme = window.localStorage.getItem("theme")
  if (validTheme(savedTheme)) theme = savedTheme
} catch (_) {
  // Storage can be unavailable in restricted browser contexts.
}

if (!theme) {
  theme = "light"
  try {
    if (window.matchMedia("(prefers-color-scheme: dark)").matches) theme = "dark"
  } catch (_) {
    // Missing or restricted preference detection falls back to light.
  }
}

applyTheme(theme)
themeSelect?.addEventListener("change", () => {
  const selectedTheme = themeSelect.value
  if (!validTheme(selectedTheme)) return
  applyTheme(selectedTheme)
  try {
    window.localStorage.setItem("theme", selectedTheme)
  } catch (_) {
    // Keep the selection usable even if persistence is unavailable.
  }
})

// the duration for each toast to stay on screen in ms
const duration = 1000

// how many toasts to show on screen at once
const maxItems = 3

const liveToastHook = createLiveToastHook(duration, maxItems)

let csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
let liveSocket = new LiveSocket("/live", Socket, {
  params: {_csrf_token: csrfToken},
  hooks: { LiveToast: liveToastHook, ChessHook: ChessHook }
})

// Show progress bar on live navigation and form submits
topbar.config({barColors: {0: "#29d"}, shadowColor: "rgba(0, 0, 0, .3)"})
window.addEventListener("phx:page-loading-start", _info => topbar.show(300))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

// Open and close the mobile navbar menu (Bulma ships no JS for this)
document.querySelectorAll(".navbar-burger").forEach(burger => {
  burger.addEventListener("click", () => {
    const menu = document.getElementById(burger.dataset.target)
    const open = burger.classList.toggle("is-active")
    menu?.classList.toggle("is-active", open)
    burger.setAttribute("aria-expanded", String(open))
  })
})

// connect if there are any LiveViews on the page
liveSocket.connect()

// expose liveSocket on window for web console debug logs and latency simulation:
// >> liveSocket.enableDebug()
// >> liveSocket.enableLatencySim(1000)  // enabled for duration of browser session
// >> liveSocket.disableLatencySim()
window.liveSocket = liveSocket

