#!/usr/bin/env node
import {existsSync} from 'node:fs';
import {readFile, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {root, scriptsDir} from './build-common.mjs';
import {buildComponents} from './build-component.mjs';
import {buildWeb} from './build-web.mjs';

const componentHeader = Buffer.from([0, 97, 115, 109, 13, 0, 1, 0]);
const coreHeader = Buffer.from([0, 97, 115, 109, 1, 0, 0, 0]);
const defaultComponentDir = path.join(root, 'target/component');

async function main() {
  const {target, names, outputDir, componentDir, list} = parseArguments(process.argv.slice(2));
  const manifestFile = path.join(target === 'component' ? scriptsDir : componentDir, 'components.json');
  if (target === 'web' && !existsSync(manifestFile)) {
    throw new Error(`No component manifest at ${manifestFile}. Run node scripts/build.mjs --target=component first, or select its output with --component-dir PATH.`);
  }
  const entries = JSON.parse(await readFile(manifestFile, 'utf8'));
  const selected = selectComponents(entries, names);

  if (list) {
    for (const entry of selected) console.log(entry.name);
    return;
  }

  if (target === 'component') {
    await buildComponents(selected, outputDir);
  } else {
    await buildWeb(entries, selected, componentDir, outputDir);
  }
  await writeManifest(entries, outputDir, target);
}

function parseArguments(args) {
  const names = [];
  let target;
  let outputDir;
  let componentDir;
  let list = false;

  for (let i = 0; i < args.length; i++) {
    const arg = args[i];
    if (arg === '--list') {
      list = true;
    } else if (arg === '--target' || arg.startsWith('--target=')) {
      if (target !== undefined) throw new Error('Specify --target exactly once.');
      const value = arg === '--target' ? args[++i] : arg.slice('--target='.length);
      if (value !== 'component' && value !== 'web') {
        throw new Error('Expected --target=component or --target=web.');
      }
      target = value;
    } else if (arg === '--model' || arg === '--out-dir' || arg === '--component-dir') {
      const value = args[++i];
      if (!value || value.startsWith('--')) throw new Error(`Missing value for ${arg}`);
      if (arg === '--model') names.push(value);
      else if (arg === '--out-dir') outputDir = path.resolve(value);
      else componentDir = path.resolve(value);
    } else {
      throw new Error(`Unknown argument: ${arg}`);
    }
  }
  if (!target) throw new Error('Missing required --target=component or --target=web.');
  if (componentDir !== undefined && target !== 'web') {
    throw new Error('--component-dir is only supported with --target=web.');
  }
  outputDir ??= target === 'component' ? defaultComponentDir : path.join(root, 'target/web');
  componentDir ??= defaultComponentDir;
  if (target === 'web' && outputDir === componentDir) {
    throw new Error('The Web output directory must differ from the component input directory.');
  }
  return {target, names, outputDir, componentDir, list};
}

function selectComponents(entries, names) {
  if (!names.length) return entries;
  return names.map(name => {
    const entry = entries.find(entry => entry.name === name);
    if (!entry) throw new Error(`Unknown MoonBit component: ${name}`);
    return entry;
  });
}

async function writeManifest(entries, outputDir, target) {
  // A partial build must not hide components already built into this directory.
  const manifest = [];
  const extension = target === 'component' ? '.wasm' : '.core.wasm';
  const header = target === 'component' ? componentHeader : coreHeader;
  for (const entry of entries) {
    const file = path.join(outputDir, `${entry.name}${extension}`);
    if (!existsSync(file)) continue;
    if (target === 'web' && !existsSync(path.join(outputDir, `${entry.kind}.js`))) continue;
    const bytes = await readFile(file);
    if (bytes.subarray(0, header.length).equals(header)) manifest.push(entry);
  }
  await writeFile(path.join(outputDir, 'components.json'), JSON.stringify(manifest, null, 2) + '\n');
}

await main();
