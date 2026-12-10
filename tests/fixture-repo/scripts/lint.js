'use strict';

// Minimal dependency-free lint for the fixture: flags debug output and leftover TODOs in src/.
const fs = require('node:fs');
const path = require('node:path');

const root = path.join(__dirname, '..', 'src');
const rules = [
  { re: /\bconsole\.log\(/, msg: 'console.log left in source' },
  { re: /\bdebugger\b/, msg: 'debugger statement' },
  { re: /\b(TODO|FIXME)\b/, msg: 'leftover TODO/FIXME' },
];

let problems = 0;
for (const file of fs.readdirSync(root).filter((f) => f.endsWith('.js'))) {
  const lines = fs.readFileSync(path.join(root, file), 'utf8').split(/\r?\n/);
  lines.forEach((line, i) => {
    for (const r of rules) {
      if (r.re.test(line)) {
        console.error(`src/${file}:${i + 1}: ${r.msg}`);
        problems++;
      }
    }
  });
}
if (problems) {
  console.error(`${problems} problem(s)`);
  process.exit(1);
}
console.log('lint: clean');
