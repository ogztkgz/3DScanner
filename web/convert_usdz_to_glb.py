import sys
import os
import subprocess
import tempfile
import shutil

def convert_usdz_to_glb(input_usdz, output_glb):
    
    blender_path = None
    possible_paths = [
        shutil.which('blender'),
        '/Applications/Blender.app/Contents/MacOS/Blender',
        '/Applications/Blender.app/Contents/MacOS/blender',
    ]
    
    for path in possible_paths:
        if path and os.path.exists(path):
            blender_path = path
            break
    
    if not blender_path:
        print("Hata: Blender bulunamadı")
        print("Lütfen Blender'ı yükleyin: https://www.blender.org/download/")
        return False
    
    # Blender Python script ile dönüştürme
    abs_input_usdz = os.path.abspath(input_usdz)
    abs_output_glb = os.path.abspath(output_glb)
    
    blender_script = f"""
import bpy
import sys
import os

# Mevcut sahneyi temizle
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

# USDZ import (Blender 3.0+)
print("USDZ dosyası import ediliyor: {abs_input_usdz}")
try:
    bpy.ops.wm.usd_import(filepath=r"{abs_input_usdz}")
    print("USDZ import başarılı")
except Exception as e:
    print("USDZ import hatası:", str(e))
    import traceback
    traceback.print_exc()
    sys.exit(1)

# GLB export
print("GLB dosyası export ediliyor: {abs_output_glb}")
try:
    # Çıkış dizinini oluştur
    output_dir = os.path.dirname(r"{abs_output_glb}")
    if output_dir and not os.path.exists(output_dir):
        os.makedirs(output_dir, exist_ok=True)
    
    bpy.ops.export_scene.gltf(
        filepath=r"{abs_output_glb}",
        export_format='GLB',
        export_draco_mesh_compression_enable=False
    )
    print("GLB export başarılı")
except Exception as e:
    print("GLB export hatası:", str(e))
    import traceback
    traceback.print_exc()
    sys.exit(1)
"""
    
    script_file = tempfile.NamedTemporaryFile(mode='w', suffix='.py', delete=False)
    script_file.write(blender_script)
    script_file.close()
    
    try:
        print(f"Blender ile dönüştürme başlatılıyor...")
        
        result = subprocess.run(
            [blender_path, '--background', '--python', script_file.name],
            capture_output=True,
            text=True,
            timeout=600
        )
        
        if os.path.exists(output_glb) and os.path.getsize(output_glb) > 0:
            print(f"✓ Blender ile dönüştürme başarılı: {output_glb}")
            return True
        elif result.returncode == 0:
            print("Blender başarıyla çalıştı ancak GLB dosyası oluşturulamadı")
            if result.stderr:
                print(f"Blender stderr: {result.stderr[-500:]}")
        else:
            print(f"Blender hatası (kod: {result.returncode})")
            if result.stderr:
                print(f"Blender stderr: {result.stderr[-500:]}")
        
        return False
        
    except subprocess.TimeoutExpired:
        print("Blender zaman aşımı (10 dakika)")
        return False
    except Exception as e:
        print(f"Blender dönüştürme hatası: {e}")
        return False
    finally:
        os.unlink(script_file.name)

if __name__ == '__main__':
    if len(sys.argv) != 3:
        print("Kullanım: python3 convert_usdz_to_glb.py <input.usdz> <output.glb>")
        sys.exit(1)
    
    input_file = sys.argv[1]
    output_file = sys.argv[2]
    
    if not os.path.exists(input_file):
        print(f"Hata: Giriş dosyası bulunamadı: {input_file}")
        sys.exit(1)
    
    # Çıkış dizinini oluştur
    output_dir = os.path.dirname(output_file)
    if output_dir and not os.path.exists(output_dir):
        os.makedirs(output_dir, exist_ok=True)
    
    success = convert_usdz_to_glb(input_file, output_file)
    sys.exit(0 if success else 1)
