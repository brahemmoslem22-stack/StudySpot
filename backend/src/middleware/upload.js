const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const multer = require('multer');
const config = require('../config');
const { AppError } = require('./errors');

fs.mkdirSync(config.uploadDir, { recursive: true });

// We keep files in memory first, check them, then save them with a random name.
function memoryUpload(maxMb) {
  return multer({ storage: multer.memoryStorage(), limits: { fileSize: maxMb * 1024 * 1024, files: 1 } });
}

// The first bytes of a file tell its real type (the extension can lie).
function detectType(buffer) {
  if (buffer.length >= 4 && buffer.subarray(0, 4).toString() === '%PDF') return { mime: 'application/pdf', ext: '.pdf' };
  if (buffer.length >= 3 && buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) return { mime: 'image/jpeg', ext: '.jpg' };
  if (buffer.length >= 8 && buffer.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return { mime: 'image/png', ext: '.png' };
  return null;
}

/** Checks the file is a real PDF/JPEG/PNG and saves it. Returns info about the saved file. */
function saveCheckedFile(file, { allowed = ['application/pdf', 'image/jpeg', 'image/png'] } = {}) {
  if (!file || !file.buffer || file.buffer.length === 0) throw new AppError(400, 'Please choose a file');
  const type = detectType(file.buffer);
  if (!type || !allowed.includes(type.mime)) throw new AppError(415, 'Only PDF, JPEG and PNG files are allowed');
  const fileName = crypto.randomBytes(16).toString('hex') + type.ext;
  fs.writeFileSync(path.join(config.uploadDir, fileName), file.buffer);
  return {
    fileName,
    mimeType: type.mime,
    size: file.buffer.length,
    originalName: cleanName(file.originalname),
    sha256: crypto.createHash('sha256').update(file.buffer).digest('hex'),
  };
}

// Any file type is fine in chat, but we still give it a random name and never run it.
function saveChatFile(file) {
  if (!file || !file.buffer || file.buffer.length === 0) throw new AppError(400, 'Empty file');
  const type = detectType(file.buffer);
  const ext = type ? type.ext : path.extname(file.originalname || '').slice(0, 10).replace(/[^.a-zA-Z0-9]/g, '');
  const fileName = crypto.randomBytes(16).toString('hex') + ext;
  fs.writeFileSync(path.join(config.uploadDir, fileName), file.buffer);
  const isImage = type && type.mime.startsWith('image/');
  return {
    kind: isImage ? 'IMAGE' : 'FILE',
    fileName,
    originalName: cleanName(file.originalname),
    mimeType: type ? type.mime : 'application/octet-stream',
    size: file.buffer.length,
  };
}

function filePath(fileName) {
  return path.resolve(config.uploadDir, path.basename(fileName));
}

function deleteFile(fileName) {
  if (fileName) fs.rm(filePath(fileName), { force: true }, () => {});
}

function cleanName(name) {
  return String(name || 'file').replace(/[^\p{L}\p{N} ._()-]/gu, '_').slice(0, 120);
}

module.exports = { memoryUpload, detectType, saveCheckedFile, saveChatFile, filePath, deleteFile };
