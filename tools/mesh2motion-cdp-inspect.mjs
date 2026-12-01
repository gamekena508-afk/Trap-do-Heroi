#!/usr/bin/env node
/* Inspect the visible workflow state of local Mesh2Motion CDP tabs. */

const targets = await fetch('http://127.0.0.1:9222/json/list').then(response => response.json())
for (const target of targets.filter(item => item.type === 'page' && item.url.includes('/create.html'))) {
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
  const send = (method, params = {}) => {
    const id = nextId++
    return new Promise((resolve, reject) => {
      pending.set(id, { resolve, reject })
      socket.send(JSON.stringify({ id, method, params }))
    })
  }
  const result = await send('Runtime.evaluate', {
    expression: `(() => {
      const state = selector => {
        const element = document.querySelector(selector)
        return element ? { display: getComputedStyle(element).display, disabled: Boolean(element.disabled) } : null
      }
      return {
        title: document.title,
        modelUploadFiles: document.querySelector('#model-upload')?.files?.length ?? -1,
        loadModel: state('#load-model-tools'),
        loadSkeleton: state('#load-skeleton-tools'),
        skeletonActions: state('#skeleton-step-actions'),
        bindButton: state('#action_bind_pose'),
        animations: document.querySelectorAll('#animations-items input[type=checkbox]').length,
        skeletonOptions: [...(document.querySelector('#skeleton-selection')?.options ?? [])].map(option => ({ text: option.textContent, value: option.value, selected: option.selected })),
        text: document.body.innerText.slice(0, 1200)
      }
    })()`,
    returnByValue: true
  })
  console.log(JSON.stringify({ id: target.id, url: target.url, state: result.result.value }))
  socket.close()
}
