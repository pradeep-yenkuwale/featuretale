'use strict';

// A one-to-one call session state machine.
// ringing -> connected -> ended
// ringing -> missed | declined | failed
const TRANSITIONS = {
  ringing: { accept: 'connected', decline: 'declined', timeout: 'missed', error: 'failed' },
  connected: { hangup: 'ended', error: 'failed' },
  ended: {},
  missed: {},
  declined: {},
  failed: {},
};

class CallSession {
  constructor({ id, caller, callee, now = () => Date.now() }) {
    if (!id || !caller || !callee) throw new Error('id, caller and callee are required');
    if (caller === callee) throw new Error('caller and callee must differ');
    this.id = id;
    this.caller = caller;
    this.callee = callee;
    this.state = 'ringing';
    this.now = now;
    this.history = [{ state: 'ringing', at: now() }];
  }

  send(event) {
    const next = TRANSITIONS[this.state][event];
    if (!next) {
      throw new Error(`invalid transition: ${this.state} --${event}-->`);
    }
    this.state = next;
    this.history.push({ state: next, at: this.now() });
    return next;
  }

  isFinal() {
    return Object.keys(TRANSITIONS[this.state]).length === 0;
  }

  durationMs() {
    const connected = this.history.find((h) => h.state === 'connected');
    const ended = this.history.find((h) => h.state === 'ended');
    if (!connected || !ended) return 0;
    return ended.at - connected.at;
  }
}

module.exports = { CallSession, TRANSITIONS };
