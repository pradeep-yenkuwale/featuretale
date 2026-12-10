'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { CallSession } = require('../src/call-session');
const { CallRegistry } = require('../src/call-registry');

function clock(start = 1000) {
  let t = start;
  const now = () => t;
  now.advance = (ms) => { t += ms; };
  return now;
}

test('a new call starts ringing', () => {
  const s = new CallSession({ id: 'c1', caller: 'a', callee: 'b' });
  assert.equal(s.state, 'ringing');
});

test('accept then hangup ends the call and measures duration', () => {
  const now = clock();
  const s = new CallSession({ id: 'c1', caller: 'a', callee: 'b', now });
  s.send('accept');
  now.advance(5000);
  s.send('hangup');
  assert.equal(s.state, 'ended');
  assert.equal(s.durationMs(), 5000);
});

test('timeout while ringing is a missed call', () => {
  const s = new CallSession({ id: 'c1', caller: 'a', callee: 'b' });
  assert.equal(s.send('timeout'), 'missed');
  assert.equal(s.isFinal(), true);
});

test('invalid transitions throw', () => {
  const s = new CallSession({ id: 'c1', caller: 'a', callee: 'b' });
  assert.throws(() => s.send('hangup'), /invalid transition/);
});

test('caller cannot call themselves', () => {
  assert.throws(() => new CallSession({ id: 'c1', caller: 'a', callee: 'a' }), /must differ/);
});

test('registry blocks a second call for a busy user and frees users when the call ends', () => {
  const r = new CallRegistry();
  const s = r.start('a', 'b');
  assert.throws(() => r.start('c', 'b'), /busy/);
  r.send(s.id, 'decline');
  assert.equal(r.activeCallFor('b'), undefined);
  assert.doesNotThrow(() => r.start('c', 'b'));
});
