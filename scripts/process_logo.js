#!/usr/bin/env node

const fs = require('fs');
const zlib = require('zlib');

const root = require('path').resolve(__dirname, '..');
const sourcePath = require('path').join(root, 'assets', 'logo2.png');

function crc32(buffer) {
  let crc = 0xffffffff;
  for (const byte of buffer) {
    crc ^= byte;
    for (let bit = 0; bit < 8; bit += 1) {
      crc = (crc >>> 1) ^ (0xedb88320 & -(crc & 1));
    }
  }
  return (crc ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
  const name = Buffer.from(type, 'ascii');
  const result = Buffer.alloc(12 + data.length);
  result.writeUInt32BE(data.length, 0);
  name.copy(result, 4);
  data.copy(result, 8);
  result.writeUInt32BE(crc32(Buffer.concat([name, data])), 8 + data.length);
  return result;
}

function decodePng(buffer) {
  const signature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  if (!buffer.subarray(0, 8).equals(signature)) throw new Error('Unsupported PNG signature');
  let offset = 8;
  let width; let height; let bitDepth; let colorType; const idat = [];
  while (offset < buffer.length) {
    const length = buffer.readUInt32BE(offset);
    const type = buffer.toString('ascii', offset + 4, offset + 8);
    const data = buffer.subarray(offset + 8, offset + 8 + length);
    offset += length + 12;
    if (type === 'IHDR') {
      width = data.readUInt32BE(0); height = data.readUInt32BE(4);
      bitDepth = data[8]; colorType = data[9];
    } else if (type === 'IDAT') idat.push(data);
    else if (type === 'IEND') break;
  }
  if (bitDepth !== 8 || colorType !== 6) throw new Error('Expected an 8-bit RGBA PNG');

  const raw = zlib.inflateSync(Buffer.concat(idat));
  const stride = width * 4; const pixels = Buffer.alloc(height * stride); let cursor = 0;
  for (let y = 0; y < height; y += 1) {
    const filter = raw[cursor++]; const row = y * stride;
    for (let x = 0; x < stride; x += 1) {
      const value = raw[cursor++]; const left = x >= 4 ? pixels[row + x - 4] : 0;
      const up = y ? pixels[row - stride + x] : 0;
      const upperLeft = y && x >= 4 ? pixels[row - stride + x - 4] : 0;
      let result;
      if (filter === 0) result = value;
      else if (filter === 1) result = value + left;
      else if (filter === 2) result = value + up;
      else if (filter === 3) result = value + Math.floor((left + up) / 2);
      else if (filter === 4) {
        const estimate = left + up - upperLeft;
        const pa = Math.abs(estimate - left); const pb = Math.abs(estimate - up); const pc = Math.abs(estimate - upperLeft);
        result = value + (pa <= pb && pa <= pc ? left : pb <= pc ? up : upperLeft);
      } else throw new Error(`Unsupported PNG filter ${filter}`);
      pixels[row + x] = result & 255;
    }
  }
  return { width, height, pixels };
}

function encodePng(width, height, pixels) {
  const rows = Buffer.alloc(height * (width * 4 + 1));
  for (let y = 0; y < height; y += 1) {
    rows[y * (width * 4 + 1)] = 0;
    pixels.copy(rows, y * (width * 4 + 1) + 1, y * width * 4, (y + 1) * width * 4);
  }
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width, 0); header.writeUInt32BE(height, 4);
  header[8] = 8; header[9] = 6;
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk('IHDR', header), chunk('IDAT', zlib.deflateSync(rows, { level: 9 })), chunk('IEND', Buffer.alloc(0)),
  ]);
}

function makeIcon(source, size) {
  const output = Buffer.alloc(size * size * 4);
  const crop = { x: 0, y: 0, width: 90, height: 80 };
  const padding = Math.round(size * 0.08);
  const content = size - padding * 2;
  const drawWidth = Math.round(content * crop.width / Math.max(crop.width, crop.height));
  const drawHeight = Math.round(content * crop.height / Math.max(crop.width, crop.height));
  const left = Math.floor((size - drawWidth) / 2); const top = Math.floor((size - drawHeight) / 2);

  for (let y = 0; y < drawHeight; y += 1) for (let x = 0; x < drawWidth; x += 1) {
    const sourceX = crop.x + ((x + 0.5) * crop.width / drawWidth) - 0.5;
    const sourceY = crop.y + ((y + 0.5) * crop.height / drawHeight) - 0.5;
    const x0 = Math.max(0, Math.min(source.width - 1, Math.floor(sourceX))); const y0 = Math.max(0, Math.min(source.height - 1, Math.floor(sourceY)));
    const x1 = Math.min(source.width - 1, x0 + 1); const y1 = Math.min(source.height - 1, y0 + 1);
    const fx = sourceX - Math.floor(sourceX); const fy = sourceY - Math.floor(sourceY);
    const out = (y0, x0) => { const i = (y0 * source.width + x0) * 4; return [source.pixels[i], source.pixels[i + 1], source.pixels[i + 2], source.pixels[i + 3]]; };
    const a = out(y0, x0); const b = out(y0, x1); const c = out(y1, x0); const d = out(y1, x1);
    const i = ((top + y) * size + left + x) * 4;
    for (let channel = 0; channel < 4; channel += 1) output[i + channel] = Math.round(a[channel] * (1 - fx) * (1 - fy) + b[channel] * fx * (1 - fy) + c[channel] * (1 - fx) * fy + d[channel] * fx * fy);
  }
  return output;
}

const source = decodePng(fs.readFileSync(sourcePath));
fs.writeFileSync(require('path').join(root, 'ICON_256.PNG'), encodePng(256, 256, makeIcon(source, 256)));
fs.writeFileSync(require('path').join(root, 'ICON.PNG'), encodePng(64, 64, makeIcon(source, 64)));
