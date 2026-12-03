import {existsSync} from 'node:fs';
import {copyFile, mkdir, mkdtemp, readFile, readdir, rm, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {run} from './build-common.mjs';

export async function buildWeb(entries, selected, componentDir, outputDir) {
  for (const entry of selected) {
    const file = path.join(componentDir, `${entry.name}.wasm`);
    if (!existsSync(file)) throw new Error(`Missing component: ${file}. Build it with node scripts/build.mjs --target=component first.`);
  }
  run('jco', ['--version'], {capture: true});
  await mkdir(outputDir, {recursive: true});
  const sharedBindings = new Map();
  for (const kind of new Set(selected.map(entry => entry.kind))) {
    const sharedFile = path.join(outputDir, `${kind}.js`);
    // Partial builds must remain compatible with components already using this file.
    if (entries.some(entry => entry.kind === kind && !selected.includes(entry)) && existsSync(sharedFile)) {
      sharedBindings.set(kind, await readFile(sharedFile, 'utf8'));
    }
  }
  for (const entry of selected) {
    await transpileComponent(entry, path.join(componentDir, `${entry.name}.wasm`), outputDir, sharedBindings);
    console.log(`Built Web assets for ${entry.name}: ${outputDir}`);
  }
}

async function transpileComponent(entry, componentWasm, outputDir, sharedBindings) {
  const browserDir = await mkdtemp(path.join(outputDir, '.transpile-'));
  try {
    run('jco', [
      'transpile', componentWasm, '--out-dir', browserDir, '--name', entry.kind,
      '--instantiation', 'async', '--no-typescript', '--base64-cutoff', '0',
    ], {capture: true});
    const coreFile = `${entry.kind}.core.wasm`;
    const coreFiles = (await readdir(browserDir)).filter(file => file.endsWith('.wasm'));
    if (coreFiles.length !== 1 || coreFiles[0] !== coreFile) {
      throw new Error(`Expected one core Wasm module for ${entry.name}, found: ${coreFiles.join(', ')}`);
    }

    const bindings = await readFile(path.join(browserDir, `${entry.kind}.js`), 'utf8');
    const shared = sharedBindings.get(entry.kind);
    if (shared !== undefined && shared !== bindings) {
      throw new Error(`Cannot share ${entry.kind}.js for ${entry.name}: generated bindings differ. If the toolchain changed, rebuild all components of this kind together.`);
    }
    if (shared === undefined) {
      await writeFile(path.join(outputDir, `${entry.kind}.js`), bindings);
      sharedBindings.set(entry.kind, bindings);
    }
    await copyFile(path.join(browserDir, coreFile), path.join(outputDir, `${entry.name}.core.wasm`));
    await rm(path.join(outputDir, `${entry.name}.js`), {force: true});
  } finally {
    await rm(browserDir, {recursive: true, force: true});
  }
}

