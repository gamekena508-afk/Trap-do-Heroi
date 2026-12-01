#!/usr/bin/env node
/* Automate the local Mesh2Motion UI through the existing Chromium CDP endpoint. */

import fs from 'node:fs'
import path from 'node:path'

const [inputFile, outputDir] = process.argv.slice(2)
if (!inputFile || !outputDir) {
  throw new Error('usage: node mesh2motion-cdp-rig.mjs INPUT_GLB OUTPUT_DIR')
}

const inputPath = path.resolve(inputFile)
const outPath = path.resolve(outputDir)
const downloadPath = path.join(outPath, 'downloads')
const exportedPath = path.join(outPath, 'exported-model.glb')
if (!fs.existsSync(inputPath)) throw new Error(`input does not exist: ${inputPath}`)
if (fs.existsSync(exportedPath)) throw new Error(`refusing to overwrite: ${exportedPath}`)
fs.mkdirSync(downloadPath, { recursive: true })

const target = await fetch('http://127.0.0.1:9222/json/new?http://127.0.0.1:4173/create.html', {
  method: 'PUT'
}).then(async response => {
  if (!response.ok) throw new Error(`CDP target creation failed: HTTP ${response.status}`)
  return await response.json()
})

const socket = new WebSocket(target.webSocketDebuggerUrl)
const pending = new Map()
let nextId = 1

socket.addEventListener('message', event => {
  const message = JSON.parse(event.data)
  if (!message.id) return
  const waiter = pending.get(message.id)
  if (!waiter) return
  pending.delete(message.id)
  if (message.error) waiter.reject(new Error(JSON.stringify(message.error)))
  else waiter.resolve(message.result)
})

await new Promise((resolve, reject) => {
  socket.addEventListener('open', resolve, { once: true })
  socket.addEventListener('error', reject, { once: true })
})

function send (method, params = {}) {
  const id = nextId++
  return new Promise((resolve, reject) => {
    pending.set(id, { resolve, reject })
    socket.send(JSON.stringify({ id, method, params }))
  })
}

async function evaluate (expression) {
  const result = await send('Runtime.evaluate', {
    expression,
    awaitPromise: true,
    returnByValue: true
  })
  if (result.exceptionDetails) throw new Error(result.exceptionDetails.text)
  return result.result.value
}

async function waitFor (expression, label, timeoutMs = 300000) {
  const started = Date.now()
  while (Date.now() - started < timeoutMs) {
    if (await evaluate(`Boolean(${expression})`)) return
    await new Promise(resolve => setTimeout(resolve, 1000))
  }
  throw new Error(`timeout waiting for ${label}`)
}

async function screenshot (filename) {
  const capture = await send('Page.captureScreenshot', { format: 'png', captureBeyondViewport: false })
  fs.writeFileSync(path.join(outPath, filename), Buffer.from(capture.data, 'base64'))
}

await send('Page.enable')
await send('Runtime.enable')
await send('DOM.enable')
await send('Browser.setDownloadBehavior', {
  behavior: 'allow',
  downloadPath,
  eventsEnabled: true
})
await waitFor("document.readyState === 'complete' && document.querySelector('#model-upload')", 'Mesh2Motion page')

const documentNode = await send('DOM.getDocument', { depth: -1, pierce: true })
const fileNode = await send('DOM.querySelector', {
  nodeId: documentNode.root.nodeId,
  selector: '#model-upload'
})
await send('DOM.setFileInputFiles', { nodeId: fileNode.nodeId, files: [inputPath] })

await waitFor(
  "document.querySelector('#load-skeleton-button') && getComputedStyle(document.querySelector('#load-skeleton-tools')).display !== 'none'",
  'model import',
  300000
)
// Template de esqueleto por argumento. Estava fixo em `human`, o que serve para
// personagem e monstro bípede — mas a vaca é quadrúpede, e forçar o Humano nela
// produziria a mesma classe de defeito que o goblin de cabeça enorme teve.
// O Mesh2Motion desta máquina oferece: human, fox, bird, dragon, kaiju, spider,
// snake, fish, horse.
const TEMPLATE = (process.argv[4] || 'human').toLowerCase()
await evaluate(`(() => {
  document.querySelector('#auto-align-model-button')?.click()
  const skeleton = document.querySelector('#skeleton-selection')
  const alvo = [...skeleton.options].find(o => o.value === '${TEMPLATE}')
    || [...skeleton.options].find(o => new RegExp('${TEMPLATE}', 'i').test(o.textContent))
  if (alvo) skeleton.value = alvo.value
  skeleton.dispatchEvent(new Event('change', { bubbles: true }))
  const hands = document.querySelector('#hand-skeleton-selection')
  if (hands) {
    hands.value = 'simplified-hand'
    hands.dispatchEvent(new Event('change', { bubbles: true }))
  }
  return skeleton.value
})()`)
await waitFor(
  `document.querySelector('#skeleton-selection')?.value === '${TEMPLATE}' && !document.querySelector('#load-skeleton-button')?.disabled`,
  `${TEMPLATE} skeleton selection`,
  30000
)
await new Promise(resolve => setTimeout(resolve, 1500))
await evaluate("document.querySelector('#load-skeleton-button').click()")

await waitFor(
  "document.querySelector('#action_bind_pose') && getComputedStyle(document.querySelector('#skeleton-step-actions')).display !== 'none'",
  'skeleton editing step',
  120000
)
await screenshot('01-skeleton-fit.png')
await evaluate("document.querySelector('#action_bind_pose').click()")

await waitFor(
  "document.querySelectorAll('#animations-items input[type=checkbox]').length > 0 && document.querySelector('#export-button')",
  'skinning and animation library',
  600000
)
// A lista pedida era fixa e escrita para o template Humano. No Horse ela não
// existe, e o script morria com "required NPC animations unavailable" sem dizer
// o que HAVIA — que é a informação de que se precisa.
//
// Agora: tenta a lista ideal, e se não achar o bastante, cai para as primeiras
// animações realmente disponíveis. O log passa a mostrar o catálogo do template.
const catalogo = await evaluate(`(() => [...document.querySelectorAll('#animations-items input[type=checkbox]')].map(i => i.name))()`)
console.log(`[rig] template=${TEMPLATE} animacoes disponiveis=${catalogo.length}`)
console.log(`[rig] catalogo=${JSON.stringify(catalogo.slice(0, 40))}`)
const selected = await evaluate(`(() => {
  const ideal = ['Idle_A', 'Walk', 'Jog', 'Idle_Talking', 'Greeting',
                 'Idle', 'Walking', 'Trot', 'Run', 'Eat', 'Graze']
  const todos = [...document.querySelectorAll('#animations-items input[type=checkbox]')]
  const found = []
  for (const name of ideal) {
    const input = todos.find(i => i.name === name)
    if (!input) continue
    input.checked = true
    input.dispatchEvent(new Event('change', { bubbles: true }))
    found.push(name)
  }
  // Rede de segurança: sem nenhuma da lista ideal, pega as cinco primeiras.
  if (found.length < 2) {
    for (const input of todos.slice(0, 5)) {
      input.checked = true
      input.dispatchEvent(new Event('change', { bubbles: true }))
      found.push(input.name)
    }
  }
  return found
})()`)
if (!Array.isArray(selected) || selected.length < 2) {
  throw new Error(`nenhuma animacao selecionavel no template ${TEMPLATE}; catalogo=${JSON.stringify(catalogo)}`)
}
console.log(`[rig] selecionadas=${JSON.stringify(selected)}`)
await evaluate("document.querySelector('#animations-items').dispatchEvent(new MouseEvent('click', { bubbles: true })); true")
await waitFor("document.querySelector('#export-button') && !document.querySelector('#export-button').disabled", 'export button')
await screenshot('02-animations-selected.png')
await evaluate("document.querySelector('#export-button').click()")

const downloadedGlb = path.join(downloadPath, 'exported-model.glb')
const defaultDownloadedGlb = path.join(process.env.HOME, 'Downloads', 'exported-model.glb')
const startedDownload = Date.now()
while (!fs.existsSync(downloadedGlb) && !fs.existsSync(defaultDownloadedGlb) && Date.now() - startedDownload < 300000) {
  await new Promise(resolve => setTimeout(resolve, 1000))
}
const actualDownload = fs.existsSync(downloadedGlb) ? downloadedGlb : defaultDownloadedGlb
if (!fs.existsSync(actualDownload)) throw new Error('Mesh2Motion export did not arrive')
fs.renameSync(actualDownload, exportedPath)

console.log(JSON.stringify({
  status: 'succeeded',
  target_id: target.id,
  input: inputPath,
  output: exportedPath,
  animations: selected
}))
socket.close()
