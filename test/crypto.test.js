'use strict';

const assert = require('node:assert/strict');
const { test } = require('node:test');

const ShoutlinkCrypto = require('../public/crypto');

test('encrypts an URL without exposing the destination and decrypts it', async () => {
  const original = 'https://example.com/private?token=secret#section';
  const envelope = await ShoutlinkCrypto.encryptUrl(original, 'correct horse battery staple');

  assert.match(envelope, /^shoutlink:v1:[A-Za-z0-9_-]+:[A-Za-z0-9_-]+:[A-Za-z0-9_-]+$/);
  assert.equal(envelope.includes('example.com'), false);
  assert.equal(await ShoutlinkCrypto.decryptUrl(envelope, 'correct horse battery staple'), original);
});

test('uses randomized salt and IV for the same URL and passphrase', async () => {
  const first = await ShoutlinkCrypto.encryptUrl('https://example.com/', 'a passphrase');
  const second = await ShoutlinkCrypto.encryptUrl('https://example.com/', 'a passphrase');
  assert.notEqual(first, second);
});

test('rejects the wrong passphrase without exposing plaintext', async () => {
  const envelope = await ShoutlinkCrypto.encryptUrl('https://example.com/', 'right passphrase');
  await assert.rejects(
    ShoutlinkCrypto.decryptUrl(envelope, 'wrong passphrase'),
    /Unable to decrypt/
  );
});

test('rejects tampered authenticated ciphertext', async () => {
  const envelope = await ShoutlinkCrypto.encryptUrl(
    'https://example.com/private', 'correct horse battery staple'
  );
  const last = envelope.slice(-1);
  const tampered = envelope.slice(0, -1) + (last === 'A' ? 'B' : 'A');
  await assert.rejects(
    ShoutlinkCrypto.decryptUrl(tampered, 'correct horse battery staple'),
    /Unable to decrypt/
  );
});

test('rejects malformed envelopes and unsafe URL schemes', async () => {
  await assert.rejects(
    ShoutlinkCrypto.decryptUrl('not-an-envelope', 'passphrase'),
    /not a supported Shoutlink encrypted payload/
  );
  await assert.rejects(
    ShoutlinkCrypto.encryptUrl('javascript:alert(1)', 'passphrase'),
    /Only http:\/\/ and https:\/\//
  );
  await assert.rejects(
    ShoutlinkCrypto.encryptUrl('https://example.com/', 'short'),
    /at least 12 characters/
  );
});
