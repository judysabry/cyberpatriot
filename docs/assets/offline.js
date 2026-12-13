// "Download for offline use": fetches every page of this site plus its CSS/JS,
// rewrites the links so they work from a folder on disk, and saves one .zip.
// No libraries: the zip is written by hand (stored, not compressed).
(function () {
  var btn = document.getElementById('offline-btn');
  var msg = document.getElementById('offline-msg');
  if (!btn) return;

  // Already the offline copy? Downloading needs the website.
  if (location.protocol === 'file:') {
    btn.disabled = true;
    msg.textContent = 'You are using the offline copy. To get the newest version, open the website and download again.';
    return;
  }

  var base = new URL('./', location.href);           // e.g. https://x.github.io/cyberpatriot/
  var basePath = base.pathname;                      // e.g. /cyberpatriot/

  // Turn a site URL into a path inside the zip (index.html, assets/style.css, ...)
  function localPath(u) {
    var url = new URL(u, base);
    if (url.origin !== base.origin || url.pathname.indexOf(basePath) !== 0) return null;
    var p = decodeURIComponent(url.pathname.slice(basePath.length));
    if (p === '' || p.slice(-1) === '/') p += 'index.html';
    return p;
  }

  // Rewrite href/src pointing into the site to plain relative paths (all pages sit at the top level).
  function rewrite(html) {
    return html.replace(/(href|src)="([^"]*)"/g, function (all, attr, val) {
      if (/^(#|mailto:|javascript:|data:)/i.test(val)) return all;
      var url;
      try { url = new URL(val, base); } catch (e) { return all; }
      var p = localPath(url.href);
      if (!p) return all;
      var hash = url.hash || '';
      // keep ?query only for pages; assets had ?v=cache-busters
      return attr + '="' + p + hash + '"';
    });
  }

  function findLinks(html, pageUrl) {
    var pages = [], assets = [], m;
    var re = /(href|src)="([^"]*)"/g;
    while ((m = re.exec(html))) {
      var url;
      try { url = new URL(m[2], pageUrl); } catch (e) { continue; }
      var p = localPath(url.href);
      if (!p) continue;
      url.hash = '';
      if (/\.html$/.test(p)) pages.push(url.href.split('?')[0]);
      else if (/\.(css|js|png|jpe?g|gif|svg|ico|webp)$/i.test(p)) assets.push(url.href.split('?')[0]);
    }
    return { pages: pages, assets: assets };
  }

  // ---- minimal ZIP writer (method 0 = stored) ----
  var CRC = (function () {
    var t = new Uint32Array(256);
    for (var n = 0; n < 256; n++) { var c = n; for (var k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; }
    return t;
  })();
  function crc32(b) { var c = 0xFFFFFFFF; for (var i = 0; i < b.length; i++) c = CRC[(c ^ b[i]) & 0xFF] ^ (c >>> 8); return (c ^ 0xFFFFFFFF) >>> 0; }
  function makeZip(files) {
    var enc = new TextEncoder(), parts = [], central = [], offset = 0;
    var d = new Date();
    var time = (d.getHours() << 11) | (d.getMinutes() << 5) | (d.getSeconds() >> 1);
    var date = ((d.getFullYear() - 1980) << 9) | ((d.getMonth() + 1) << 5) | d.getDate();
    files.forEach(function (f) {
      var name = enc.encode(f.name), data = f.data, crc = crc32(data);
      var h = new DataView(new ArrayBuffer(30));
      h.setUint32(0, 0x04034b50, true); h.setUint16(4, 20, true); h.setUint16(6, 0x0800, true); h.setUint16(8, 0, true);
      h.setUint16(10, time, true); h.setUint16(12, date, true); h.setUint32(14, crc, true);
      h.setUint32(18, data.length, true); h.setUint32(22, data.length, true); h.setUint16(26, name.length, true); h.setUint16(28, 0, true);
      parts.push(h.buffer, name, data);
      var c = new DataView(new ArrayBuffer(46));
      c.setUint32(0, 0x02014b50, true); c.setUint16(4, 20, true); c.setUint16(6, 20, true); c.setUint16(8, 0x0800, true); c.setUint16(10, 0, true);
      c.setUint16(12, time, true); c.setUint16(14, date, true); c.setUint32(16, crc, true);
      c.setUint32(20, data.length, true); c.setUint32(24, data.length, true); c.setUint16(28, name.length, true);
      c.setUint16(30, 0, true); c.setUint16(32, 0, true); c.setUint16(34, 0, true); c.setUint16(36, 0, true); c.setUint32(38, 0, true);
      c.setUint32(42, offset, true);
      central.push(c.buffer, name);
      offset += 30 + name.length + data.length;
    });
    var csize = central.reduce(function (s, p) { return s + (p.byteLength || p.length); }, 0);
    var e = new DataView(new ArrayBuffer(22));
    e.setUint32(0, 0x06054b50, true); e.setUint16(8, files.length, true); e.setUint16(10, files.length, true);
    e.setUint32(12, csize, true); e.setUint32(16, offset, true);
    return new Blob(parts.concat(central, [e.buffer]), { type: 'application/zip' });
  }

  btn.addEventListener('click', function () {
    btn.disabled = true;
    msg.textContent = 'Collecting pages…';
    var enc = new TextEncoder();
    var seenPages = {}, seenAssets = {}, queue = [new URL('index.html', base).href], files = [], folder = 'cyberpatriot-offline/';

    function nextPage() {
      if (!queue.length) return getAssets();
      var url = queue.shift();
      var key = localPath(url);
      if (seenPages[key]) return nextPage();
      seenPages[key] = true;
      msg.textContent = 'Downloading ' + localPath(url) + '…';
      return fetch(url, { cache: 'no-store' }).then(function (r) {
        if (!r.ok) throw new Error(localPath(url) + ': HTTP ' + r.status);
        return r.text();
      }).then(function (html) {
        var found = findLinks(html, url);
        found.pages.forEach(function (p) { if (!seenPages[localPath(p)]) queue.push(p); });
        found.assets.forEach(function (a) { seenAssets[a] = true; });
        files.push({ name: folder + localPath(url), data: enc.encode(rewrite(html)) });
        return nextPage();
      });
    }
    function getAssets() {
      var list = Object.keys(seenAssets);
      return Promise.all(list.map(function (url) {
        return fetch(url, { cache: 'no-store' }).then(function (r) {
          if (!r.ok) throw new Error(localPath(url) + ': HTTP ' + r.status);
          return r.arrayBuffer();
        }).then(function (buf) { files.push({ name: folder + localPath(url), data: new Uint8Array(buf) }); });
      }));
    }

    nextPage().then(function () {
      var pages = files.filter(function (f) { return /\.html$/.test(f.name); }).length;
      var stamp = new Date().toISOString().slice(0, 10);
      files.push({ name: folder + 'READ ME FIRST.txt', data: enc.encode(
        'CyberPatriot Training - offline copy (' + stamp + ')\r\n\r\n' +
        '1. Unzip this whole folder (right-click the zip -> Extract All).\r\n' +
        '2. Open index.html in Chrome, Edge or Firefox.\r\n\r\n' +
        'Links between pages, copy buttons, tabs, checkboxes and dark mode all work offline.\r\n' +
        'Links to other websites (downloads, answer keys, dcode) still need the internet.\r\n' +
        'Your ticked boxes are saved separately from the website\'s.\r\n') });
      var blob = makeZip(files);
      var a = document.createElement('a');
      a.href = URL.createObjectURL(blob);
      a.download = 'cyberpatriot-offline-' + stamp + '.zip';
      document.body.appendChild(a); a.click(); a.remove();
      setTimeout(function () { URL.revokeObjectURL(a.href); }, 10000);
      msg.textContent = 'Done: ' + pages + ' pages saved. Unzip it, then open index.html.';
      btn.disabled = false;
    }).catch(function (err) {
      msg.textContent = 'Download failed (' + err.message + '). Check your internet and try again.';
      btn.disabled = false;
    });
  });
})();
