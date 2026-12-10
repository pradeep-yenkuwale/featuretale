'use strict';

const { CallSession } = require('./call-session');

// In-memory registry of active calls. One active call per user.
class CallRegistry {
  constructor({ now } = {}) {
    this.calls = new Map();
    this.byUser = new Map();
    this.seq = 0;
    this.now = now;
  }

  start(caller, callee) {
    if (this.byUser.has(caller)) throw new Error(`${caller} is already in a call`);
    if (this.byUser.has(callee)) throw new Error(`${callee} is busy`);
    const id = `call-${++this.seq}`;
    const session = new CallSession({ id, caller, callee, now: this.now });
    this.calls.set(id, session);
    this.byUser.set(caller, id);
    this.byUser.set(callee, id);
    return session;
  }

  send(id, event) {
    const session = this.calls.get(id);
    if (!session) throw new Error(`unknown call ${id}`);
    const state = session.send(event);
    if (session.isFinal()) {
      this.byUser.delete(session.caller);
      this.byUser.delete(session.callee);
    }
    return state;
  }

  activeCallFor(user) {
    const id = this.byUser.get(user);
    return id ? this.calls.get(id) : undefined;
  }
}

module.exports = { CallRegistry };
