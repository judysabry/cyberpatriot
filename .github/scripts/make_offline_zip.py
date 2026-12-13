"""Build cyberpatriot-offline.zip from the built Jekyll site.

Rewrites links like href="/cyberpatriot/assets/style.css?v=123" to relative
paths (assets/style.css) so every page works when opened from a folder on disk,
then zips the whole site into <site>/cyberpatriot-offline.zip.
Usage: python3 make_offline_zip.py <site dir> <base path, e.g. /cyberpatriot/>
"""
import datetime, os, re, sys, zipfile

site, base = sys.argv[1], sys.argv[2]
if not base.endswith('/'):
    base += '/'
ZIP = 'cyberpatriot-offline.zip'
FOLDER = 'cyberpatriot-offline/'
HOSTS = ('https://judysabry.github.io', 'http://judysabry.github.io')


def rewrite(html, rel_dir):
    def fix(m):
        attr, val = m.group(1), m.group(2)
        for h in HOSTS:
            if val.startswith(h + base):
                val = val[len(h):]
        if not val.startswith(base):
            return m.group(0)
        path = val[len(base):]
        path, _, frag = path.partition('#')
        path = path.split('?', 1)[0]
        if path == '' or path.endswith('/'):
            path += 'index.html'
        rel = os.path.relpath(path, rel_dir or '.').replace(os.sep, '/')
        return '%s="%s%s"' % (attr, rel, '#' + frag if frag else '')
    return re.sub(r'(href|src)="([^"]*)"', fix, html)


stamp = datetime.date.today().isoformat()
pages = 0
out = os.path.join(site, ZIP)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for root, dirs, files in os.walk(site):
        dirs[:] = sorted(d for d in dirs if not d.startswith('.'))
        for f in sorted(files):
            full = os.path.join(root, f)
            rel = os.path.relpath(full, site).replace(os.sep, '/')
            if rel == ZIP or f.startswith('.') or f.endswith('.md'):
                continue
            if f.endswith('.html'):
                with open(full, encoding='utf-8') as fh:
                    html = fh.read()
                z.writestr(FOLDER + rel, rewrite(html, os.path.dirname(rel)))
                pages += 1
            else:
                z.write(full, FOLDER + rel)
    z.writestr(FOLDER + 'READ ME FIRST.txt', (
        'CyberPatriot Training - offline copy (%s)\r\n\r\n'
        '1. Right-click the zip -> Extract All -> Extract. (Opening a page straight\r\n'
        '   from inside the zip only works for that one page: extract it first!)\r\n'
        '2. Open the extracted folder and double-click index.html.\r\n\r\n'
        'All pages, links, copy buttons, tabs, checkboxes, Print and dark mode work offline.\r\n'
        'Links to other websites (downloads, answer keys) still need the internet.\r\n' % stamp))
print('wrote %s: %d pages, %d bytes' % (out, pages, os.path.getsize(out)))
