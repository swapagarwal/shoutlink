(function () {
  'use strict';

  var createForm = document.querySelector('[data-create-form]');
  var openForm = document.querySelector('[data-open-form]');
  var result = document.querySelector('[data-result]');

  function show(message, isError) {
    result.textContent = message;
    result.className = isError ? 'result error' : 'result';
  }

  async function responseText(response) {
    var body = await response.text();
    if (!response.ok) throw new Error(body || 'The request failed.');
    return body;
  }

  createForm.addEventListener('submit', async function (event) {
    event.preventDefault();
    var url = createForm.elements.url.value;
    var passphrase = createForm.elements.passphrase.value;
    try {
      show('Creating encrypted link…');
      var encrypted = await ShoutlinkCrypto.encryptUrl(url, passphrase);
      var body = new URLSearchParams({ url: encrypted, encrypted: 'true' });
      var id = await responseText(await fetch('/api/create', {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: body.toString()
      }));
      createForm.elements.passphrase.value = '';
      var shareUrl = location.origin + '/#' + encodeURIComponent(id);
      show('Created ' + shareUrl + '. Share the passphrase separately.');
      openForm.elements.id.value = id;
      history.replaceState(null, '', '#' + encodeURIComponent(id));
    } catch (error) {
      show(error.message || 'Unable to create the link.', true);
    }
  });

  openForm.addEventListener('submit', async function (event) {
    event.preventDefault();
    var id = openForm.elements.id.value.trim();
    var passphrase = openForm.elements.passphrase.value;
    if (!id) return show('Enter a Shoutlink ID.', true);
    try {
      show('Decrypting in this browser…');
      var response = await fetch('/api/view/' + encodeURIComponent(id));
      var stored = await responseText(response);
      if (response.headers.get('X-Shoutlink-Encrypted') !== '1') {
        throw new Error('This link was not created with client-side encryption.');
      }
      var url = await ShoutlinkCrypto.decryptUrl(stored, passphrase);
      openForm.elements.passphrase.value = '';
      show('Decrypted. Opening ' + url);
      location.assign(url);
    } catch (error) {
      show(error.message || 'Unable to open the link.', true);
    }
  });

  if (location.hash.length > 1) {
    openForm.elements.id.value = decodeURIComponent(location.hash.slice(1));
  }
}());
