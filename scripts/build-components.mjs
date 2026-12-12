import {spawnSync} from 'node:child_process';
import {copyFileSync, mkdirSync, mkdtempSync, readFileSync, renameSync, rmSync, writeFileSync} from 'node:fs';
import {join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const wit = 'computation.wit';
const bindgenVersion = 'wit-bindgen-cli 0.63.0';

function run(command, ...args) {
  const {error, status, stdout, stderr} = spawnSync(command, args, {
    cwd: root, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'],
  });
  if (error) throw error;
  if (status !== 0) throw new Error(`${command} failed\n${stdout}${stderr}`);
  return stdout;
}

function buildComponent({name, kind, package: target, factory = kind}, staging) {
  const packageDir = `build/components/${name}`;
  const packageName = `computation/models/${packageDir}`;
  const adapterDir = join(root, packageDir, 'gen', 'world', kind);
  mkdirSync(join(root, packageDir), {recursive: true});
  run('wit-bindgen', 'moonbit', wit, '--world', kind, '--ignore-module-file',
    '--project-name', packageName, '--out-dir', packageDir);

  // wit-bindgen 0.63.0 frees the payload but leaves the result record allocated.
  const ffi = join(adapterDir, 'ffi.mbt');
  const original = readFileSync(ffi, 'utf8');
  const patched = original.replace(
    /(^pub fn wasmExport\w+PostReturn\(p0 : Int\) -> Unit \{\n[\s\S]*?)^}/gm,
    '$1      mbt_ffi_free(p0)\n}',
  );
  if (original === patched) throw new Error(`Unexpected post-return code in ${ffi}`);
  writeFileSync(ffi, patched);

  writeFileSync(join(adapterDir, 'moon.pkg'), `import {
  "computation/models/${target}" @target,
  "computation/models/runtime",
  "computation/models/utils",
}
warnings = "-44-27"
`);
  copyFileSync(join(root, 'scripts', 'adapters', `${kind}.mbt`), join(adapterDir, 'implementation.mbt'));
  const [sessionType, sessionFactory] = kind === 'model'
    ? ['Session', 'session']
    : ['CompilerSession', 'compiler_session'];
  writeFileSync(join(adapterDir, 'session.mbt'),
    `let machine : @runtime.${sessionType} = @runtime.${sessionFactory}(@target.${factory}())\n`);

  const messages = run('moon', 'build', '--target', 'wasm', '--release', '--deny-warn', '--output-json', `${packageDir}/gen`);
  const artifact = messages.trim().split('\n').filter(Boolean).map(line => JSON.parse(line)).find(
    message => (message.$message_type ?? message.type) === 'artifact' && message.package === `${packageName}/gen`,
  );
  if (!artifact?.path) throw new Error(`MoonBit did not report a Wasm artifact for ${name}`);

  const embedded = join(root, packageDir, 'embedded.wasm');
  const component = join(staging, `${name}.wasm`);
  run('wasm-tools', 'component', 'embed', wit, artifact.path, '--world', kind,
    '--encoding', 'utf16', '--output', embedded);
  run('wasm-tools', 'component', 'new', embedded, '--output', component);
  run('wasm-tools', 'validate', component);
  console.log(`Built ${name}`);
}

if (process.argv.length !== 3) throw new Error('Usage: node scripts/build-components.mjs OUTPUT_DIR');
const output = resolve(process.argv[2]);
const components = JSON.parse(readFileSync(join(root, 'components.json'), 'utf8'));
const foundVersion = run('wit-bindgen', '--version').trim();
if (foundVersion !== bindgenVersion) throw new Error(`Expected ${bindgenVersion}, found ${foundVersion}`);

mkdirSync(output, {recursive: true});
const staging = mkdtempSync(join(output, '.components-'));
try {
  for (const entry of components) buildComponent(entry, staging);
  for (const {name} of components) renameSync(join(staging, `${name}.wasm`), join(output, `${name}.wasm`));
} finally {
  rmSync(staging, {recursive: true, force: true});
}
