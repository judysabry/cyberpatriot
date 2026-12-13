// Forgiving search used by every search box on the site.
// Each typed word may be the start of a word ("list"), another ending ("listening" ~ "listens"),
// or have a small typo ("listneing", "prot"). Every typed word must match somewhere.
window.CPSearch = (function () {
  function stem(w) { return w.length > 5 ? w.replace(/(ings|ing|ers|er|ed|es|s)$/, '') : w.replace(/s$/, ''); }
  function words(text) {
    var raw = String(text).replace(/([a-z])([A-Z])/g, '$1 $2').toLowerCase();
    var out = {}, all = raw.split(/[^a-z0-9$]+/).concat(String(text).toLowerCase().split(/[^a-z0-9$.\-]+/));
    all.forEach(function (w) { if (w) out[w] = 1; });
    return Object.keys(out).map(function (w) { return { w: w, s: stem(w) }; });
  }
  function dist(a, b, max) { // Damerau-Levenshtein (adjacent swaps count as 1), gives up above max
    if (Math.abs(a.length - b.length) > max) return max + 1;
    var d = [], i, j;
    for (i = 0; i <= a.length; i++) { d[i] = [i]; }
    for (j = 0; j <= b.length; j++) d[0][j] = j;
    for (i = 1; i <= a.length; i++) {
      var best = max + 1;
      for (j = 1; j <= b.length; j++) {
        var c = a[i - 1] === b[j - 1] ? 0 : 1;
        d[i][j] = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + c);
        if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) d[i][j] = Math.min(d[i][j], d[i - 2][j - 2] + 1);
        if (d[i][j] < best) best = d[i][j];
      }
      if (best > max) return max + 1;
    }
    return d[a.length][b.length];
  }
  function wordScore(q, list) { // best match of one typed word against a word list (0 = no match)
    var qs = stem(q), best = 0;
    for (var i = 0; i < list.length && best < 3; i++) {
      var w = list[i].w, sc = 0, m = Math.min(q.length, w.length), tol = m >= 8 ? 2 : m >= 4 ? 1 : 0;
      if (w === q) sc = 3;
      else if (w.indexOf(q) === 0 || list[i].s === qs) sc = 2.5;
      else if (q.length >= 3 && w.indexOf(q) !== -1) sc = 2;
      else if (tol && (dist(qs, list[i].s, tol) <= tol || (w.length > q.length && dist(q, w.slice(0, q.length), 1) <= 1))) sc = 1;
      if (sc > best) best = sc;
    }
    return best;
  }
  function query(q) { return String(q).toLowerCase().split(/[^a-z0-9$.\-]+/).filter(Boolean); }
  // score(queryWords, titleWords, bodyWords): 0 when some typed word matches nothing
  function score(qw, title, body) {
    var total = 0;
    for (var i = 0; i < qw.length; i++) {
      var t = wordScore(qw[i], title), b = t >= 2.5 ? 0 : wordScore(qw[i], body);
      if (!t && !b) return 0;
      total += t ? t * 4 : b;
    }
    return total;
  }
  // Text of an element without button labels ("Copy", "Reset"); fill-in boxes give their current value
  function text(el) {
    var c = el.cloneNode(true);
    Array.prototype.forEach.call(c.querySelectorAll('button, .cp, .tab-nav'), function (b) { b.remove(); });
    Array.prototype.forEach.call(c.querySelectorAll('input'), function (i) { i.replaceWith(document.createTextNode(/checkbox|radio/.test(i.type) ? '' : (i.value || i.placeholder || ''))); });
    return c.textContent.replace(/\s+/g, ' ').trim();
  }
  function hits(q, w) { var l = [{ w: w.toLowerCase(), s: stem(w.toLowerCase()) }]; return wordScore(q, l) > 0; }
  return { words: words, query: query, score: score, text: text, hits: hits };
})();

document.addEventListener('DOMContentLoaded', function () {
  function flash(btn) {
    btn.textContent = '✓ Copied';
    btn.classList.add('ok');
    setTimeout(function () { btn.textContent = btn.dataset.label; btn.classList.remove('ok'); }, 1200);
  }
  function copy(text, btn) {
    if (navigator.clipboard && window.isSecureContext) {
      navigator.clipboard.writeText(text).then(function () { flash(btn); }, function () { fallback(text, btn); });
    } else { fallback(text, btn); }
  }
  function fallback(text, btn) {
    var t = document.createElement('textarea');
    t.value = text; t.style.position = 'fixed'; t.style.opacity = '0';
    document.body.appendChild(t); t.select();
    try { document.execCommand('copy'); flash(btn); } finally { t.remove(); }
  }
  function button(label, cls) {
    var b = document.createElement('button');
    b.type = 'button'; b.className = 'cp ' + cls; b.textContent = label;
    b.dataset.label = label; b.title = 'Copy to clipboard';
    return b;
  }
  document.querySelectorAll('pre').forEach(function (pre) {
    var code = pre.querySelector('code') || pre;
    var b = button('Copy', 'cp-block');
    b.addEventListener('click', function () { copy(code.innerText.replace(/\n+$/, ''), b); });
    pre.appendChild(b);
  });
  document.querySelectorAll('code').forEach(function (c) {
    if (c.closest('pre')) return;
    var b = button('Copy', 'cp-inline');
    b.addEventListener('click', function () { copy(c.innerText, b); });
    c.after(b);
  });
});

// Table of contents (top of page) + "back to top" button
document.addEventListener('DOMContentLoaded', function () {
  var heads = Array.prototype.filter.call(document.querySelectorAll('h2, h3'), function (h) {
    return !h.closest('blockquote');
  });
  if (heads.length >= 3) {
    var nav = document.createElement('nav');
    nav.className = 'toc';
    nav.innerHTML = '<strong>Contents</strong>';
    var top = document.createElement('ul');
    var sub = null;
    heads.forEach(function (h) {
      if (!h.id) h.id = h.textContent.trim().toLowerCase().replace(/[^\w]+/g, '-');
      var li = document.createElement('li');
      var a = document.createElement('a');
      a.href = '#' + h.id;
      a.textContent = h.textContent.trim();
      li.appendChild(a);
      if (h.tagName === 'H2' || !sub) {
        top.appendChild(li);
        sub = document.createElement('ul');
        li.appendChild(sub);
      } else {
        sub.appendChild(li);
      }
    });
    top.querySelectorAll('ul').forEach(function (u) { if (!u.children.length) u.remove(); });
    nav.appendChild(top);
    heads[0].parentNode.insertBefore(nav, heads[0]);
  }
  var btn = document.createElement('a');
  btn.href = '#';
  btn.className = 'totop';
  btn.textContent = '↑ Top';
  btn.addEventListener('click', function (e) { e.preventDefault(); window.scrollTo({ top: 0, behavior: 'smooth' }); });
  document.body.appendChild(btn);
});

// Light / dark theme switch (top-right). Saved in localStorage; defaults to the system setting.
document.addEventListener('DOMContentLoaded', function () {
  var root = document.documentElement;
  if (!root.getAttribute('data-theme')) root.setAttribute('data-theme', 'light');
  var btn = document.getElementById('theme-btn');
  var created = !btn;
  if (created) { btn = document.createElement('button'); btn.type = 'button'; btn.className = 'theme-btn'; }
  function label() {
    var dark = root.getAttribute('data-theme') === 'dark';
    btn.textContent = dark ? '☀️ Light' : '🌙 Dark';
    btn.title = dark ? 'Switch to light theme' : 'Switch to dark theme';
  }
  btn.addEventListener('click', function () {
    var next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
    root.setAttribute('data-theme', next);
    try { localStorage.setItem('theme', next); } catch (e) {}
    label();
  });
  label();
  if (created) document.body.appendChild(btn);
});

// Example values shown in the fill-in boxes (gray "e.g. ..." until you type)
var PH_LINUX = /linux/i.test(location.pathname);
var PH_EX = {
  'PID': '4120', 'port': '4444', 'app name': 'anydesk', 'program name': 'nc', 'program.exe': 'nc.exe',
  'Id': 'Mozilla.Firefox', 'Key': 'AnyDesk', 'GUID with braces': '{23170F69-40C1-2702-2301-000001000000}',
  'path to uninstaller.exe': 'C:\\Program Files\\AnyDesk\\AnyDesk.exe', 'path to httpd.conf': 'C:\\Apache24\\conf\\httpd.conf',
  'user': 'jdoe', 'user1': 'jdoe', 'user2': 'asmith', 'user or group': 'Everyone', 'name': 'jdoe',
  'group': PH_LINUX ? 'sudo' : 'Remote Desktop Users', 'group name': 'Remote Desktop Users',
  'service': PH_LINUX ? 'vsftpd' : 'ftpsvc', 'service name': PH_LINUX ? 'vsftpd' : 'ftpsvc', 'required service': 'ftp', 'display name': 'FTP', 'exe path': 'C:\\Windows\\svchost32.exe', 'process name': 'svchost32', 'file path': 'C:\\Windows\\System32\\nc.exe', 'number': '0', 'store app': 'Solitaire', 'task name': 'WindowsUpdateHelper',
  'keyword': 'ftp', 'word': 'password', 'part of name': 'password', 'extension': 'mp3', 'days': '7',
  'path': PH_LINUX ? '/home/jdoe/secret.txt' : 'C:\\Users\\Public\\secret.txt', 'file': '/etc/ssh/sshd_config',
  'folder path': 'C:\\Shares\\ClubDocs', 'share name': 'Backup$', 'share path': 'C:\\Shares\\ClubDocs',
  'rule name': 'Windows Update Helper', 'account to remove': 'Everyone', 'path to resolve': '%SystemDrive%\\inetpub\\wwwroot', 'entry name': 'SysAudio', 'adapter name': 'Ethernet0',
  'feature': 'Web-Ftp-Server', 'package': 'nmap', 'site': 'Default Web Site', 'FTP site': 'Default FTP Site',
  'zone': 'club.local', 'target': 'TERMSRV/server01', 'stream name': 'hidden', 'passphrase': 'secret'
};
function phExample(n) { return PH_EX[n] ? 'e.g. ' + PH_EX[n] : n; }

// Editable commands: direct editing, fill-in fields for <placeholders>, Reset, password generator
(function () {
  var PH = /<([A-Za-z][A-Za-z0-9 ._\-]*)>/g;
  function genPassword(len) {
    len = len || 16;
    var sets = ['ABCDEFGHJKLMNPQRSTUVWXYZ', 'abcdefghijkmnopqrstuvwxyz', '23456789', '!#%*+-=?@_'];
    var all = sets.join('');
    function rnd(n) { var a = new Uint32Array(1); crypto.getRandomValues(a); return a[0] % n; }
    // Meets Windows password policy: length 16 (>= any classic minimum of 14), all 4 character types
    // (complexity), random (history), and never 3+ letters in a row, so it can never contain
    // part of a username or full name (Windows rejects 3+ characters from either).
    for (var tries = 0; tries < 500; tries++) {
      var out = sets.map(function (s) { return s[rnd(s.length)]; });
      while (out.length < len) out.push(all[rnd(all.length)]);
      for (var i = out.length - 1; i > 0; i--) { var j = rnd(i + 1); var t = out[i]; out[i] = out[j]; out[j] = t; }
      var pw = out.join('');
      if (!/[A-Za-z]{3}/.test(pw) && /[A-Z]/.test(pw) && /[a-z]/.test(pw) && /[0-9]/.test(pw) && /[^A-Za-z0-9]/.test(pw)) return pw;
    }
    return pw;
  }
  function esc(s) { return s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;'); }
  function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(text);
    var t = document.createElement('textarea');
    t.value = text; t.style.position = 'fixed'; t.style.opacity = '0';
    document.body.appendChild(t); t.select();
    try { document.execCommand('copy'); } finally { t.remove(); }
    return Promise.resolve();
  }
  // Trim whitespace/newlines and strip one pair of surrounding quotes ("C:\path" from "Copy as path")
  function clean(v) {
    v = v.replace(/^\s+|\s+$/g, '');
    var m = v.match(/^(["'\u201C\u2018])([\s\S]*)(["'\u201D\u2019])$/);
    if (m) v = m[2].replace(/^\s+|\s+$/g, '');
    return v;
  }
  function btn(text, cls) { var b = document.createElement('button'); b.type = 'button'; b.className = cls || 'ph-btn'; b.textContent = text; return b; }
  function plainOnlySupported() { try { var d = document.createElement('div'); d.contentEditable = 'plaintext-only'; return d.contentEditable === 'plaintext-only'; } catch (e) { return false; } }

  document.addEventListener('DOMContentLoaded', function () {
    var top = document.getElementById('pw-btn');
    if (top) top.addEventListener('click', function () {
      var p = genPassword(16);
      copyText(p).then(function () {
        top.textContent = '✓ Copied: ' + p;
        setTimeout(function () { top.textContent = '🔑 Password'; }, 4000);
      });
    });
    var editMode = plainOnlySupported() ? 'plaintext-only' : 'true';

    document.querySelectorAll('pre > code').forEach(function (code) {
      var pre = code.parentNode;
      var original = code.textContent;
      var names = [], m;
      PH.lastIndex = 0;
      while ((m = PH.exec(original))) { if (names.indexOf(m[1]) < 0) names.push(m[1]); }
      var wantsPw = /AsSecureString|\bpasswd\b|\badduser\b/.test(original);
      var inputs = {}, pwOut = null;

      function render() {
        if (!names.length) { code.textContent = original; return; }
        var html = '', last = 0, mm;
        PH.lastIndex = 0;
        while ((mm = PH.exec(original))) {
          html += esc(original.slice(last, mm.index));
          var v = clean(inputs[mm[1]].value);
          html += v ? '<span class="ph-val">' + esc(v) + '</span>' : '<span class="ph-empty">' + esc(mm[0]) + '</span>';
          last = PH.lastIndex;
        }
        code.innerHTML = html + esc(original.slice(last));
      }

      // Direct editing of every command
      code.contentEditable = editMode;
      code.spellcheck = false;
      code.classList.add('editable');
      code.title = 'Click to edit this command';

      // Reset button (next to Copy)
      var reset = btn('↺ Reset', 'cp cp-reset');
      reset.title = 'Restore the original command';
      reset.addEventListener('click', function () {
        names.forEach(function (n) { inputs[n].value = ''; });
        if (pwOut) pwOut.value = '';
        render();
        pre.classList.remove('edited');
      });
      pre.appendChild(reset);
      code.addEventListener('input', function () { pre.classList.add('edited'); });

      if (names.length || wantsPw) {
        var bar = document.createElement('div');
        bar.className = 'ph-bar';
        if (names.length) {
          var title = document.createElement('span'); title.className = 'ph-title'; title.textContent = '✏️ Fill in:';
          bar.appendChild(title);
        }
        names.forEach(function (n) {
          var lab = document.createElement('label'); lab.className = 'ph-field';
          var s = document.createElement('span'); s.textContent = n;
          var inp = document.createElement('input');
          inp.type = 'text'; inp.placeholder = phExample(n); inp.dataset.name = n; inp.spellcheck = false; inp.autocomplete = 'off';
          inp.addEventListener('input', function () { render(); pre.classList.add('edited'); });
          inp.addEventListener('paste', function () { setTimeout(function () { inp.value = clean(inp.value); render(); }, 0); });
          inp.addEventListener('blur', function () { var c = clean(inp.value); if (c !== inp.value) { inp.value = c; render(); } });
          inputs[n] = inp;
          lab.appendChild(s); lab.appendChild(inp); bar.appendChild(lab);
        });
        if (wantsPw) {
          var g = btn('🔑 Generate password');
          pwOut = document.createElement('input');
          pwOut.type = 'text'; pwOut.readOnly = true; pwOut.className = 'ph-pw'; pwOut.placeholder = 'click Generate';
          var c = btn('Copy password');
          g.addEventListener('click', function () { pwOut.value = genPassword(16); });
          c.addEventListener('click', function () {
            if (!pwOut.value) pwOut.value = genPassword(16);
            copyText(pwOut.value).then(function () {
              c.textContent = '✓ Copied';
              setTimeout(function () { c.textContent = 'Copy password'; }, 1200);
            });
          });
          bar.appendChild(g); bar.appendChild(pwOut); bar.appendChild(c);
        }
        var host = pre.closest('div.highlighter-rouge') || pre;
        host.parentNode.insertBefore(bar, host);
      }
      render();
    });
  });
})();

// Tickable checklist (saved per page), floating bar: theme / reset (with confirm) / top, progress counter
document.addEventListener('DOMContentLoaded', function () {
  var KEY = 'checklist:' + location.pathname;
  var state = {};
  try { state = JSON.parse(localStorage.getItem(KEY) || '{}') || {}; } catch (e) { state = {}; }
  function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (e) {} }

  var boxes = [], byId = {};
  var LKEY = 'lastcheck:' + location.pathname;
  var lastId = null;
  try { lastId = localStorage.getItem(LKEY); } catch (e) {}
  document.querySelectorAll('p, li').forEach(function (el) {
    var first = el.firstChild;
    if (!first || first.nodeType !== 3 || first.nodeValue.replace(/^\s+/, '').charAt(0) !== '☐') return;
    first.nodeValue = first.nodeValue.replace('☐', '');
    var num = el.querySelector('strong');
    var id = (num && /^\d+\.\d+$/.test(num.textContent.trim())) ? num.textContent.trim() : 'i' + boxes.length;
    var cb = document.createElement('input');
    cb.type = 'checkbox'; cb.className = 'step-cb'; cb.title = 'Mark step done';
    cb.checked = !!state[id];
    el.classList.add('step');
    if (cb.checked) el.classList.add('done');
    cb.addEventListener('change', function () {
      if (cb.checked) state[id] = 1; else delete state[id];
      el.classList.toggle('done', cb.checked);
      if (cb.checked) { lastId = id; try { localStorage.setItem(LKEY, id); } catch (e) {} }
      save(); updateCount(); updateLast();
    });
    el.insertBefore(cb, el.firstChild);
    boxes.push(cb); byId[id] = el;
  });

  var bar = document.createElement('div');
  bar.className = 'floatbar';


  // Progress + Reset (only on pages that have checkboxes)
  var count = null;
  function updateCount() {
    if (!count) return;
    var done = boxes.filter(function (b) { return b.checked; }).length;
    count.textContent = '✓ ' + done + '/' + boxes.length;
  }
  if (boxes.length) {
    var reset = document.createElement('button');
    reset.type = 'button'; reset.className = 'fb-btn fb-reset'; reset.textContent = '↺ Reset checklist';
    reset.addEventListener('click', function () {
      var done = boxes.filter(function (b) { return b.checked; }).length;
      if (!done) { alert('Nothing is ticked yet.'); return; }
      if (!confirm('Reset the checklist?\n\nThis unticks all ' + done + ' completed step(s) on this page. This cannot be undone.')) return;
      boxes.forEach(function (b) { b.checked = false; b.parentNode.classList.remove('done'); });
      state = {}; save(); updateCount();
      lastId = null; try { localStorage.removeItem(LKEY); } catch (e) {} updateLast();
    });
    bar.appendChild(reset);
    updateCount();
  }

  // "Last ✓": jump back to the step you ticked most recently
  var lastBtn = null;
  function lastEl() {
    if (lastId && byId[lastId] && byId[lastId].classList.contains('done')) return byId[lastId];
    var done = boxes.filter(function (b) { return b.checked; });
    return done.length ? done[done.length - 1].parentNode : null;
  }
  function updateLast() {
    if (!lastBtn) return;
    var el = lastEl();
    var num = el && el.querySelector('strong');
    var label = num && /^\d+\.\d+$/.test(num.textContent.trim()) ? ' ' + num.textContent.trim() : '';
    lastBtn.textContent = '\u2935 Last \u2713' + label;
    lastBtn.disabled = !el;
    lastBtn.title = el ? 'Go back to the step you ticked last, so you can continue from there' : 'Tick a step first';
  }
  if (boxes.length) {
    lastBtn = document.createElement('button');
    lastBtn.type = 'button'; lastBtn.className = 'fb-btn fb-last';
    lastBtn.addEventListener('click', function () {
      var el = lastEl();
      if (!el) return;
      var target = el;
      if (target.hidden) {
        var all = Array.prototype.slice.call(document.querySelectorAll('.step'));
        var i = all.indexOf(el);
        target = all.slice(i + 1).filter(function (x) { return !x.hidden; })[0] || el;
      }
      if (target.hidden) return;
      target.scrollIntoView({ behavior: 'smooth', block: 'center' });
      target.classList.remove('flash-step'); void target.offsetWidth; target.classList.add('flash-step');
    });
    bar.appendChild(lastBtn);
    updateLast();
  }

  // Move the existing "↑ Top" button into the bar
  var totop = document.querySelector('.totop');
  if (totop) bar.appendChild(totop);
  document.body.appendChild(bar);
});

// Tabbed alternatives: <div class="tabs" markdown="1"> **Label** + code block, **Label** + code block ... </div>
document.addEventListener('DOMContentLoaded', function () {
  document.querySelectorAll('div.tabs').forEach(function (box) {
    var panels = [], cur = null;
    Array.prototype.slice.call(box.children).forEach(function (el) {
      var isLabel = el.tagName === 'P' && el.children.length === 1 && el.firstElementChild.tagName === 'STRONG' && el.textContent.trim() === el.firstElementChild.textContent.trim();
      if (isLabel) {
        cur = { label: el.textContent.trim(), panel: document.createElement('div') };
        cur.panel.className = 'tab-panel';
        cur.panel.dataset.label = cur.label;
        panels.push(cur);
        el.remove();
      } else if (cur) {
        cur.panel.appendChild(el);
      }
    });
    if (panels.length < 2) return;
    var nav = document.createElement('div');
    nav.className = 'tab-nav';
    panels.forEach(function (p, i) {
      var b = document.createElement('button');
      b.type = 'button'; b.className = 'tab-btn'; b.textContent = p.label; b.dataset.label = p.label;
      b.addEventListener('click', function () {
        panels.forEach(function (q, j) {
          q.panel.hidden = (i !== j);
          nav.children[j].classList.toggle('active', i === j);
        });
      });
      nav.appendChild(b);
      box.appendChild(p.panel);
    });
    box.insertBefore(nav, box.firstChild);
    nav.firstChild.click();
  });
});

// Hide / show completed steps (button in the bottom toolbar)
document.addEventListener('DOMContentLoaded', function () {
  var steps = Array.prototype.slice.call(document.querySelectorAll('.step'));
  var bar = document.querySelector('.floatbar');
  if (!steps.length || !bar) return;
  var KEY = 'hidedone:' + location.pathname;

  // Each step owns the elements after it, up to the next step or heading
  var groups = steps.map(function (st) {
    var parts = [];
    if (st.tagName === 'P') {
      var n = st.nextElementSibling;
      while (n && !n.classList.contains('step') && !/^(H1|H2|H3|HR|UL|OL)$/.test(n.tagName) && !n.querySelector('.step')) {
        parts.push(n); n = n.nextElementSibling;
      }
    }
    return { step: st, parts: parts };
  });

  var hide = false;
  try { hide = localStorage.getItem(KEY) === '1'; } catch (e) {}
  // "Scored only": show only steps marked with a star (scored in past practice/official keys)
  var SKEY = 'staronly:' + location.pathname;
  var starOnly = false;
  try { starOnly = localStorage.getItem(SKEY) === '1'; } catch (e) {}
  groups.forEach(function (g) { g.starred = g.step.textContent.indexOf('\u2B50') !== -1; });
  var nStar = groups.filter(function (g) { return g.starred; }).length;
  function stepTitle(st) {
    var bs = Array.prototype.filter.call(st.querySelectorAll('strong'), function (x) { return !/^\s*\d+(\.\d+)*\s*$/.test(x.textContent); });
    return bs.length ? bs[0].textContent.trim() : st.textContent.replace(/⭐/g, '').trim().slice(0, 80);
  }
  groups.forEach(function (g) {
    var num = g.step.querySelector('strong');
    g.num = num && /^\d+\.\d+$/.test(num.textContent.trim()) ? num.textContent.trim() : '';
    g.title = stepTitle(g.step);
    g.text = (g.step.textContent + ' ' + g.parts.map(function (x) { return x.textContent; }).join(' ')).toLowerCase();
  });
  function isDone(g) { return g.step.classList.contains('done'); }
  function jump(g) {
    lists.forEach(function (L) { L.close(); });
    if (g.step.hidden) {
      if (starOnly && !g.starred) { starOnly = false; try { localStorage.setItem(SKEY, '0'); } catch (e) {} }
      if (hide && isDone(g)) { hide = false; try { localStorage.setItem(KEY, '0'); } catch (e) {} }
      apply();
    }
    // open any tab panels that hide the step (e.g. a step inside a non-active tab)
    for (var el = g.step; el; el = el.parentElement) {
      if (el.classList && el.classList.contains('tab-panel') && el.hidden) {
        var box = el.parentElement, ps = Array.prototype.filter.call(box.children, function (c) { return c.classList.contains('tab-panel'); });
        var nav = box.querySelector(':scope > .tab-nav'), k = ps.indexOf(el);
        if (nav && nav.children[k]) nav.children[k].click();
      }
    }
    g.step.scrollIntoView({ behavior: 'smooth', block: 'center' });
    g.step.classList.add('flash'); setTimeout(function () { g.step.classList.remove('flash'); }, 1600);
  }

  // A bottom-bar button with a switch + a list popup: tap the switch to toggle, tap the rest to open the list.
  // Empty search box = the steps in `todo` not checked yet; typing searches all steps (titles and commands).
  var lists = [];
  function makeListButton(opt) {
    var wrap = document.createElement('div'); wrap.className = 'sec-wrap';
    var b = document.createElement('button');
    b.type = 'button'; b.className = 'fb-btn fb-toggle'; b.setAttribute('aria-haspopup', 'true'); b.setAttribute('aria-expanded', 'false');
    var menu = document.createElement('nav'); menu.className = 'sec-menu'; menu.hidden = true;
    var head = document.createElement('div'); head.className = 'list-head'; head.textContent = opt.heading;
    var search = document.createElement('input');
    search.type = 'search'; search.className = 'list-search';
    search.placeholder = opt.placeholder;
    search.setAttribute('aria-label', opt.heading);
    var hideDoneHere = false; // always starts OFF each time the list opens
    var hd = document.createElement('button');
    hd.type = 'button'; hd.className = 'fb-toggle list-hide';
    function paintHd() {
      hd.innerHTML = '<span class="sw" aria-hidden="true"></span> Hide done';
      hd.classList.toggle('on', hideDoneHere);
      hd.setAttribute('role', 'switch'); hd.setAttribute('aria-checked', hideDoneHere ? 'true' : 'false');
      hd.title = hideDoneHere ? 'ON: checked steps are left out of this list' : 'OFF: this list shows checked and unchecked steps';
    }
    paintHd();
    hd.addEventListener('click', function (e) {
      e.stopPropagation();
      hideDoneHere = !hideDoneHere;
      paintHd(); fill(); search.focus();
    });
    var row = document.createElement('div'); row.className = 'list-row';
    row.appendChild(search); row.appendChild(hd);
    var res = document.createElement('div');
    menu.appendChild(head); menu.appendChild(row); menu.appendChild(res);
    var shown = [];
    function fill() {
      res.innerHTML = '';
      var q = search.value.trim().toLowerCase();
      var t = document.createElement('div'); t.className = 'sec-title';
      var base = groups.filter(function (g) { return opt.todo(g) && !(hideDoneHere && isDone(g)); });
      var nDoneAll = groups.filter(function (g) { return opt.todo(g) && isDone(g); }).length;
      var nAll = groups.filter(opt.todo).length;
      if (!q) {
        shown = base;
        t.textContent = shown.length ? opt.what + ' (' + nDoneAll + '/' + nAll + ' done' + (hideDoneHere ? ', showing ' + shown.length + ' not done' : '') + ')' : 'All ' + opt.what.toLowerCase() + ' checked \uD83C\uDF89';
      } else {
        var qw = CPSearch.query(q);
        var hits = base.filter(function (g, i) {
          if (!g.tw) { g.tw = CPSearch.words(g.num + ' ' + g.title); g.bw = CPSearch.words(g.text); }
          var h = (g.num + ' ' + g.title).toLowerCase();
          var sc = /^\d+(\.\d*)?$/.test(q) ? (g.num.indexOf(q) === 0 ? 100 : 0) : CPSearch.score(qw, g.tw, g.bw);
          g.sc = sc ? sc + (h.indexOf(q) !== -1 ? 100 : 0) + (g.starred ? 0.5 : 0) : 0;
          g.ix = i;
          return sc > 0;
        });
        hits.sort(function (x, y) { return (y.sc - x.sc) || (x.ix - y.ix); });
        shown = hits;
        t.textContent = hits.length ? opt.what + ' matching "' + search.value.trim() + '" (' + hits.length + ')' : 'No ' + opt.what.toLowerCase() + ' match "' + search.value.trim() + '"';
      }
      res.appendChild(t);
      shown.forEach(function (g) {
        var a = document.createElement('a');
        a.href = '#' + (g.step.id || '');
        var box = document.createElement('span');
        box.className = 'li-box' + (isDone(g) ? ' on' : '');
        box.textContent = isDone(g) ? '\u2713' : '';
        box.title = isDone(g) ? 'Tap to untick this step' : 'Tap to tick this step';
        box.setAttribute('role', 'checkbox'); box.setAttribute('aria-checked', isDone(g) ? 'true' : 'false');
        box.addEventListener('click', function (e) {
          // the box ticks/unticks the step; the rest of the row still jumps to it
          e.preventDefault(); e.stopPropagation();
          var cb = g.step.querySelector('.step-cb');
          if (!cb) return;
          cb.checked = !cb.checked;
          cb.dispatchEvent(new Event('change', { bubbles: true }));
          search.focus({ preventScroll: true });
        });
        a.appendChild(box);
        a.appendChild(document.createTextNode((g.num ? g.num + '  ' : '') + (g.starred ? '\u2B50 ' : '') + g.title));
        if (isDone(g)) a.className = 'is-done';
        a.addEventListener('click', function (e) { e.preventDefault(); jump(g); });
        res.appendChild(a);
      });
    }
    var L = {
      btn: b,
      close: function () { menu.hidden = true; b.setAttribute('aria-expanded', 'false'); },
      refresh: function () { if (!menu.hidden) fill(); }
    };
    b.addEventListener('click', function (e) {
      e.stopPropagation();
      if (e.target.closest && e.target.closest('.sw')) { opt.toggle(); apply(); return; }
      if (menu.hidden) {
        lists.forEach(function (o) { if (o !== L) o.close(); });
        search.value = ''; hideDoneHere = false; paintHd(); fill(); menu.hidden = false; b.setAttribute('aria-expanded', 'true');
        setTimeout(function () { search.focus(); }, 0);
      } else L.close();
    });
    search.addEventListener('input', fill);
    search.addEventListener('keydown', function (e) { if (e.key === 'Enter' && shown.length) { e.preventDefault(); jump(shown[0]); } });
    document.addEventListener('click', function (e) { if (!menu.hidden && !wrap.contains(e.target)) L.close(); });
    document.addEventListener('keydown', function (e) { if (e.key === 'Escape') L.close(); });
    wrap.appendChild(menu); wrap.appendChild(b);
    L.wrap = wrap;
    lists.push(L);
    return L;
  }

  var starList = makeListButton({
    todo: function (g) { return g.starred; }, id: 'star',
    heading: '\u2B50 Search starred', placeholder: 'Search starred steps (e.g. guest, ftp, 3.8)', what: 'Starred steps',
    toggle: function () { starOnly = !starOnly; try { localStorage.setItem(SKEY, starOnly ? '1' : '0'); } catch (e) {} }
  });
  var doneList = makeListButton({
    todo: function () { return true; }, id: 'all',
    heading: '\uD83D\uDD0D Search all checklist', placeholder: 'Search all steps (e.g. guest, ftp, 3.8)', what: 'Steps',
    toggle: function () { hide = !hide; try { localStorage.setItem(KEY, hide ? '1' : '0'); } catch (e) {} }
  });

  function apply() {
    groups.forEach(function (g) {
      var off = (hide && isDone(g)) || (starOnly && !g.starred);
      g.step.hidden = off;
      g.parts.forEach(function (p) { p.hidden = off; });
    });
    var nDone = groups.filter(isDone).length;
    var starDone = groups.filter(function (g) { return g.starred && isDone(g); }).length;
    var sb = starList.btn, db = doneList.btn;
    sb.innerHTML = '<span class="sw" title="Turn Scored only on/off"></span> ⭐ Scored only ' + starDone + '/' + nStar + ' ▾';
    sb.classList.toggle('on', starOnly);
    sb.title = 'Switch: show only starred steps (' + (starOnly ? 'ON' : 'OFF') + '). Rest of the button: list and search the starred steps.';
    db.innerHTML = '<span class="sw" title="Turn Hide done on/off"></span> Hide done ' + nDone + '/' + groups.length + ' ▾';
    db.classList.toggle('on', hide);
    db.title = 'Switch: hide checked steps (' + (hide ? 'ON' : 'OFF') + '). Rest of the button: list and search all steps.';
    lists.forEach(function (L) { L.refresh(); });
  }
  document.addEventListener('change', function (e) {
    if (e.target.classList && e.target.classList.contains('step-cb')) setTimeout(apply, 0);
  });
  var reset = bar.querySelector('.fb-reset');
  if (reset) reset.addEventListener('click', function () { setTimeout(apply, 0); });
  bar.insertBefore(starList.wrap, reset || bar.querySelector('.totop'));
  bar.insertBefore(doneList.wrap, reset || bar.querySelector('.totop'));
  apply();

  // "Print scored": prints (or saves as PDF) only the starred steps, grouped under their section headings
  var pbtn = document.getElementById('print-btn');
  if (nStar && pbtn) {
    var sbtn = document.createElement('button');
    sbtn.type = 'button'; sbtn.className = 'theme-btn'; sbtn.id = 'print-scored-btn';
    sbtn.title = 'Print or save as PDF only the \u2B50 scored steps (' + nStar + ')';
    sbtn.textContent = '\uD83D\uDDA8\uFE0F Print scored \u2B50';
    pbtn.parentNode.insertBefore(sbtn, pbtn.nextSibling);
    var heads = Array.prototype.slice.call(document.querySelectorAll('h2'));
    function headOf(el) {
      var h = null;
      heads.forEach(function (x) { if (x.compareDocumentPosition(el) & Node.DOCUMENT_POSITION_FOLLOWING) h = x; });
      return h;
    }
    function strip(el) {
      el.removeAttribute('id'); el.hidden = false;
      Array.prototype.forEach.call(el.querySelectorAll('[id]'), function (x) { x.removeAttribute('id'); });
      return el;
    }
    sbtn.addEventListener('click', function () {
      var old = document.getElementById('print-scored'); if (old) old.remove();
      var box = document.createElement('div'); box.id = 'print-scored';
      var h1 = document.createElement('h1');
      h1.textContent = '\u2B50 Scored items: ' + document.title;
      box.appendChild(h1);
      var note = document.createElement('p'); note.className = 'ps-note';
      note.textContent = nStar + ' steps scored in official answer keys. Printed ' + new Date().toLocaleDateString() + '.';
      box.appendChild(note);
      var lastHead = null;
      groups.filter(function (g) { return g.starred; }).forEach(function (g) {
        var h = headOf(g.step);
        if (h && h !== lastHead) { box.appendChild(strip(h.cloneNode(true))); lastHead = h; }
        var item = document.createElement('div'); item.className = 'ps-item';
        var tp = g.step.closest('.tab-panel');
        if (tp && tp.dataset.label) {
          var t = document.createElement('div'); t.className = 'ps-tab'; t.textContent = 'Tab: ' + tp.dataset.label;
          item.appendChild(t);
        }
        var st = strip(g.step.cloneNode(true));
        if (st.tagName === 'LI') { var ul = document.createElement('ul'); ul.appendChild(st); st = ul; }
        item.appendChild(st);
        g.parts.forEach(function (p) { item.appendChild(strip(p.cloneNode(true))); });
        box.appendChild(item);
      });
      document.body.appendChild(box);
      document.documentElement.classList.add('printing-scored');
      setTimeout(function () { window.print(); }, 50);
    });
    window.addEventListener('afterprint', function () {
      document.documentElement.classList.remove('printing-scored');
      var b = document.getElementById('print-scored'); if (b) b.remove();
    });
  }
});

// Service picker: tick services to disable, the $svc line in the command updates automatically
document.addEventListener('DOMContentLoaded', function () {
  var CATALOG = [
    ['TlntSvr', 'Telnet', 'plain-text remote shell', true],
    ['ftpsvc', 'FTP Server (IIS)', 'scored in 16 keys', true],
    ['SNMP', 'SNMP Service', 'network management', true],
    ['SNMPTRAP', 'SNMP Trap', 'network management', true],
    ['RemoteRegistry', 'Remote Registry', 'edit registry remotely', true],
    ['RemoteAccess', 'Routing and Remote Access', 'VPN / routing', true],
    ['SSDPSRV', 'SSDP Discovery', 'UPnP discovery', true],
    ['upnphost', 'UPnP Device Host', 'UPnP', true],
    ['WebClient', 'WebClient', 'WebDAV', true],
    ['SharedAccess', 'Internet Connection Sharing', 'ICS', true],
    ['simptcp', 'Simple TCP/IP Services', 'echo, chargen…', true],
    ['RpcLocator', 'RPC Locator', 'legacy', true],
    ['Fax', 'Fax', 'legacy', true],
    ['W3SVC', 'World Wide Web Publishing (IIS)', 'only if NOT required', false],
    ['SMTPSVC', 'SMTP (mail)', 'only if NOT required', false],
    ['DNS', 'DNS Server', 'only if NOT required (keep on a DC)', false],
    ['Spooler', 'Print Spooler', 'only if no printing', false],
    ['WinRM', 'Windows Remote Management', 'only if NOT required', false],
    ['TermService', 'Remote Desktop Services', 'only if NOT required (usually critical on Server!)', false]
  ];
  document.querySelectorAll('div.svc-picker').forEach(function (box) {
    var code = box.querySelector('pre code');
    if (!code) return;
    var pre = code.parentNode;
    var picker = document.createElement('div');
    picker.className = 'svc-list';
    var checks = [];
    function build() {
      var sel = checks.filter(function (c) { return c.cb.checked; }).map(function (c) { return "'" + c.id + "'"; });
      var line = '$svc = ' + (sel.length ? sel.join(',') : '@()');
      var lines = code.textContent.split('\n');
      for (var i = 0; i < lines.length; i++) { if (/^\$svc\s*=/.test(lines[i])) { lines[i] = line; break; } }
      code.textContent = lines.join('\n');
      count.textContent = sel.length + ' selected';
    }
    function group(title) { var h = document.createElement('div'); h.className = 'svc-group'; h.textContent = title; picker.appendChild(h); }
    group('Usually safe to disable');
    CATALOG.forEach(function (c, i) {
      if (i === 13) group('Disable only if the README does NOT require it');
      var lab = document.createElement('label'); lab.className = 'svc-item';
      var cb = document.createElement('input'); cb.type = 'checkbox'; cb.checked = c[3];
      cb.addEventListener('change', build);
      var name = document.createElement('code'); name.textContent = c[0];
      var desc = document.createElement('span'); desc.textContent = ' ' + c[1] + ' (' + c[2] + ')';
      lab.appendChild(cb); lab.appendChild(name); lab.appendChild(desc);
      picker.appendChild(lab);
      checks.push({ id: c[0], cb: cb, def: c[3] });
    });
    var tools = document.createElement('div'); tools.className = 'svc-tools';
    function tbtn(t, fn) { var b = document.createElement('button'); b.type = 'button'; b.className = 'ph-btn'; b.textContent = t; b.addEventListener('click', function () { fn(); build(); }); tools.appendChild(b); }
    tbtn('Defaults', function () { checks.forEach(function (c) { c.cb.checked = c.def; }); });
    tbtn('Select all', function () { checks.forEach(function (c) { c.cb.checked = true; }); });
    tbtn('Select none', function () { checks.forEach(function (c) { c.cb.checked = false; }); });
    var count = document.createElement('span'); count.className = 'svc-count';
    tools.appendChild(count);
    picker.insertBefore(tools, picker.firstChild);
    var host = pre.closest('div.highlighter-rouge') || pre;
    host.parentNode.insertBefore(picker, host);
    var reset = pre.querySelector('.cp-reset');
    if (reset) reset.addEventListener('click', function () { setTimeout(function () { checks.forEach(function (c) { c.cb.checked = c.def; }); build(); }, 0); });
    build();
  });
});

// "Sections" button in the bottom toolbar: search box + list of every section (h2) and sub-section (h3).
// Empty box = the whole list; typing searches headings first, then the text inside each section. Enter jumps to the first result.
document.addEventListener('DOMContentLoaded', function () {
  var bar = document.querySelector('.floatbar');
  var heads = Array.prototype.filter.call(document.querySelectorAll('h2, h3'), function (h) { return !h.closest('blockquote, .sec-menu, .floatbar'); });
  if (!bar || heads.filter(function (h) { return h.tagName === 'H2'; }).length < 2) return;
  var items = heads.map(function (h) {
    if (!h.id) h.id = h.textContent.trim().toLowerCase().replace(/[^\w]+/g, '-');
    var body = [], n = h.nextElementSibling;
    while (n && !/^(H1|H2|H3)$/.test(n.tagName)) { body.push(CPSearch.text(n)); n = n.nextElementSibling; }
    var title = h.textContent.trim();
    return { h: h, title: title, sub: h.tagName === 'H3', t: title.toLowerCase(), body: body.join(' ').replace(/\s+/g, ' ') };
  });
  items.forEach(function (it) { it.tw = CPSearch.words(it.title); it.bw = CPSearch.words(it.body); });
  // Every command block is also a search result, labelled with its section, tab and caption
  function sectionOf(el) { var hit = null; items.forEach(function (it) { if (it.h.compareDocumentPosition(el) & Node.DOCUMENT_POSITION_FOLLOWING) hit = it; }); return hit; }
  function captionOf(pre) {
    var parts = [], node = pre.closest('div.highlighter-rouge') || pre;
    var panel = pre.closest('.tab-panel');
    if (panel) {
      var box = panel.parentElement, ps = Array.prototype.filter.call(box.children, function (c) { return c.classList.contains('tab-panel'); });
      var nav = box.querySelector(':scope > .tab-nav'), k = ps.indexOf(panel);
      if (nav && nav.children[k]) parts.push(CPSearch.text(nav.children[k]));
    }
    for (var p = node.previousElementSibling, n = 0; p && n < 3; p = p.previousElementSibling, n++) {
      if (/^(H1|H2|H3|PRE)$/.test(p.tagName) || p.querySelector('pre')) break;
      if (/^(P|LI|UL|OL|BLOCKQUOTE)$/.test(p.tagName) && p.textContent.trim()) { parts.push(CPSearch.text(p)); capEls.push(p); break; }
    }
    if (parts.length < 2 && panel) {
      var outer = panel.parentElement.previousElementSibling;
      if (outer && !/^(H1|H2|H3)$/.test(outer.tagName) && outer.textContent.trim()) parts.unshift(CPSearch.text(outer).slice(0, 120));
    }
    return parts.join(' › ');
  }
  // Every piece of content is a search result: commands, table rows, list items and paragraphs.
  var pieces = [], capEls = [], caps = new Map();
  Array.prototype.forEach.call(document.querySelectorAll('pre'), function (pre) { caps.set(pre, captionOf(pre)); });
  Array.prototype.forEach.call(document.querySelectorAll('pre, tr, li, p, dd'), function (el) {
    if (el.closest('.floatbar, .sec-menu, .toc, nav, header, .topbar, .tab-nav, h1, h2, h3, thead')) return;
    var tag = el.tagName;
    if (capEls.indexOf(el) !== -1) return;                       // a command's caption shows with the command
    if (tag !== 'PRE') {
      if (el.querySelector('pre, li, p, table')) return;          // only the smallest pieces
      if (tag === 'P' && el.closest('li, td, th')) return;
    }
    var sec = sectionOf(el), txt = tag === 'PRE' ? CPSearch.text(el) : CPSearch.text(el);
    if (!txt || txt.length < 3) return;
    var it = { el: el, cmd: tag === 'PRE', text: txt, sec: sec ? sec.title : '' };
    if (it.cmd) it.cap = caps.get(el) || '';
    if (tag === 'TR') it.text = Array.prototype.map.call(el.children, function (c) { return CPSearch.text(c); }).join('  ·  ');
    it.tw = CPSearch.words(it.text + ' ' + (it.cap || ''));
    it.bw = CPSearch.words(it.sec);
    it.lw = CPSearch.words((it.cap || it.text).slice(0, 110));  // the first line: step title or caption
    it.len = it.text.length + (it.cap || '').length;
    pieces.push(it);
  });
  var wrap = document.createElement('div'); wrap.className = 'sec-wrap';
  var btn = document.createElement('button');
  btn.type = 'button'; btn.className = 'fb-btn'; btn.textContent = '🔍 Sections ▾';
  btn.title = 'Search and jump to any section';
  btn.setAttribute('aria-haspopup', 'true'); btn.setAttribute('aria-expanded', 'false');
  var menu = document.createElement('nav'); menu.className = 'sec-menu'; menu.hidden = true;
  var head = document.createElement('div'); head.className = 'list-head'; head.textContent = '🔍 Search this page';
  var search = document.createElement('input');
  search.type = 'search'; search.className = 'list-search';
  search.placeholder = 'Search everything on this page (e.g. port listen)';
  search.setAttribute('aria-label', 'Search sections');
  var subs = true; // in-list switch: show sub-sections (h3) too; starts ON each time the list opens
  var sw = document.createElement('button');
  sw.type = 'button'; sw.className = 'fb-toggle list-hide';
  function paintSw() {
    sw.innerHTML = '<span class="sw" aria-hidden="true"></span> Sub-sections';
    sw.classList.toggle('on', subs);
    sw.setAttribute('role', 'switch'); sw.setAttribute('aria-checked', subs ? 'true' : 'false');
    sw.title = subs ? 'ON: list shows sections and sub-sections' : 'OFF: list shows main sections only';
  }
  paintSw();
  sw.addEventListener('click', function (e) { e.stopPropagation(); subs = !subs; paintSw(); fill(); search.focus(); });
  var row = document.createElement('div'); row.className = 'list-row';
  row.appendChild(search); row.appendChild(sw);
  var res = document.createElement('div');
  menu.appendChild(head); menu.appendChild(row); menu.appendChild(res);
  var shown = [];
  function jump(it) {
    close();
    var target = it.el || it.h;
    for (var el = target; el; el = el.parentElement) {
      if (el.tagName === 'DETAILS') el.open = true;
      if (el.classList && el.classList.contains('tab-panel') && el.hidden) {
        var box = el.parentElement, ps = Array.prototype.filter.call(box.children, function (c) { return c.classList.contains('tab-panel'); });
        var nav = box.querySelector(':scope > .tab-nav'), k = ps.indexOf(el);
        if (nav && nav.children[k]) nav.children[k].click();
      }
    }
    if (it.h) history.replaceState(null, '', '#' + it.h.id);
    target.scrollIntoView({ behavior: 'smooth', block: it.h ? 'start' : 'center' });
    target.classList.remove('flash-step'); void target.offsetWidth; target.classList.add('flash-step');
  }
  function marked(parent, text, qw) { // writes text into parent, highlighting the words that matched
    String(text).split(/([A-Za-z0-9$]+)/).forEach(function (part, i) {
      if (i % 2 && qw.some(function (q) { return CPSearch.hits(q, part); })) {
        var m = document.createElement('mark'); m.textContent = part; parent.appendChild(m);
      } else if (part) parent.appendChild(document.createTextNode(part));
    });
  }
  function cut(t, n) { return t.length > n ? t.slice(0, n - 1) + '…' : t; }
  function makeRow(it, q, qw, cur) {
    var a = document.createElement('a');
    a.href = it.h ? '#' + it.h.id : '#';
    if (it.h) {
      a.textContent = (it.sub && !q ? '↳ ' : '') + it.title;
      if (it.sub && !q) a.className = 'sec-sub';
      if (it === cur) a.classList.add('current');
    } else {
      a.className = 'sec-hit';
      if (it.cmd && it.cap) { var cp = document.createElement('span'); cp.className = 'sec-cap'; marked(cp, cut(it.cap, 160), qw); a.appendChild(cp); }
      var body = document.createElement(it.cmd ? 'code' : 'span');
      body.className = it.cmd ? 'sec-code' : 'sec-text';
      marked(body, cut(it.text, it.cmd ? 300 : 260), qw);
      a.appendChild(body);
      if (it.sec) { var sn = document.createElement('span'); sn.className = 'sec-snip'; sn.textContent = it.sec; a.appendChild(sn); }
    }
    a.addEventListener('click', function (e) { e.preventDefault(); jump(it); });
    return a;
  }
  function fill() {
    res.innerHTML = '';
    var q = search.value.trim().toLowerCase(), qw = CPSearch.query(q);
    var cur = null;
    items.forEach(function (it) { if (it.h.getBoundingClientRect().top < 120 && it.h.offsetParent) cur = it; });
    var pool = items.filter(function (it) { return subs || !it.sub; });
    function title(txt) { var t = document.createElement('div'); t.className = 'sec-title'; t.textContent = txt; res.appendChild(t); }
    if (!qw.length) {
      shown = pool;
      title((subs ? 'All sections' : 'Main sections') + ' (' + pool.length + ')');
      pool.forEach(function (it) { res.appendChild(makeRow(it, '', [], cur)); });
      if (cur) setTimeout(function () { var c = res.querySelector('a.current'); if (c) c.scrollIntoView({ block: 'nearest' }); }, 0);
      return;
    }
    function rank(list, bodyToo) {
      return list.map(function (it, i) { it.tsc = CPSearch.score(qw, it.tw, bodyToo ? it.bw : []); it.ix = i; return it; })
        .filter(function (it) { return it.tsc > 0; })
        .sort(function (x, y) { return (y.tsc - x.tsc) || (x.ix - y.ix); });
    }
    var sh = rank(pool, false), ph = rank(pieces, true);
    ph.forEach(function (it) { it.tsc += (CPSearch.score(qw, it.lw, []) ? 12 : 0) + (it.cmd ? 6 : 0) - Math.min(4, it.len / 150); });
    ph.sort(function (x, y) { return (y.tsc - x.tsc) || (x.ix - y.ix); });
    var more = ph.length > 60; ph = ph.slice(0, 60);
    shown = ph.length ? ph.concat(sh) : sh;
    if (!ph.length && !sh.length) { title('Nothing matches "' + search.value.trim() + '"'); return; }
    if (ph.length) { title('Matches (' + ph.length + (more ? '+, type more words to narrow' : '') + ')'); ph.forEach(function (it) { res.appendChild(makeRow(it, q, qw)); }); }
    if (sh.length) { title('Sections named like this (' + sh.length + ')'); sh.forEach(function (it) { res.appendChild(makeRow(it, q, qw, cur)); }); }
  }
  function open() { search.value = ''; subs = true; paintSw(); fill(); menu.hidden = false; btn.setAttribute('aria-expanded', 'true'); setTimeout(function () { search.focus(); }, 0); }
  function close() { menu.hidden = true; btn.setAttribute('aria-expanded', 'false'); }
  btn.addEventListener('click', function (e) { e.stopPropagation(); if (menu.hidden) { document.querySelectorAll('.sec-menu').forEach(function (m) { if (m !== menu && !m.hidden) m.parentElement.querySelector('button.fb-btn').click(); }); open(); } else close(); });
  search.addEventListener('input', fill);
  search.addEventListener('keydown', function (e) { if (e.key === 'Enter' && shown.length) { e.preventDefault(); jump(shown[0]); } });
  document.addEventListener('click', function (e) { if (!menu.hidden && !wrap.contains(e.target)) close(); });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') close(); });
  wrap.appendChild(menu); wrap.appendChild(btn);
  bar.insertBefore(wrap, bar.firstChild);
});

// Turn step references ("step 9.4", "(5.2)", "§13") in normal text into links that jump to that step/section
document.addEventListener('DOMContentLoaded', function () {
  var steps = {};
  document.querySelectorAll('.step').forEach(function (el) {
    var num = el.querySelector('strong');
    var t = num && num.textContent.trim();
    if (t && /^\d+\.\d+$/.test(t)) {
      el.id = el.id || 'step-' + t.replace('.', '-');
      steps[t] = el.id;
    }
  });
  var secs = {};
  document.querySelectorAll('h2').forEach(function (h) {
    var m = h.textContent.trim().match(/^(\d+)\./);
    if (m && h.id) secs[m[1]] = h.id;
  });
  if (!Object.keys(steps).length && !Object.keys(secs).length) return;

  var SKIP = 'CODE,PRE,A,BUTTON,INPUT,LABEL,H1,H2,H3,SCRIPT,STYLE,NAV,TEXTAREA';
  var walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, {
    acceptNode: function (n) {
      for (var p = n.parentNode; p && p !== document.body; p = p.parentNode) {
        if (SKIP.indexOf(p.tagName) !== -1) return NodeFilter.FILTER_REJECT;
        if (p.classList && (p.classList.contains('floatbar') || p.classList.contains('toc') || p.classList.contains('ph-bar') || p.classList.contains('svc-list') || p.classList.contains('topbar'))) return NodeFilter.FILTER_REJECT;
        // the step's own number (first <strong> of a step) is not a reference
        if (p.tagName === 'STRONG' && p.parentNode && p.parentNode.classList && p.parentNode.classList.contains('step') && p.parentNode.querySelector('strong') === p) return NodeFilter.FILTER_REJECT;
      }
      return /\d\.\d|§\s?\d/.test(n.nodeValue) ? NodeFilter.FILTER_ACCEPT : NodeFilter.FILTER_REJECT;
    }
  });
  var nodes = [];
  while (walker.nextNode()) nodes.push(walker.currentNode);

  var RE = /§\s?(\d+)|(\d{1,2})\.(\d{1,2})(?![\d])/g;
  nodes.forEach(function (node) {
    var text = node.nodeValue, last = 0, m, frag = null;
    RE.lastIndex = 0;
    while ((m = RE.exec(text))) {
      var before = text.slice(0, m.index);
      var href = null;
      if (m[1]) {
        if (secs[m[1]]) href = '#' + secs[m[1]];
      } else {
        var key = m[2] + '.' + m[3];
        var prev = text.charAt(m.index - 1), next = text.charAt(m.index + m[0].length), next2 = text.charAt(m.index + m[0].length + 1);
        var versionish = /[\d.]/.test(prev) || (next === '.' && /\d/.test(next2)) || /(Rules Book|version|PowerShell|SMB|v)\s*$/i.test(before);
        if (!versionish && steps[key]) href = '#' + steps[key];
      }
      if (!href) continue;
      frag = frag || document.createDocumentFragment();
      frag.appendChild(document.createTextNode(text.slice(last, m.index)));
      var a = document.createElement('a');
      a.href = href; a.className = 'step-ref'; a.textContent = m[0];
      a.title = 'Jump to ' + m[0].replace(/^§\s?/, 'section ');
      frag.appendChild(a);
      last = m.index + m[0].length;
    }
    if (frag) {
      frag.appendChild(document.createTextNode(text.slice(last)));
      node.parentNode.replaceChild(frag, node);
    }
  });

  // If the target step is hidden by "Scored only" / "Hide done", show it before jumping, and flash it
  document.addEventListener('click', function (e) {
    var a = e.target.closest && e.target.closest('a.step-ref');
    if (!a) return;
    var el = document.getElementById(a.getAttribute('href').slice(1));
    if (!el) return;
    e.preventDefault();
    if (el.hidden) { el.hidden = false; var n = el.nextElementSibling; while (n && !n.classList.contains('step') && !/^(H1|H2|H3|HR)$/.test(n.tagName)) { n.hidden = false; n = n.nextElementSibling; } }
    el.scrollIntoView({ behavior: 'smooth', block: 'start' });
    history.replaceState(null, '', a.getAttribute('href'));
    el.classList.remove('flash'); void el.offsetWidth; el.classList.add('flash');
  });
});


// Turn tab references ("Tab 2a", "2b", "7. Test again", "step 10.10 → winget hangs", "[No winget]") into links that open that tab
document.addEventListener('DOMContentLoaded', function () {
  var boxes = Array.prototype.slice.call(document.querySelectorAll('div.tabs'));
  if (!boxes.length) return;
  function btns(box) { return Array.prototype.slice.call(box.querySelectorAll('.tab-nav .tab-btn')); }
  function keyOf(label) { var m = label.match(/^(\d+[a-z]?)\./i); return m ? m[1].toLowerCase() : null; }
  function nearestBox(node) {
    var inside = node.closest && node.closest('div.tabs');
    if (inside) return inside;
    var before = null;
    boxes.forEach(function (b) { if (b.compareDocumentPosition(node) & Node.DOCUMENT_POSITION_FOLLOWING) before = b; });
    return before;
  }
  function boxAfterStep(stepEl) {
    for (var i = 0; i < boxes.length; i++) if (stepEl.compareDocumentPosition(boxes[i]) & Node.DOCUMENT_POSITION_FOLLOWING) return boxes[i];
    return null;
  }
  function findBtn(box, text, loose) {
    if (!box) return null;
    var t = text.trim().replace(/^\[|\]$/g, '').toLowerCase();
    var m = t.match(/^tabs?\s+(\d+[a-z]?)$/) || t.match(/^(\d+[a-z]?)$/) || t.match(/^(\d+[a-z]?)\.\s/);
    var list = btns(box);
    for (var i = 0; i < list.length; i++) {
      var lab = list[i].dataset.label.toLowerCase();
      if (m && keyOf(list[i].dataset.label) === m[1]) return list[i];
      if (!m && (lab === t || (loose && t.length >= 4 && lab.indexOf(t) === 0))) return list[i];
    }
    return null;
  }
  document.querySelectorAll('strong').forEach(function (st) {
    if (st.closest('pre, code, .tab-nav, .floatbar, .toc, h1, h2, h3, a, .ph-bar')) return;
    if (st.parentNode && st.parentNode.classList && st.parentNode.classList.contains('step') && st.parentNode.querySelector('strong') === st) return;
    var text = st.textContent;
    var btn = null;
    // "step 10.10 → **label**": use that step's tabs
    var prev = st.previousSibling, hops = 0;
    while (prev && hops < 3 && !btn) {
      if (prev.nodeType === 1 && prev.classList && prev.classList.contains('step-ref')) {
        var target = document.getElementById(prev.getAttribute('href').slice(1));
        if (target) btn = findBtn(boxAfterStep(target), text, true);
        break;
      }
      prev = prev.previousSibling; hops++;
    }
    if (!btn) btn = findBtn(nearestBox(st), text, false);
    if (!btn) return;
    var a = document.createElement('a');
    a.href = '#'; a.className = 'step-ref tab-ref'; a.title = 'Open tab: ' + btn.dataset.label;
    st.parentNode.insertBefore(a, st); a.appendChild(st);
    a.addEventListener('click', function (e) {
      e.preventDefault();
      var box = btn.closest('div.tabs');
      var stepEl = box && box.previousElementSibling;
      if (box && box.hidden) box.hidden = false;
      btn.click();
      (box || btn).scrollIntoView({ behavior: 'smooth', block: 'start' });
      var nav = btn.closest('.tab-nav');
      if (nav) { nav.classList.remove('flash-nav'); void nav.offsetWidth; nav.classList.add('flash-nav'); }
    });
  });
});

// Type once, fill everywhere: a fill-in box updates boxes with the same name in the same step (checklists) or sub-section (guides)
document.addEventListener('DOMContentLoaded', function () {
  function sectionOf(el) {
    var n = el;
    while (n && n !== document.body) {
      var p = n.previousElementSibling;
      while (p) { if (/^H[234]$/.test(p.tagName) || (p.classList && p.classList.contains('step'))) return p; p = p.previousElementSibling; }
      n = n.parentNode;
    }
    return null;
  }
  var boxes = Array.prototype.slice.call(document.querySelectorAll('.ph-field input'));
  boxes.forEach(function (inp) {
    inp._sec = sectionOf(inp.closest('.ph-bar'));
    inp._name = inp.dataset.name || inp.placeholder;
  });
  var syncing = false;
  function sync(src) {
    if (syncing) return;
    syncing = true;
    boxes.forEach(function (o) {
      if (o !== src && o._name === src._name && o._sec === src._sec && o.value !== src.value) {
        o.value = src.value;
        o.dispatchEvent(new Event('input'));
      }
    });
    syncing = false;
  }
  boxes.forEach(function (inp) {
    inp.addEventListener('input', function () { sync(inp); });
    inp.addEventListener('blur', function () { setTimeout(function () { sync(inp); }, 0); });
  });
});

// External links open in a new tab (site pages and in-page jumps stay in the same tab)
document.addEventListener('DOMContentLoaded', function () {
  document.querySelectorAll('a[href]').forEach(function (a) {
    var href = a.getAttribute('href');
    if (!/^https?:\/\//i.test(href)) return;
    try { if (new URL(href).host === location.host) return; } catch (e) { return; }
    a.target = '_blank';
    a.rel = 'noopener noreferrer';
    if (!a.title) a.title = 'Opens in a new tab';
  });
});

// Fill-in for commands inside tables/text: click a `command <with> <placeholders>` to get boxes + Copy
document.addEventListener('DOMContentLoaded', function () {
  var PH = /<([A-Za-z][A-Za-z0-9 ._\-]*)>/g;
  function clean(v) {
    v = v.replace(/^\s+|\s+$/g, '');
    var m = v.match(/^(["'“‘])([\s\S]*)(["'”’])$/);
    if (m) v = m[2].replace(/^\s+|\s+$/g, '');
    return v;
  }
  function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) return navigator.clipboard.writeText(text);
    var t = document.createElement('textarea'); t.value = text; t.style.position = 'fixed'; t.style.opacity = '0';
    document.body.appendChild(t); t.select(); try { document.execCommand('copy'); } finally { t.remove(); }
    return Promise.resolve();
  }
  var open = null;
  function closeOpen() { if (open) { open.remove(); open = null; } }
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') closeOpen(); });
  document.addEventListener('click', function (e) { if (open && !open.contains(e.target) && !(e.target.closest && e.target.closest('code.inline-fill'))) closeOpen(); });

  document.querySelectorAll('code').forEach(function (code) {
    if (code.closest('pre, .ph-bar, .inline-pop, .tab-nav, .floatbar, h1, h2, h3')) return;
    var original = code.textContent;
    PH.lastIndex = 0;
    if (!PH.test(original)) return;
    code.classList.add('inline-fill');
    code.title = 'Click to fill in the values and copy';
    var sib = code.nextElementSibling;
    if (sib && sib.classList.contains('cp-inline')) sib.remove();
    var values = {};
    code.addEventListener('click', function (e) {
      e.stopPropagation();
      if (open && open._for === code) { closeOpen(); return; }
      closeOpen();
      var names = []; var m; PH.lastIndex = 0;
      while ((m = PH.exec(original))) if (names.indexOf(m[1]) < 0) names.push(m[1]);
      var pop = document.createElement('div'); pop.className = 'inline-pop'; pop._for = code;
      var preview = document.createElement('code'); preview.className = 'inline-pop-preview';
      function resolved() { return original.replace(PH, function (all, n) { return values[n] ? values[n] : all; }); }
      function render() { preview.textContent = resolved(); }
      names.forEach(function (n, i) {
        var lab = document.createElement('label'); lab.className = 'ph-field';
        var sp = document.createElement('span'); sp.textContent = n;
        var inp = document.createElement('input'); inp.type = 'text'; inp.placeholder = phExample(n); inp.dataset.name = n; inp.spellcheck = false; inp.autocomplete = 'off';
        inp.value = values[n] || '';
        inp.addEventListener('input', function () { values[n] = clean(inp.value); render(); });
        inp.addEventListener('keydown', function (ev) { if (ev.key === 'Enter') cbtn.click(); });
        lab.appendChild(sp); lab.appendChild(inp); pop.appendChild(lab);
        if (i === 0) setTimeout(function () { inp.focus(); }, 0);
      });
      var row = document.createElement('div'); row.className = 'inline-pop-row';
      var cbtn = document.createElement('button'); cbtn.type = 'button'; cbtn.className = 'ph-btn'; cbtn.textContent = 'Copy';
      cbtn.addEventListener('click', function () { copyText(resolved()).then(function () { cbtn.textContent = '✓ Copied'; setTimeout(function () { cbtn.textContent = 'Copy'; }, 1200); }); });
      var rbtn = document.createElement('button'); rbtn.type = 'button'; rbtn.className = 'ph-btn'; rbtn.textContent = '↺ Reset';
      rbtn.addEventListener('click', function () { values = {}; pop.querySelectorAll('input').forEach(function (x) { x.value = ''; }); render(); });
      var xbtn = document.createElement('button'); xbtn.type = 'button'; xbtn.className = 'ph-btn'; xbtn.textContent = '✕';
      xbtn.title = 'Close'; xbtn.addEventListener('click', closeOpen);
      row.appendChild(preview); row.appendChild(cbtn); row.appendChild(rbtn); row.appendChild(xbtn);
      pop.appendChild(row);
      code.parentNode.insertBefore(pop, code.nextSibling);
      open = pop;
      render();
    });
  });
});

// Page filter (Audit & Lookup): type to show only matching commands
document.addEventListener('DOMContentLoaded', function () {
  var host = document.getElementById('page-filter');
  if (!host) return;
  var wrap = document.createElement('div'); wrap.className = 'pf-wrap';
  var inp = document.createElement('input'); inp.type = 'search'; inp.className = 'pf-input';
  inp.placeholder = '🔎 Filter commands… (e.g. group, hidden, port, password, share)';
  var count = document.createElement('span'); count.className = 'pf-count';
  wrap.appendChild(inp); wrap.appendChild(count); host.appendChild(wrap);
  var kids = Array.prototype.slice.call(document.body.children);
  var groups = [], sections = [], curSec = null;
  kids.forEach(function (el) {
    if (el.tagName === 'H2') { curSec = { head: el, groups: [], fixes: [] }; sections.push(curSec); return; }
    if (!curSec) return;
    var t = el.textContent.trim();
    if (el.tagName === 'P' && t.charAt(0) === '▸') { var g = { els: [el], sec: curSec }; groups.push(g); curSec.groups.push(g); curSec.cur = g; return; }
    if (el.tagName === 'P' && /^Fix it:/.test(t)) { curSec.fixes.push(el); curSec.cur = null; return; }
    if (curSec.cur) curSec.cur.els.push(el);
  });
  function apply() {
    var words = inp.value.toLowerCase().split(/\s+/).filter(Boolean);
    var shown = 0;
    groups.forEach(function (g) {
      var text = (g.sec.head.textContent + ' ' + g.els.map(function (e) { return e.textContent; }).join(' ')).toLowerCase();
      var ok = words.every(function (w) { return text.indexOf(w) !== -1; });
      g.els.forEach(function (e) { e.hidden = !ok; });
      if (ok) shown++;
    });
    sections.forEach(function (sec) {
      var any = sec.groups.some(function (g) { return !g.els[0].hidden; });
      sec.head.hidden = !any; sec.fixes.forEach(function (f) { f.hidden = !any; });
    });
    count.textContent = words.length ? shown + ' of ' + groups.length + ' commands' : groups.length + ' commands';
  }
  inp.addEventListener('input', apply);
  inp.addEventListener('keydown', function (e) { if (e.key === 'Escape') { inp.value = ''; apply(); } });
  apply();
});

// Arriving from another page with #step-x-y: scroll to it once step anchors exist (and show it if filtered)
window.addEventListener('load', function () {
  var h = decodeURIComponent(location.hash || '').slice(1);
  if (!h) return;
  var el = document.getElementById(h);
  if (!el) return;
  if (el.hidden) el.hidden = false;
  setTimeout(function () {
    el.scrollIntoView({ block: 'start' });
    if (el.classList.contains('step')) { el.classList.remove('flash'); void el.offsetWidth; el.classList.add('flash'); }
  }, 50);
});

// Firewall group picker: tick groups, every $groups line in the box updates (check / disable / undo)
document.addEventListener('DOMContentLoaded', function () {
  var CATALOG = [
    ['Remote Assistance', 'lets someone see and control your screen to "help" you (scored in official keys)', true],
    ['Remote Service Management', 'lets other computers start, stop, or create services on this PC', true],
    ['Remote Event Log Management', "lets other computers read this PC's event logs", true],
    ['Remote Scheduled Tasks Management', 'lets other computers create scheduled tasks here (an attacker favorite)', true],
    ['Remote Volume Management', "lets other computers manage this PC's disks", true],
    ['Windows Management Instrumentation (WMI)', 'lets other computers run management commands and queries on this PC', true],
    ['Telnet Server', 'old remote command line that sends passwords in plain text', true],
    ['FTP Server', 'file-transfer server with plain-text passwords (scored in 16 keys)', true],
    ['SNMP Trap', 'old network-monitoring messages', true],
    ['Routing and Remote Access', 'lets this PC act as a VPN server or router', true],
    ['Network Discovery', 'makes this PC visible to other computers on the network', true],
    ['Remote Desktop', "lets people log in to this PC's desktop from another computer (port 3389). Often REQUIRED on Server", false],
    ['File and Printer Sharing', "lets others open this PC's shared folders and printers (SMB). Keep if a share is required", false],
    ['Windows Remote Management', 'lets admins run PowerShell on this PC from another computer (WinRM). May be required', false]
  ];
  document.querySelectorAll('div.fw-picker').forEach(function (box) {
    var codes = Array.prototype.slice.call(box.querySelectorAll('pre code'));
    if (!codes.length) return;
    var list = document.createElement('div'); list.className = 'svc-list';
    var checks = [];
    var count = document.createElement('span'); count.className = 'svc-count';
    function build() {
      var sel = checks.filter(function (c) { return c.cb.checked; }).map(function (c) { return "'" + c.id + "'"; });
      var line = '$groups = ' + (sel.length ? sel.join(',') : '@()');
      codes.forEach(function (code) {
        var lines = code.textContent.split('\n');
        for (var i = 0; i < lines.length; i++) if (/^\$groups\s*=/.test(lines[i])) { lines[i] = line; break; }
        code.textContent = lines.join('\n');
      });
      count.textContent = sel.length + ' selected';
    }
    var tools = document.createElement('div'); tools.className = 'svc-tools';
    function tbtn(t, fn) { var b = document.createElement('button'); b.type = 'button'; b.className = 'ph-btn'; b.textContent = t; b.addEventListener('click', function () { fn(); build(); }); tools.appendChild(b); }
    tbtn('Defaults', function () { checks.forEach(function (c) { c.cb.checked = c.def; }); });
    tbtn('Select all', function () { checks.forEach(function (c) { c.cb.checked = true; }); });
    tbtn('Select none', function () { checks.forEach(function (c) { c.cb.checked = false; }); });
    tools.appendChild(count);
    var title = document.createElement('div'); title.className = 'svc-group'; title.textContent = '🛡️ Tick the firewall groups to check / disable';
    list.appendChild(title); list.appendChild(tools);
    CATALOG.forEach(function (c, i) {
      if (i === 11) { var h = document.createElement('div'); h.className = 'svc-group'; h.textContent = 'Often required: tick only if the README does NOT need it'; list.appendChild(h); }
      var lab = document.createElement('label'); lab.className = 'svc-item';
      var cb = document.createElement('input'); cb.type = 'checkbox'; cb.checked = c[2]; cb.addEventListener('change', build);
      var name = document.createElement('strong'); name.textContent = c[0];
      var desc = document.createElement('span'); desc.className = 'fw-desc'; desc.textContent = c[1];
      var txt = document.createElement('span'); txt.className = 'fw-txt'; txt.appendChild(name); txt.appendChild(desc);
      lab.appendChild(cb); lab.appendChild(txt); list.appendChild(lab);
      checks.push({ id: c[0], cb: cb, def: c[2] });
    });
    list.style.borderBottom = '1px solid #b6d4fe'; list.style.borderRadius = '6px'; list.style.marginBottom = '1em';
    box.insertBefore(list, box.firstChild);
    box.querySelectorAll('.cp-reset').forEach(function (r) {
      r.addEventListener('click', function () { setTimeout(function () { checks.forEach(function (c) { c.cb.checked = c.def; }); build(); }, 0); });
    });
    build();
  });
});


// Print: the button prints the current page. While printing, every tab is shown (CSS) and the light theme is used.
document.addEventListener('DOMContentLoaded', function () {
  var btn = document.getElementById('print-btn');
  if (btn) btn.addEventListener('click', function () { window.print(); });
  var root = document.documentElement, saved = null;
  window.addEventListener('beforeprint', function () {
    saved = root.getAttribute('data-theme');
    root.setAttribute('data-theme', 'light');
  });
  window.addEventListener('afterprint', function () {
    if (saved) root.setAttribute('data-theme', saved);
    saved = null;
  });
});
