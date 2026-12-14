"""Troca o launcher unico do app por 5 activity-alias (um por icone). Roda depois dos geradores."""
import xml.etree.ElementTree as ET

A = 'http://schemas.android.com/apk/res/android'
ET.register_namespace('android', A)
ET.register_namespace('tools', 'http://schemas.android.com/tools')
q = lambda n: f'{{{A}}}{n}'

path = 'android/app/src/main/AndroidManifest.xml'
tree = ET.parse(path)
app = tree.getroot().find('application')
app.set(q('label'), 'Noblim RDC')

main = next(a for a in app.findall('activity') if a.get(q('name')).endswith('MainActivity'))
for f in list(main.findall('intent-filter')):
    if any(c.get(q('name')) == 'android.intent.category.LAUNCHER' for c in f.findall('category')):
        main.remove(f)

for i in range(5):
    al = ET.SubElement(app, 'activity-alias', {
        q('name'): f'.Icon{i}', q('targetActivity'): '.MainActivity', q('exported'): 'true',
        q('enabled'): 'true' if i == 0 else 'false', q('label'): 'Noblim RDC',
        q('icon'): '@mipmap/ic_launcher' if i == 0 else f'@mipmap/ic_launcher_{i}'})
    f = ET.SubElement(al, 'intent-filter')
    ET.SubElement(f, 'action', {q('name'): 'android.intent.action.MAIN'})
    ET.SubElement(f, 'category', {q('name'): 'android.intent.category.LAUNCHER'})

tree.write(path, encoding='utf-8', xml_declaration=True)
print('manifest ok')
