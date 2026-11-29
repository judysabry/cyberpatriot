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
