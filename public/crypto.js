(function (root, factory) {
  var api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  if (root) root.ShoutlinkCrypto = api;
}(typeof window !== 'undefined' ? window : null, function () {
  'use strict';

  var PREFIX = 'shoutlink:v1';
  var ITERATIONS = 250000;

  function cryptoApi() {
    if (typeof crypto === 'undefined' || !crypto.subtle) {
      throw new Error('Web Crypto is unavailable. Use HTTPS or localhost.');
    }
    return crypto;
  }

  function bytesToBase64Url(bytes) {
    var binary = '';
    for (var i = 0; i < bytes.length; i += 1) {
      binary += String.fromCharCode(bytes[i]);
    }
    return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  }

  function base64UrlToBytes(value) {
    var padded = value.replace(/-/g, '+').replace(/_/g, '/');
    while (padded.length % 4) padded += '=';
    var binary = atob(padded);
    var bytes = new Uint8Array(binary.length);
    for (var i = 0; i < binary.length; i += 1) bytes[i] = binary.charCodeAt(i);
    return bytes;
  }

  function parseUrl(value) {
    var url;
    try {
      url = new URL(value);
    } catch (_error) {
      throw new Error('Enter a complete http:// or https:// URL.');
    }
    if (url.protocol !== 'http:' && url.protocol !== 'https:') {
      throw new Error('Only http:// and https:// links are supported.');
    }
    return url.href;
  }

  async function deriveKey(passphrase, salt, usage) {
    if (!passphrase || passphrase.length < 12) {
      throw new Error('Use a passphrase of at least 12 characters.');
    }
    var webCrypto = cryptoApi();
    var material = await webCrypto.subtle.importKey(
      'raw', new TextEncoder().encode(passphrase), 'PBKDF2', false, ['deriveKey']
    );
    return webCrypto.subtle.deriveKey({
      name: 'PBKDF2', salt: salt, iterations: ITERATIONS, hash: 'SHA-256'
    }, material, { name: 'AES-GCM', length: 256 }, false, usage);
  }

  async function encryptUrl(value, passphrase) {
    var webCrypto = cryptoApi();
    var normalized = parseUrl(value);
    var salt = webCrypto.getRandomValues(new Uint8Array(16));
    var iv = webCrypto.getRandomValues(new Uint8Array(12));
    var key = await deriveKey(passphrase, salt, ['encrypt']);
    var ciphertext = await webCrypto.subtle.encrypt(
      { name: 'AES-GCM', iv: iv }, key, new TextEncoder().encode(normalized)
    );
    return [PREFIX, bytesToBase64Url(salt), bytesToBase64Url(iv),
      bytesToBase64Url(new Uint8Array(ciphertext))].join(':');
  }

  async function decryptUrl(envelope, passphrase) {
    var parts = String(envelope).split(':');
    if (parts.length !== 5 || parts[0] !== 'shoutlink' || parts[1] !== 'v1') {
      throw new Error('This is not a supported Shoutlink encrypted payload.');
    }
    try {
      var salt = base64UrlToBytes(parts[2]);
      var iv = base64UrlToBytes(parts[3]);
      var ciphertext = base64UrlToBytes(parts[4]);
      if (salt.length !== 16 || iv.length !== 12 || ciphertext.length < 17) {
        throw new Error('Malformed encrypted payload.');
      }
      var key = await deriveKey(passphrase, salt, ['decrypt']);
      var plaintext = await cryptoApi().subtle.decrypt(
        { name: 'AES-GCM', iv: iv }, key, ciphertext
      );
      return parseUrl(new TextDecoder().decode(plaintext));
    } catch (error) {
      if (error.message && (error.message.indexOf('payload') >= 0 ||
          error.message.indexOf('http') >= 0)) throw error;
      throw new Error('Unable to decrypt. Check the passphrase and try again.');
    }
  }

  return { encryptUrl: encryptUrl, decryptUrl: decryptUrl, parseUrl: parseUrl };
}));
