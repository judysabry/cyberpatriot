// The "Download the whole site (.zip)" link on the home page points to cyberpatriot-offline.zip,
// which the deploy workflow (.github/workflows/pages.yml) rebuilds on every change.
// In the offline copy itself there is no zip, so explain how to get a newer one instead.
(function () {
  var link = document.getElementById('offline-btn');
  var msg = document.getElementById('offline-msg');
  if (!link || location.protocol !== 'file:') return;
  link.removeAttribute('href');
  link.style.opacity = '.5';
  link.style.cursor = 'default';
  if (msg) msg.textContent = 'You are using the offline copy. To get the newest version, open the website and download the zip again.';
})();
