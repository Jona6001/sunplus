// Genera todos los íconos de la app (Android, web e iOS) a partir de design.mjs.
//
//   cd frontend/branding
//   npm install
//   npm run icons
//
// Sobrescribe los PNG de android/, web/ e ios/ y actualiza icon.svg.

import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import zlib from 'node:zlib';
import { Resvg } from '@resvg/resvg-js';
import { backgroundSvg, iconSvg, OUTER_RADIUS } from './design.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const frontend = join(here, '..');

// Zonas seguras: el ícono adaptable de Android garantiza un círculo de 66 dp
// dentro de un lienzo de 108 dp; el maskable de la web, un círculo del 80 %.
const ADAPTIVE_SCALE = (512 * 66 / 108) / OUTER_RADIUS;
const MASKABLE_SCALE = (512 * 0.8) / OUTER_RADIUS * 0.95;

function render(svg, size) {
  return new Resvg(svg, { fitTo: { mode: 'width', value: size } }).render();
}

function write(path, data) {
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, data);
  console.log('  ', path.slice(frontend.length + 1).replaceAll('\\', '/'));
}

function pngRgba(svg, size) {
  return render(svg, size).asPng();
}

// ---- PNG RGB sin canal alfa (lo exige el App Store para el ícono de iOS) ----
const CRC_TABLE = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});
function crc32(buf) {
  let c = 0xffffffff;
  for (const b of buf) c = CRC_TABLE[(c ^ b) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}
function chunk(type, data) {
  const body = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(body));
  return Buffer.concat([len, body, crc]);
}
function pngRgb(svg, size) {
  const img = render(svg, size);
  const { width, height, pixels } = img;
  const raw = Buffer.alloc((width * 3 + 1) * height);
  for (let y = 0; y < height; y++) {
    const row = y * (width * 3 + 1);
    for (let x = 0; x < width; x++) {
      const src = (y * width + x) * 4, dst = row + 1 + x * 3;
      raw[dst] = pixels[src]; raw[dst + 1] = pixels[src + 1]; raw[dst + 2] = pixels[src + 2];
    }
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0); ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8; ihdr[9] = 2; // 8 bits, RGB
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk('IHDR', ihdr),
    chunk('IDAT', zlib.deflateSync(raw, { level: 9 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

// ---------------------------------------------------------------------------

const rounded = iconSvg({ background: 'rounded' });
const square = iconSvg({ background: 'square' });

console.log('Fuente');
write(join(here, 'icon.svg'), square);

console.log('Android');
const res = join(frontend, 'android/app/src/main/res');
const densities = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };
const foreground = iconSvg({ background: 'none', scale: ADAPTIVE_SCALE });
const monochrome = iconSvg({ background: 'none', scale: ADAPTIVE_SCALE, monochrome: true });
const background = backgroundSvg();
for (const [name, d] of Object.entries(densities)) {
  const dir = join(res, `mipmap-${name}`);
  write(join(dir, 'ic_launcher.png'), pngRgba(rounded, 48 * d)); // Android 7 y anteriores
  write(join(dir, 'ic_launcher_foreground.png'), pngRgba(foreground, 108 * d));
  write(join(dir, 'ic_launcher_background.png'), pngRgb(background, 108 * d));
  write(join(dir, 'ic_launcher_monochrome.png'), pngRgba(monochrome, 108 * d));
}
write(join(res, 'mipmap-anydpi-v26/ic_launcher.xml'), `<?xml version="1.0" encoding="utf-8"?>
<!-- Generado por branding/generate_icons.mjs -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
`);

console.log('Web');
const web = join(frontend, 'web');
write(join(web, 'favicon.png'), pngRgba(rounded, 32));
write(join(web, 'icons/Icon-192.png'), pngRgba(rounded, 192));
write(join(web, 'icons/Icon-512.png'), pngRgba(rounded, 512));
const maskable = iconSvg({ background: 'square', scale: MASKABLE_SCALE });
write(join(web, 'icons/Icon-maskable-192.png'), pngRgb(maskable, 192));
write(join(web, 'icons/Icon-maskable-512.png'), pngRgb(maskable, 512));

console.log('iOS');
const iosDir = join(frontend, 'ios/Runner/Assets.xcassets/AppIcon.appiconset');
const contents = JSON.parse(readFileSync(join(iosDir, 'Contents.json'), 'utf8'));
const done = new Set();
for (const { size, scale, filename } of contents.images) {
  if (!filename || done.has(filename)) continue;
  done.add(filename);
  const px = Math.round(parseFloat(size) * parseFloat(scale));
  write(join(iosDir, filename), pngRgb(square, px));
}
