import zipfile
import xml.etree.ElementTree as ET
from pathlib import Path

def find_docx() -> Path:
    # 避免硬编码中文文件名导致编码/乱码问题，直接通配符匹配
    candidates = sorted(Path('.').glob('8102230830-*.docx'))
    if not candidates:
        raise FileNotFoundError("未找到匹配的 docx：8102230830-*.docx")
    # 优先选择更长的名字（通常更具体）
    candidates.sort(key=lambda p: len(p.name), reverse=True)
    return candidates[0]

path = find_docx()
ns = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'

with zipfile.ZipFile(path) as z:
    xml = z.read('word/document.xml')

root = ET.fromstring(xml)
paras = []
for p in root.iter(ns + 'p'):
    texts = [t.text for t in p.iter(ns + 't') if t.text]
    if not texts:
        continue
    s = ''.join(texts).strip()
    if s:
        paras.append(s)

out = '\n'.join(paras)
Path('docx_extracted.txt').write_text(out, encoding='utf-8')
print('OK lines=', len(paras))
print('--- preview ---')
print('\n'.join(paras[:80]))
