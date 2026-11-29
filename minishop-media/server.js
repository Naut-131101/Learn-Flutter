const express = require('express');
const cors = require('cors');
const multer = require('multer');
const cloudinary = require('cloudinary').v2;
require('dotenv').config();

// Cấu hình Cloudinary từ .env (secret chỉ nằm ở server)
cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
});

const app = express();
app.use(cors());
app.use(express.json());

// Lưu file tạm trong RAM, giới hạn 10MB
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024 },
});

// Helper: stream 1 buffer ảnh lên Cloudinary -> trả về result
function uploadBuffer(buffer) {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      { folder: 'minishop', resource_type: 'image' },
      (err, result) => (err ? reject(err) : resolve(result)),
    );
    stream.end(buffer);
  });
}

// 1) UPLOAD: field form-data tên 'image'
app.post('/images', upload.single('image'), async (req, res) => {
  try {
    if (!req.file) return res.status(400).json({ error: 'Thiếu file image' });
    const result = await uploadBuffer(req.file.buffer);
    res.json({ url: result.secure_url, publicId: result.public_id });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// 2) LIST: mọi ảnh trong folder minishop/
app.get('/images', async (req, res) => {
  try {
    const result = await cloudinary.api.resources({
      type: 'upload',
      prefix: 'minishop/',
      max_results: 100,
    });
    const images = result.resources.map((r) => ({
      url: r.secure_url,
      publicId: r.public_id,
    }));
    res.json(images);
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// 3) DELETE: /images?publicId=minishop/xxxxx
app.delete('/images', async (req, res) => {
  try {
    const publicId = req.query.publicId;
    if (!publicId) return res.status(400).json({ error: 'Thiếu publicId' });
    await cloudinary.uploader.destroy(publicId);
    res.json({ ok: true });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

const port = process.env.PORT || 3000;
app.listen(port, () => console.log('Server chạy ở cổng ' + port));