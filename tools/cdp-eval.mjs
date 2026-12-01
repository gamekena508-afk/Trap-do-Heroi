#!/usr/bin/env node
/* Evaluate one expression in an existing Chromium CDP page target. */

const [targetId, expression] = process.argv.slice(2)
if (!targetId || !expression) throw new Error('usage: node cdp-eval.mjs TARGET_ID EXPRESSION')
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
  socket.send(JSON.stringify({
    id,
    method: 'Runtime.evaluate',
    params: { expression, awaitPromise: true, returnByValue: true }
  }))
})
if (response.exceptionDetails) throw new Error(response.exceptionDetails.text)
console.log(JSON.stringify(response.result.value))
socket.close()
