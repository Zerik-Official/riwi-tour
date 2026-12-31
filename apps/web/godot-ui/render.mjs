/**
 * Draws the textures of the interface of the game from `sprites.tsx`, and the pictures of its walls from `decals.tsx`, and
 * writes them as PNG in `apps/godot`, by default in `ui/theme/textures`. It serves the page with Vite and photographs every `data-sprite` with Chrome or Edge.
 *
 *     npm run godot:ui            # in apps/web; CHROME_PATH=<executable> picks another browser
 *     npm run godot:ui yearbook   # only the textures with those names
 */
import { spawn } from "node:child_process";
import { existsSync, mkdtempSync, rmSync } from "node:fs";
import { mkdir, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import tailwindcss from "@tailwindcss/vite";
import react from "@vitejs/plugin-react";
import { createServer } from "vite";

const HERE = dirname(fileURLToPath(import.meta.url));
const GAME = resolve(HERE, "../../godot");
const INTERFACE = "ui/theme/textures";
const BROWSERS = [
  process.env.CHROME_PATH,
  "C:/Program Files/Google/Chrome/Application/chrome.exe",
  "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
  "/usr/bin/google-chrome",
  "/usr/bin/chromium",
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
];

/** Starts the browser on `url` and resolves with the function that sends it DevTools commands. */
async function openBrowser(url, profile) {
  const executable = BROWSERS.find((path) => path && existsSync(path));
  if (!executable) throw new Error("No Chrome or Edge found, set CHROME_PATH");
  const browser = spawn(executable, ["--headless=new", "--remote-debugging-port=0", `--user-data-dir=${profile}`, url]);
  const address = await new Promise((done, fail) => {
    browser.on("exit", () => fail(new Error("The browser closed before it was ready")));
    browser.stderr.on("data", (chunk) => {
      const found = /ws:\/\/([^/]+)\//.exec(String(chunk));
      if (found) done(found[1]);
    });
  });
  const targets = await (await fetch(`http://${address}/json`)).json();
  const socket = new WebSocket(targets.find((target) => target.type === "page").webSocketDebuggerUrl);
  await new Promise((done) => socket.addEventListener("open", done, { once: true }));
  const waiting = new Map();
  socket.addEventListener("message", ({ data }) => {
    const { id, result } = JSON.parse(data);
    waiting.get(id)?.(result);
  });
  let last = 0;
  const send = (method, params = {}) => new Promise((done) => {
    waiting.set(++last, done);
    socket.send(JSON.stringify({ id: last, method, params }));
  });
  return { browser, send };
}

/** Name, scale and box of every texture, once the page has drawn them. */
async function readSprites(send) {
  const expression = `JSON.stringify([...document.querySelectorAll("[data-sprite]")].map((node) => {
    const { x, y, width, height } = node.getBoundingClientRect();
    return { name: node.dataset.sprite, folder: node.dataset.folder, scale: Number(node.dataset.scale), x, y, width, height };
  }))`;
  for (let attempt = 0; attempt < 100; attempt += 1) {
    const { result } = await send("Runtime.evaluate", { expression });
    const sprites = JSON.parse(result.value ?? "[]");
    if (sprites.length > 0) {
      await send("Runtime.evaluate", { expression: "Promise.all([...document.images].map((image) => image.decode()))", awaitPromise: true });
      return JSON.parse((await send("Runtime.evaluate", { expression })).result.value);
    }
    await new Promise((done) => setTimeout(done, 100));
  }
  throw new Error("The page drew no textures");
}

const server = await createServer({
  root: HERE, configFile: false, logLevel: "error", plugins: [react(), tailwindcss()], server: { host: "127.0.0.1" },
});
await server.listen();
const profile = mkdtempSync(join(tmpdir(), "godot-ui-"));
const { browser, send } = await openBrowser(server.resolvedUrls.local[0], profile);
try {
  await send("Emulation.setDefaultBackgroundColorOverride", { color: { r: 0, g: 0, b: 0, a: 0 } });
  const wanted = process.argv.slice(2);
  const sprites = (await readSprites(send)).filter(({ name }) => wanted.length === 0 || wanted.includes(name));
  for (const { name, folder = INTERFACE, scale, ...box } of sprites) {
    const output = join(GAME, folder);
    await mkdir(output, { recursive: true });
    const { data } = await send("Page.captureScreenshot", {
      format: "png", captureBeyondViewport: true, clip: { ...box, scale },
    });
    await writeFile(join(output, `${name}.png`), Buffer.from(data, "base64"));
  }
  console.log(`${sprites.length} textures in ${GAME}`);
} finally {
  const closed = new Promise((done) => browser.once("exit", done));
  await send("Browser.close");
  await closed;
  await server.close();
  rmSync(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
}
