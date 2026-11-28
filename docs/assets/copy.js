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
