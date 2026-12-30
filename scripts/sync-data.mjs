import fs from 'node:fs';
import path from 'node:path';

const rootDir = process.cwd();
const sourceDir = path.join(rootDir, 'data');

const targets = [
  path.join(rootDir, 'apps', 'studio', 'public', 'data'),
  path.join(rootDir, 'apps', 'mobile', 'assets', 'data'),
];

if (!fs.existsSync(sourceDir)) {
  console.error(`No se encontró la carpeta fuente: ${sourceDir}`);
  process.exit(1);
}

for (const target of targets) {
  const parentApp = path.dirname(path.dirname(target));
  if (!fs.existsSync(parentApp)) continue;

  fs.mkdirSync(target, { recursive: true });
  fs.cpSync(sourceDir, target, { recursive: true, force: true });
  console.log(`Sincronizado: data/ -> ${path.relative(rootDir, target)}`);
}
