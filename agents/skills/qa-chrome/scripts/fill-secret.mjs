#!/usr/bin/env node
// Types a secret from `pass` into the focused field of the QA Chrome, through
// its DevTools port, so the value never reaches the agent's context.
// Focus the field first (MCP `click`), then:
//   fill-secret.mjs <pass-path> [--login] [--target <url-substring>]
// Without --login: the entry's first line (the password). With --login: the
// value of its `login:`/`user:`/`username:` line, or the last path segment.
import { execFileSync } from 'node:child_process';

const args = process.argv.slice(2);
const path = args.find((a) => !a.startsWith('--') && args[args.indexOf(a) - 1] !== '--target');
const wantLogin = args.includes('--login');
const target = args.includes('--target') ? args[args.indexOf('--target') + 1] : null;
const port = process.env.CHROME_QA_PORT ?? '9222';

if (!path) {
  console.error('usage: fill-secret.mjs <pass-path> [--login] [--target <url-substring>]');
  process.exit(2);
}

const entry = execFileSync('pass', ['show', path], { encoding: 'utf8' }).split('\n');
let value = entry[0];
if (wantLogin) {
  const line = entry.find((l) => /^(login|user|username)\s*:/i.test(l));
  value = line ? line.replace(/^[^:]*:\s*/, '') : path.split('/').pop();
}

const pages = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
const page = pages.find((p) => p.type === 'page' && (!target || p.url.includes(target)));
if (!page) {
  console.error(`no page${target ? ` matching "${target}"` : ''} on port ${port}`);
  process.exit(1);
}

const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((resolve, reject) => {
  ws.onopen = resolve;
  ws.onerror = reject;
});
ws.onmessage = (event) => {
  const msg = JSON.parse(event.data);
  if (msg.id !== 1) return;
  ws.close();
  if (msg.error) {
    console.error(`insertText failed: ${msg.error.message}`);
    process.exit(1);
  }
  console.log(`typed ${wantLogin ? 'login' : 'password'} (${value.length} chars) into ${page.url}`);
};
ws.send(JSON.stringify({ id: 1, method: 'Input.insertText', params: { text: value } }));
