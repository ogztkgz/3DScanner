import dotenv from 'dotenv';
dotenv.config();
import express from 'express';
import cors from 'cors';
import { createClient } from '@supabase/supabase-js';
import { exec } from 'child_process';
import { promisify } from 'util';
import path from 'path';
import fs from 'fs';
import { fileURLToPath } from 'url';

const execAsync = promisify(exec);

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const app = express();
const PORT = 3000;

const supabaseUrl = process.env.SUPABASE_URL;
const supabaseKey = process.env.SUPABASE_ANON_KEY;
const bucketName = process.env.SUPABASE_BUCKET;

if (!supabaseUrl || !supabaseKey || !bucketName) {
  console.error('Lütfen .env dosyasında SUPABASE_URL, SUPABASE_ANON_KEY ve SUPABASE_BUCKET değerlerini ayarla.');
  process.exit(1);
}

const supabase = createClient(supabaseUrl, supabaseKey);

app.use(cors());
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

const TEMP_DIR = path.join(__dirname, 'temp');
if (!fs.existsSync(TEMP_DIR)) {
  fs.mkdirSync(TEMP_DIR);
}

// Models klasörü (GLB çıktıları için)
const MODELS_DIR = path.join(__dirname, 'public', 'models');
if (!fs.existsSync(MODELS_DIR)) {
  fs.mkdirSync(MODELS_DIR, { recursive: true });
}

app.get('/api/health', (req, res) => {
  res.json({ status: 'ok' });
});

// Supabase'den USDZ dosyalarını listele
app.get('/api/models', async (req, res) => {
  try {
    const { data, error } = await supabase
      .storage
      .from(bucketName)
      .list('', {
        limit: 100,
        offset: 0
      });

    if (error) {
      console.error('Supabase list hatası:', error);
      return res.status(500).json({ error: 'Dosyalar listelenemedi', detail: error.message });
    }

    const usdzFiles = (data || [])
      .filter(file => file.name && file.name.toLowerCase().endsWith('.usdz'))
      .sort((a, b) => {
        const nameA = (a.name || '').toLowerCase();
        const nameB = (b.name || '').toLowerCase();
        return nameA.localeCompare(nameB);
      });

    res.json({ 
      success: true,
      files: usdzFiles,
      count: usdzFiles.length
    });
  } catch (e) {
    console.error('Model listesi hatası:', e);
    res.status(500).json({ error: 'Sunucu hatası', detail: e.message });
  }
});

app.get('/api/convert', async (req, res) => {
  try {
    const fileName = req.query.file;

    if (!fileName) {
      return res.status(400).json({ error: 'file parametresi gerekli. Örn: /api/convert?file=cup.usdz' });
    }

    // 1. Supabase'ten .usdz indir
    const { data, error } = await supabase
      .storage
      .from(bucketName)
      .download(fileName);

    if (error || !data) {
      console.error('Supabase download hatası:', error);
      return res.status(500).json({ error: 'Supabase dosya indirilemedi', detail: error?.message });
    }

    // 2. Temp klasörüne yaz
    const usdzPath = path.join(TEMP_DIR, fileName);
    const usdzDir = path.dirname(usdzPath);
    if (!fs.existsSync(usdzDir)) {
      fs.mkdirSync(usdzDir, { recursive: true });
    }

    const arrayBuffer = await data.arrayBuffer();
    const buffer = Buffer.from(arrayBuffer);
    fs.writeFileSync(usdzPath, buffer);

    // 3. Çıktı .glb yolu (public/models altında)
    const baseName = path.basename(fileName, path.extname(fileName));
    const glbFileName = `${baseName}.glb`;
    const glbPath = path.join(MODELS_DIR, glbFileName);

    // 4. Python script ile USDZ -> GLB dönüştürme
    const pythonScript = path.join(__dirname, 'convert_usdz_to_glb.py');
    
    try {
      const { code, stdout, stderr } = await execAsync(
        `python3 "${pythonScript}" "${usdzPath}" "${glbPath}"`
      );
      
      // GLB dosyasının oluşturulup oluşturulmadığını kontrol et
      if (fs.existsSync(glbPath)) {
        const stats = fs.statSync(glbPath);
        
        if (stats.size === 0) {
          return res.status(500).json({ 
            error: 'GLB dosyası boş oluşturuldu', 
            detail: 'Dönüştürme başarısız - çıktı dosyası boş'
          });
        }

        const glbUrl = `/models/${glbFileName}`;
        
        return res.json({ 
          success: true,
          glbUrl,
          message: 'USDZ dosyası başarıyla GLB formatına dönüştürüldü',
          fileSize: stats.size
        });
      } else {
        return res.status(500).json({ 
          error: 'GLB dosyası oluşturulamadı', 
          detail: `Dönüştürme başarısız. Blender'ın yüklü olduğundan emin olun.`,
          stdout: stdout?.substring(0, 500),
          stderr: stderr?.substring(0, 500)
        });
      }
    } catch (execError) {
      console.error('Dönüştürme hatası:', execError.message);
      
      return res.status(500).json({ 
        error: 'USDZ -> GLB dönüşümü başarısız', 
        detail: execError.stderr || execError.message,
        note: 'Blender\'ın yüklü olduğundan emin olun.'
      });
    }

  } catch (e) {
    console.error('Genel hata:', e);
    res.status(500).json({ error: 'Sunucu hatası', detail: e.message });
  }
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Server http://localhost:${PORT} adresinde çalışıyor`);
});

