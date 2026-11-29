// Decoder tool for the Encryption & Encoding Guide.
// Paste text (and a key if you have one); it tries every method from the guide
// that fits and ranks the results by how much they look like English.
(function () {
  'use strict';

  // ---------- helpers ----------
  var A = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  var FREQ = [8.17, 1.49, 2.78, 4.25, 12.70, 2.23, 2.02, 6.09, 6.97, 0.15, 0.77, 4.03, 2.41,
    6.75, 7.51, 1.93, 0.10, 5.99, 6.33, 9.06, 2.76, 0.98, 2.36, 0.15, 1.97, 0.07];
  var LNF = FREQ.map(function (f) { return Math.log(f / 100); });
  var WORDS = ('the and for are but not you all any can her was one our out has him his how new now old see two way who its let put say she too use ' +
    'that with have this will your from they know want been good much some time very when come here just like long make many more only over such take ' +
    'than them well were what there their would about which could other these first after where those being every under while again never right still ' +
    'think through should because between people little thing great place world hello secret password flag key message attack dawn cyber patriot ' +
    'security system systems update follow best practice practices next generation warrior answer file files user users admin hidden find meet night ' +
    'today tomorrow code cipher text decode encrypted running hill animal moved download downloads documents desktop picture pictures discovered ' +
    'regularly computer network server windows linux login access account team round score point points found look check open run hide safe ' +
    'help work home day year back down off also into most made said each tell does set three want air play end why ask went men read need land ' +
    'different move try kind hand picture change spell animal house page letter mother father found study learn should america world high ' +
    'every near add food between own below country plant last school keep tree never start city earth eye light thought head under story saw ' +
    'left few while along might close something seem hard both paper together got group often run important until children side feet car mile ' +
    'walk white sea began grow took river four carry state once book hear stop without second later miss idea enough eat face watch far real ' +
    'almost let above girl sometimes mountain cut young talk soon list song being leave family it\'s quick brown fox jumps lazy dog welcome flag').toUpperCase().split(' ');
  var SHORT = { A: 1, I: 1, OF: 1, TO: 1, IN: 1, IS: 1, IT: 1, ON: 1, BE: 1, AS: 1, AT: 1, BY: 1, OR: 1, AN: 1, WE: 1, DO: 1, IF: 1, ME: 1, MY: 1, UP: 1, NO: 1, SO: 1, GO: 1, HE: 1, US: 1, AM: 1 };
  var DICT = {};
  WORDS.forEach(function (w) { w = w.replace(/[^A-Z]/g, ''); if (w.length >= 3) DICT[w] = 1; });
  var DWORDS = Object.keys(DICT).sort(function (a, b) { return b.length - a.length; });

  function mod(n, m) { return ((n % m) + m) % m; }
  function gcd(a, b) { return b ? gcd(b, a % b) : Math.abs(a); }
  function modInv(a, m) { a = mod(a, m); for (var x = 1; x < m; x++) if ((a * x) % m === 1) return x; return -1; }
  function lettersOnly(s) { return s.toUpperCase().replace(/[^A-Z]/g, ''); }

  function bytesToText(bytes) {
    try { return new TextDecoder('utf-8', { fatal: false }).decode(new Uint8Array(bytes)); }
    catch (e) { return bytes.map(function (b) { return String.fromCharCode(b); }).join(''); }
  }
  function printableRatio(s) {
    if (!s.length) return 0;
    var ok = 0;
    for (var i = 0; i < s.length; i++) {
      var c = s.charCodeAt(i);
      if ((c >= 32 && c <= 126) || c === 9 || c === 10 || c === 13 || (c >= 160 && c !== 0xFFFD)) ok++;
    }
    return ok / s.length;
  }

  // How much does this look like English? Roughly 0 (noise) to 100 (clear English).
  function englishScore(s) {
    if (!s) return -100;
    var pr = printableRatio(s);
    var L = lettersOnly(s);
    if (!L.length) return pr * 10 - 30;
    var ln = 0, i;
    for (i = 0; i < L.length; i++) ln += LNF[L.charCodeAt(i) - 65];
    var mono = Math.max(0, Math.min(1, (ln / L.length + 3.75) / 0.85)); // ~0 random, ~1 English
    // fraction of letters covered by known words (works with or without spaces)
    var mark = new Uint8Array(L.length);
    DWORDS.forEach(function (w) {
      var p = L.indexOf(w);
      while (p !== -1) { for (var k = 0; k < w.length; k++) mark[p + k] = 1; p = L.indexOf(w, p + 1); }
    });
    var cov = 0; for (i = 0; i < mark.length; i++) cov += mark[i];
    cov /= L.length;
    // fraction of space-separated words that are real words
    var toks = s.toUpperCase().split(/[^A-Z']+/).filter(Boolean), tok = 0;
    if (toks.length > 1) {
      var hit = toks.filter(function (t) { t = t.replace(/'/g, ''); return DICT[t] || SHORT[t]; }).length;
      tok = hit / toks.length;
    }
    var letterShare = L.length / s.replace(/\s/g, '').length || 0;
    var score = 45 * cov + 20 * tok + 35 * mono;
    score -= (1 - pr) * 120;
    score -= (1 - letterShare) * 25;
    if (L.length < 4) score *= 0.6;
    return score;
  }

  function chi2(letters) {
    var cnt = new Array(26).fill(0), n = letters.length;
    for (var i = 0; i < n; i++) cnt[letters.charCodeAt(i) - 65]++;
    var x = 0;
    for (i = 0; i < 26; i++) { var e = FREQ[i] / 100 * n; x += (cnt[i] - e) * (cnt[i] - e) / e; }
    return x;
  }

  // ---------- encodings (no key) ----------
  function fromHex(s) {
    var t = s.replace(/0x|\\x|[\s,:]/gi, '');
    if (t.length < 2 || t.length % 2 || !/^[0-9a-f]+$/i.test(t)) return null;
    var b = [];
    for (var i = 0; i < t.length; i += 2) b.push(parseInt(t.substr(i, 2), 16));
    return bytesToText(b);
  }
  function fromBase64(s) {
    var t = s.replace(/\s+/g, '');
    if (t.length < 4 || !/^[A-Za-z0-9+/_-]+={0,2}$/.test(t) || t.replace(/=+$/, '').length % 4 === 1) return null;
    t = t.replace(/-/g, '+').replace(/_/g, '/').replace(/=+$/, '');
    while (t.length % 4) t += '=';
    try {
      var bin = atob(t), b = [];
      for (var i = 0; i < bin.length; i++) b.push(bin.charCodeAt(i));
      return bytesToText(b);
    } catch (e) { return null; }
  }
  function fromBase32(s) {
    var t = s.replace(/\s+/g, '').toUpperCase();
    if (t.length < 8 || !/^[A-Z2-7]+=*$/.test(t)) return null;
    t = t.replace(/=+$/, '');
    var al = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567', bits = 0, val = 0, b = [];
    for (var i = 0; i < t.length; i++) {
      val = (val << 5) | al.indexOf(t[i]); bits += 5;
      if (bits >= 8) { b.push((val >>> (bits - 8)) & 255); bits -= 8; }
    }
    return bytesToText(b);
  }
  function fromBinary(s) {
    var t = s.replace(/[\s,]+/g, '');
    if (t.length < 8 || t.length % 8 || !/^[01]+$/.test(t)) return null;
    var b = [];
    for (var i = 0; i < t.length; i += 8) b.push(parseInt(t.substr(i, 8), 2));
    return bytesToText(b);
  }
  function fromDecimal(s) {
    var t = s.trim();
    if (!/^\d{1,3}([\s,;]+\d{1,3})+$/.test(t)) return null;
    var nums = t.split(/[\s,;]+/).map(Number);
    if (nums.some(function (n) { return n > 255; })) return null;
    return bytesToText(nums);
  }
  function fromURL(s) {
    if (!/%[0-9a-f]{2}/i.test(s)) return null;
    try { return decodeURIComponent(s); }
    catch (e) { return s.replace(/%([0-9a-f]{2})/gi, function (m, h) { return String.fromCharCode(parseInt(h, 16)); }); }
  }
  var MORSE = {
    '.-': 'A', '-...': 'B', '-.-.': 'C', '-..': 'D', '.': 'E', '..-.': 'F', '--.': 'G', '....': 'H', '..': 'I', '.---': 'J',
    '-.-': 'K', '.-..': 'L', '--': 'M', '-.': 'N', '---': 'O', '.--.': 'P', '--.-': 'Q', '.-.': 'R', '...': 'S', '-': 'T',
    '..-': 'U', '...-': 'V', '.--': 'W', '-..-': 'X', '-.--': 'Y', '--..': 'Z', '-----': '0', '.----': '1', '..---': '2',
    '...--': '3', '....-': '4', '.....': '5', '-....': '6', '--...': '7', '---..': '8', '----.': '9', '.-.-.-': '.',
    '--..--': ',', '..--..': '?', '-.-.--': '!', '-..-.': '/', '-.--.': '(', '-.--.-': ')', '---...': ':', '-...-': '=', '.-.-.': '+', '-....-': '-', '.--.-.': '@'
  };
  function fromMorse(s) {
    var t = s.trim().replace(/[_−–—]/g, '-').replace(/[·•]/g, '.');
    if (!/^[.\-\s/|]+$/.test(t) || !/[.-]/.test(t)) return null;
    return t.split(/\s*[/|]\s*|\s{2,}|\n/).map(function (w) {
      return w.split(/\s+/).filter(Boolean).map(function (c) { return MORSE[c] || '?'; }).join('');
    }).join(' ').trim();
  }

  var ENCODINGS = [
    { name: 'Hex', fn: fromHex, how: 'CyberChef "From Hex"' },
    { name: 'Base64', fn: fromBase64, how: 'CyberChef "From Base64"' },
    { name: 'Base32', fn: fromBase32, how: 'CyberChef "From Base32"' },
    { name: 'Binary', fn: fromBinary, how: 'CyberChef "From Binary"' },
    { name: 'Decimal', fn: fromDecimal, how: 'CyberChef "From Decimal"' },
    { name: 'URL', fn: fromURL, how: 'CyberChef "URL Decode"' },
    { name: 'Morse', fn: fromMorse, how: 'CyberChef "From Morse Code"' }
  ];

  // ---------- classical ciphers ----------
  function mapLetters(s, f) {
    return s.replace(/[A-Za-z]/g, function (ch) {
      var up = ch <= 'Z', x = ch.toUpperCase().charCodeAt(0) - 65, y = f(x);
      var out = String.fromCharCode(65 + y);
      return up ? out : out.toLowerCase();
    });
  }
  function caesar(s, shift) { return mapLetters(s, function (x) { return mod(x - shift, 26); }); }
  function atbash(s) { return mapLetters(s, function (x) { return 25 - x; }); }
  function affine(s, a, b) { var ai = modInv(a, 26); return mapLetters(s, function (x) { return mod(ai * (x - b), 26); }); }
  function vigenere(s, key) {
    var k = lettersOnly(key); if (!k) return null;
    var j = 0;
    return s.replace(/[A-Za-z]/g, function (ch) {
      var up = ch <= 'Z', x = ch.toUpperCase().charCodeAt(0) - 65;
      var out = String.fromCharCode(65 + mod(x - (k.charCodeAt(j++ % k.length) - 65), 26));
      return up ? out : out.toLowerCase();
    });
  }
  function grid5(key) {
    var g = '', seq = lettersOnly(key).replace(/J/g, 'I') + 'ABCDEFGHIKLMNOPQRSTUVWXYZ';
    for (var i = 0; i < seq.length; i++) if (g.indexOf(seq[i]) === -1) g += seq[i];
    return g;
  }
  function playfair(s, key) {
    var g = grid5(key), t = lettersOnly(s).replace(/J/g, 'I');
    if (t.length < 2 || t.length % 2) return null;
    var out = '';
    for (var i = 0; i < t.length; i += 2) {
      var p = g.indexOf(t[i]), q = g.indexOf(t[i + 1]);
      var r1 = Math.floor(p / 5), c1 = p % 5, r2 = Math.floor(q / 5), c2 = q % 5;
      if (r1 === r2) out += g[r1 * 5 + mod(c1 - 1, 5)] + g[r2 * 5 + mod(c2 - 1, 5)];
      else if (c1 === c2) out += g[mod(r1 - 1, 5) * 5 + c1] + g[mod(r2 - 1, 5) * 5 + c2];
      else out += g[r1 * 5 + c2] + g[r2 * 5 + c1];
    }
    return out;
  }
  function playfairClean(p) {
    var r = p.replace(/(.)X(?=\1)/g, function (m, a, off) { return off % 2 === 0 ? a : m; });
    return r.replace(/X$/, '');
  }
  function bifid(s, key) {
    var g = grid5(key), t = lettersOnly(s).replace(/J/g, 'I'), n = t.length;
    if (n < 2) return null;
    var seq = [];
    for (var i = 0; i < n; i++) { var p = g.indexOf(t[i]); seq.push(Math.floor(p / 5), p % 5); }
    var plain = '';
    for (i = 0; i < n; i++) plain += g[seq[i] * 5 + seq[n + i]];
    var j = 0; // put spaces/punctuation back where they were
    return s.replace(/[A-Za-z]/g, function (ch) { var c = plain[j++]; return ch <= 'Z' ? c : c.toLowerCase(); });
  }
  function railFence(s, rails) {
    var n = s.length; if (rails < 2 || rails >= n) return null;
    var pat = [], r = 0, d = 1, i;
    for (i = 0; i < n; i++) { pat.push(r); if (r === 0) d = 1; else if (r === rails - 1) d = -1; r += d; }
    var counts = new Array(rails).fill(0); pat.forEach(function (x) { counts[x]++; });
    var rows = [], pos = 0;
    for (i = 0; i < rails; i++) { rows.push(s.substr(pos, counts[i]).split('')); pos += counts[i]; }
    return pat.map(function (x) { return rows[x].shift(); }).join('');
  }
  function vigenereGuessKeys(s) {
    var L = lettersOnly(s), keys = [];
    for (var len = 2; len <= 12 && L.length / len >= 3; len++) {
      var key = '';
      for (var c = 0; c < len; c++) {
        var col = ''; for (var i = c; i < L.length; i += len) col += L[i];
        var best = 0, bx = Infinity;
        for (var sh = 0; sh < 26; sh++) { var x = chi2(caesar(col, sh)); if (x < bx) { bx = x; best = sh; } }
        key += A[best];
      }
      // polish each key letter against the whole text (fixes near-misses like SECREX → SECRET)
      // each round, apply the one letter change that helps most
      if (s.length <= 600) {
        var curS = englishScore(vigenere(s, key));
        for (var step = 0; step < 3; step++) {
          var bestK = key, bestS = curS;
          for (c = 0; c < len; c++) for (sh = 0; sh < 26; sh++) {
            if (A[sh] === key[c]) continue;
            var tryK = key.substr(0, c) + A[sh] + key.substr(c + 1), sc = englishScore(vigenere(s, tryK));
            if (sc > bestS) { bestS = sc; bestK = tryK; }
          }
          if (bestK === key) break;
          key = bestK; curS = bestS;
        }
      }
      for (var p = 1; p < len; p++) if (len % p === 0 && key === key.substr(0, p).repeat(len / p)) { key = key.substr(0, p); break; }
      if (key.length > 1 && keys.indexOf(key) === -1) keys.push(key);
    }
    return keys;
  }

  // ---------- parse the optional key ----------
  function parseKey(k) {
    k = (k || '').trim();
    var info = { raw: k, nums: [], word: '' };
    if (!k) return info;
    info.nums = (k.match(/-?\d+/g) || []).map(Number);
    info.word = lettersOnly(k.replace(/\b[ab]\s*=/gi, ''));
    return info;
  }

  // ---------- run everything ----------
  function ciphersOn(text, key, chainName, chainHow, push) {
    if (!/[A-Za-z]/.test(text)) return;
    var pre = chainName ? chainName + ' → ' : '', preHow = chainHow ? chainHow + ', then ' : '';
    function add(name, settings, out, how, bonus) {
      if (out == null || out === text) return;
      push({ method: pre + name, settings: settings, out: out, how: preHow + how, bonus: bonus || 0 });
    }
    var i, a, b;
    for (i = 1; i < 26; i++) {
      add(i === 13 ? 'ROT13' : 'Caesar', i === 13 ? '' : 'shift ' + i, caesar(text, i),
        i === 13 ? 'CyberChef "ROT13"' : 'CyberChef "ROT13" with amount ' + (26 - i) + ' (or dcode Caesar, shift ' + i + ')');
    }
    add('Atbash', '', atbash(text), 'CyberChef "Atbash Cipher"');
    for (a = 3; a < 26; a += 2) {
      if (gcd(a, 26) !== 1) continue;
      for (b = 0; b < 26; b++) add('Affine', 'a=' + a + ', b=' + b, affine(text, a, b), 'CyberChef "Affine Cipher Decode", a=' + a + ', b=' + b);
    }
    var maxR = Math.min(10, text.length - 1);
    for (i = 2; i <= maxR; i++) add('Rail Fence', i + ' rails', railFence(text, i), 'CyberChef "Rail Fence Cipher Decode", Key = ' + i);
    vigenereGuessKeys(text).forEach(function (k) {
      add('Vigenère (key guessed)', 'key ' + k, vigenere(text, k), 'CyberChef "Vigenère Decode", key ' + k + ' (or dcode Vigenère auto-solve)', -4 - 2.5 * k.length);
    });

    // With the key the user gave
    if (key.nums.length >= 2) {
      a = key.nums[0]; b = key.nums[1];
      if (gcd(a, 26) === 1) add('Affine', 'a=' + a + ', b=' + b + ' (your key)', affine(text, a, b), 'CyberChef "Affine Cipher Decode", a=' + a + ', b=' + b, 8);
    }
    if (key.nums.length === 1) {
      var n = key.nums[0];
      if (mod(n, 26)) add('Caesar', 'shift ' + n + ' (your key)', caesar(text, n), 'CyberChef "ROT13" with amount ' + mod(-n, 26), 8);
      if (n >= 2) add('Rail Fence', n + ' rails (your key)', railFence(text, n), 'CyberChef "Rail Fence Cipher Decode", Key = ' + n, 8);
    }
    if (key.word) {
      var kw = key.word;
      add('Vigenère', 'key ' + kw + ' (your key)', vigenere(text, kw), 'CyberChef "Vigenère Decode", key ' + kw, 8);
      var pf = playfair(text, kw);
      if (pf) {
        var clean = playfairClean(pf);
        add('Playfair', 'keyword ' + kw + ' (your key)' + (clean !== pf ? ' · raw: ' + pf : ''), clean,
          'dcode Playfair (CyberChef has none), grid from ' + kw + ', standard settings', 8);
      }
      add('Bifid', 'keyword ' + kw + ' (your key)', bifid(text, kw), 'CyberChef "Bifid Cipher Decode", keyword ' + kw, 8);
    }
  }

  function solve(input, keyStr) {
    var text = input.replace(/^\s+|\s+$/g, '');
    var key = parseKey(keyStr), results = [], seen = {};
    if (!text) return { results: [], notes: [] };
    function push(r) {
      r.score = englishScore(r.out) + (r.bonus || 0);
      var id = r.out.trim();
      if (!id) return;
      if (seen[id] && seen[id].score >= r.score) return;
      if (seen[id]) results.splice(results.indexOf(seen[id]), 1);
      seen[id] = r; results.push(r);
    }
    // Encodings, stacked up to 4 deep (e.g. Base64 of Hex)
    var layers = [{ text: text, name: '', how: '' }];
    function decodeLayer(t, name, how, depth) {
      ENCODINGS.forEach(function (e) {
        var out = e.fn(t);
        if (out == null || !out.trim() || out === t || printableRatio(out) < 0.9) return;
        var nm = name ? name + ' → ' + e.name : e.name, hw = how ? how + ', then ' + e.how : e.how;
        // a clean decode to readable text is strong evidence on its own
        var bonus = printableRatio(out) === 1 ? 30 : 12;
        if (e.name === 'Decimal') bonus += 1; // "72 73" is also valid Hex; the guide reads it as Decimal
        push({ method: nm, settings: '', out: out, how: hw, bonus: bonus });
        layers.push({ text: out, name: nm, how: hw });
        if (depth < 4) decodeLayer(out, nm, hw, depth + 1);
      });
    }
    decodeLayer(text, '', '', 1);
    layers.slice(0, 6).forEach(function (l) { ciphersOn(l.text, key, l.name, l.how, push); });
    results.sort(function (x, y) { return y.score - x.score; });

    var notes = [], hex = text.replace(/\s/g, '');
    var hashes = { 32: 'MD5', 40: 'SHA-1 or RIPEMD-160', 64: 'SHA-256', 128: 'SHA-512' };
    if (/^[0-9a-f]+$/i.test(hex) && hashes[hex.length] && !(results[0] && results[0].score > 45)) {
      notes.push('This is ' + hex.length + ' hex characters, which is the length of a <b>' + hashes[hex.length] +
        '</b> hash. Hashes are one-way: you can\'t decode them, you compute them (see Part 4).');
    }
    if (key.raw && !key.word && !key.nums.length) notes.push('The key has no letters or numbers, so it was ignored.');
    if (key.word && !playfair(text, key.word) && /[A-Za-z]/.test(text)) notes.push('Playfair was skipped: it needs an even number of letters.');
    if (!key.word && !(results[0] && results[0].score >= 55)) notes.push('Playfair and Bifid need a keyword. Type it in the Key box to try them.');
    return { results: results, notes: notes };
  }

  if (typeof module !== 'undefined' && module.exports) {
    module.exports = { solve: solve, englishScore: englishScore, playfair: playfair, bifid: bifid, railFence: railFence, vigenere: vigenere, affine: affine, grid5: grid5 };
  }
  if (typeof document === 'undefined') return;

  // ---------- UI ----------
  function esc(s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;'); }
  function conf(score) {
    if (score >= 55) return ['Likely', 'dc-hi'];
    if (score >= 35) return ['Maybe', 'dc-mid'];
    return ['Unlikely', 'dc-lo'];
  }
  function copyText(t, btn) {
    function done() { btn.textContent = 'Copied'; btn.classList.add('ok'); setTimeout(function () { btn.textContent = 'Copy'; btn.classList.remove('ok'); }, 1200); }
    if (navigator.clipboard && window.isSecureContext) navigator.clipboard.writeText(t).then(done);
    else { var ta = document.createElement('textarea'); ta.value = t; document.body.appendChild(ta); ta.select(); document.execCommand('copy'); ta.remove(); done(); }
  }

  function init() {
    var root = document.getElementById('decoder-tool');
    if (!root) return;
    root.className = 'dc';
    root.innerHTML =
      '<label class="dc-label" for="dc-in">Encrypted or encoded text</label>' +
      '<textarea id="dc-in" class="dc-in" rows="4" spellcheck="false" placeholder="e.g. SEVMTE8gV09STEQ=  or  KHOOR ZRUOG"></textarea>' +
      '<div class="dc-row">' +
      '<label class="dc-label" for="dc-key">Key <span class="dc-opt">(optional)</span></label>' +
      '<input id="dc-key" class="dc-key" type="text" spellcheck="false" autocomplete="off" placeholder="keyword · one number (shift or rails) · a,b for Affine">' +
      '<button type="button" class="ph-btn dc-go">Decode</button>' +
      '<button type="button" class="ph-btn dc-clear">Clear</button>' +
      '</div>' +
      '<div class="dc-tried">Tries: Hex, Base64, Base32, Binary, Decimal, URL, Morse (stacked up to 4 deep), Caesar (all 25 shifts), ROT13, Atbash, Affine (all a/b), Rail Fence (2–10 rails), Vigenère (guesses the key)' +
      '. With a key: Vigenère, Playfair, Bifid, Affine, Caesar shift, Rail Fence. Not tried: substitution (use dcode Substitution) and AES (use CyberChef "AES Decrypt").</div>' +
      '<div class="dc-out" aria-live="polite"></div>';
    var inp = root.querySelector('.dc-in'), key = root.querySelector('.dc-key'), out = root.querySelector('.dc-out');
    var showAll = false, timer = null;

    function card(r, best) {
      var c = conf(r.score);
      return '<div class="dc-res' + (best ? ' dc-best' : '') + '">' +
        '<div class="dc-head">' + (best ? '<span class="dc-tag">Best guess</span>' : '') +
        '<span class="dc-method">' + esc(r.method) + '</span>' +
        (r.settings ? '<span class="dc-set">' + esc(r.settings) + '</span>' : '') +
        '<span class="dc-conf ' + c[1] + '">' + c[0] + '</span>' +
        '<button type="button" class="cp dc-copy">Copy</button></div>' +
        '<div class="dc-text">' + esc(r.out) + '</div>' +
        '<div class="dc-how">Do it yourself: ' + esc(r.how) + '</div></div>';
    }

    function run() {
      var res = solve(inp.value, key.value);
      if (!inp.value.trim()) { out.innerHTML = ''; return; }
      var list = res.results, html = '';
      res.notes.forEach(function (n) { html += '<div class="dc-note">' + n + '</div>'; });
      if (!list.length) html += '<div class="dc-note">Nothing matched. Try the <a href="https://www.dcode.fr/cipher-identifier" target="_blank" rel="noopener">dcode Cipher Identifier</a>.</div>';
      else {
        if (list[0].score < 35) html += '<div class="dc-note">No result reads clearly as English. Check the key, or try the <a href="https://www.dcode.fr/cipher-identifier" target="_blank" rel="noopener">dcode Cipher Identifier</a>.</div>';
        var n = showAll ? list.length : Math.min(10, list.length);
        for (var i = 0; i < n; i++) html += card(list[i], i === 0 && list[0].score >= 35);
        if (list.length > 10) html += '<button type="button" class="ph-btn dc-more">' + (showAll ? 'Show top 10 only' : 'Show all ' + list.length + ' results') + '</button>';
      }
      out.innerHTML = html;
      out.querySelectorAll('.dc-copy').forEach(function (b, i) { b.addEventListener('click', function () { copyText(list[i].out, b); }); });
      var more = out.querySelector('.dc-more');
      if (more) more.addEventListener('click', function () { showAll = !showAll; run(); });
    }
    function later() { clearTimeout(timer); showAll = false; timer = setTimeout(run, 250); }
    inp.addEventListener('input', later);
    key.addEventListener('input', later);
    root.querySelector('.dc-go').addEventListener('click', run);
    root.querySelector('.dc-clear').addEventListener('click', function () { inp.value = ''; key.value = ''; out.innerHTML = ''; inp.focus(); });
    key.addEventListener('keydown', function (e) { if (e.key === 'Enter') run(); });
    inp.addEventListener('keydown', function (e) { if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) run(); });
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init); else init();
})();
