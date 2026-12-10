#!/usr/bin/env node
// 中文化校验：检查 public/data/skills.json 里每个条目是否都有中文 title + blurb。
// 用法：node tools/check-zh.mjs [--json]
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const data = JSON.parse(readFileSync(resolve(root, 'public/data/skills.json'), 'utf8'));
const copy = JSON.parse(readFileSync(resolve(root, 'data/copy.zh.json'), 'utf8')).copies || {};

const missing = [];
for (const s of data.skills) {
  const zh = copy[s.name] || {};
  const lacksTitle = !zh.title || !zh.title.trim();
  const lacksBlurb = !zh.blurb || !zh.blurb.trim();
  if (lacksTitle || lacksBlurb) {
    missing.push({ name: s.name, kind: s.kind, scope: s.scope, lacksTitle, lacksBlurb });
  }
}

if (process.argv.includes('--json')) {
  console.log(JSON.stringify({ total: data.skills.length, missing: missing.length, items: missing }, null, 2));
} else {
  console.log(`技能总数: ${data.skills.length}`);
  console.log(`已中文化: ${data.skills.length - missing.length}`);
  console.log(`未中文化: ${missing.length}`);
  if (missing.length) {
    console.log('\n未中文化清单:');
    for (const m of missing) {
      const lack = [m.lacksTitle && 'title', m.lacksBlurb && 'blurb'].filter(Boolean).join('+');
      console.log(`  [${m.kind}] ${m.name}  (缺 ${lack})`);
    }
  }
}

process.exit(missing.length ? 1 : 0);
