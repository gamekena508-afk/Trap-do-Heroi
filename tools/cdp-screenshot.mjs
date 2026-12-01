#!/usr/bin/env node
/* Capture a PNG from an existing Chromium CDP page target. */

import fs from 'node:fs'
import path from 'node:path'

const [targetId, outputFile] = process.argv.slice(2)
if (!targetId || !outputFile) throw new Error('usage: node cdp-screenshot.mjs TARGET_ID OUTPUT_PNG')
const targets = await fetch('http://127.0.0.1:9222/json/list').then(response => response.json())
const target = targets.find(item => item.id === targetId)
if (!target) throw new Error(`target not found: ${targetId}`)
const socket = new WebSocket(target.webSocketDebuggerUrl)
const pending = new Map()
let nextId = 1
socket.addEventListener('message', event => {
  const message = JSON.parse(event.data)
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
const id = nextId++
const response = await new Promise((resolve, reject) => {
  pending.set(id, { resolve, reject })
  socket.send(JSON.stringify({ id, method: 'Page.captureScreenshot', params: { format: 'png' } }))
})
const outputPath = path.resolve(outputFile)
fs.mkdirSync(path.dirname(outputPath), { recursive: true })
fs.writeFileSync(outputPath, Buffer.from(response.data, 'base64'))
console.log(outputPath)
socket.close()
