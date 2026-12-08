import assert from 'node:assert/strict';
import { test } from 'node:test';

import type { IvrCall, SmsMessage, SmsProvider, SmsResult } from '@dijigoo/core';

import { deliverOtpCode } from '../src/services/otp.js';

function fakeSms(opts: { ivrFails?: boolean; noIvr?: boolean; smsFails?: boolean }) {
  const sent: SmsMessage[] = [];
  const calls: IvrCall[] = [];
  const ok = (): SmsResult => ({ providerMessageId: 'x', acceptedAt: new Date() });
  const sms: SmsProvider = {
    name: 'fake',
    async send(m) {
      if (opts.smsFails) throw new Error('sms down');
      sent.push(m);
      return ok();
    },
    ...(opts.noIvr
      ? {}
      : {
          async callWithCode(c: IvrCall) {
            calls.push(c);
            if (opts.ivrFails) throw new Error('Solveline IVR kapali');
            return ok();
          },
        }),
  };
  return { sms, sent, calls };
}

const base = { phone: '+905321110026', code: '123456', body: 'Kod: 123456' };

test('IVR basariliysa SMS gitmez', async () => {
  const f = fakeSms({});
  assert.equal(await deliverOtpCode(f.sms, { ...base, channel: 'ivr' }), 'ivr');
  assert.equal(f.calls.length, 1);
  assert.equal(f.sent.length, 0);
});

test('IVR hata verirse ayni kod SMS ile gider', async () => {
  const f = fakeSms({ ivrFails: true });
  assert.equal(await deliverOtpCode(f.sms, { ...base, channel: 'ivr' }), 'sms');
  assert.equal(f.calls.length, 1);
  assert.equal(f.sent.length, 1);
  assert.equal(f.sent[0]!.body, 'Kod: 123456');
});

test('Saglayici IVR desteklemiyorsa SMS', async () => {
  const f = fakeSms({ noIvr: true });
  assert.equal(await deliverOtpCode(f.sms, { ...base, channel: 'ivr' }), 'sms');
  assert.equal(f.sent.length, 1);
});

test('SMS kanali IVR denemez', async () => {
  const f = fakeSms({});
  assert.equal(await deliverOtpCode(f.sms, { ...base, channel: 'sms' }), 'sms');
  assert.equal(f.calls.length, 0);
});

test('IVR ve SMS ikisi de duserse hata yukari cikar', async () => {
  const f = fakeSms({ ivrFails: true, smsFails: true });
  await assert.rejects(deliverOtpCode(f.sms, { ...base, channel: 'ivr' }), /sms down/);
});
