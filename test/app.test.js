// Offline test of the phone page (jsdom): fake phone.call, presses through button clicks like phone-kit's A.
// Run: NODE_PATH=<folder with jsdom> node app.test.js
const { JSDOM } = require('jsdom');
const fs = require('fs');
const path = require('path');
const dir = path.join(__dirname, '../scripts/phone_kit/apps/outfit-slots');
let pass = 0, fail = 0;
const check = (n, c) => { if (c) pass++; else { fail++; console.log('FAIL ' + n); } };
const tick = () => new Promise((r) => setTimeout(r, 0));

function page(answer) {
  const html = fs.readFileSync(path.join(dir, 'index.html'), 'utf8').replace(/<script src="[^"]*"><\/script>/g, '');
  const dom = new JSDOM(html, { runScripts: 'outside-only' });
  const w = dom.window;
  const calls = [], toasts = [];
  w.phone = { call: (fn, a) => { calls.push([fn, a]); return answer(fn, a); }, close() {} };
  w.sv = { toast: (m, o) => toasts.push([m, o]) };
  w.eval(fs.readFileSync(path.join(dir, 'app.js'), 'utf8'));
  return { w, d: w.document, calls, toasts };
}
const ROWS = ['workout', 'swim', 'bathrobe', 'underwear', 'nightwear'].map((id, i) => ({ id, label: id, wearing: i === 3 }));
const okList = () => Promise.resolve({ ok: true, who: 'Lucia', rows: ROWS });

(async () => {
  // list shows 5 pairs, worn row marked, first button focused
  let p = page((fn) => fn === 'outfit_slots.list' ? okList() : Promise.resolve({ ok: true, msg: 'saved' }));
  await tick(); await tick();
  check('five pairs', p.d.querySelectorAll('.os-pair').length === 5);
  check('wearing now', p.d.querySelector('[data-key="underwear:save"] .os-value').textContent === 'Wearing now');
  check('note names Lucia', p.d.querySelector('.os-note').textContent.includes('Lucia'));
  check('autofocus first', p.d.querySelector('[autofocus]').dataset.key === 'workout:save');

  // one press arms only, second press saves
  p.d.querySelector('[data-key="swim:save"]').click();
  check('first press does not save', p.calls.filter((c) => c[0] === 'outfit_slots.save').length === 0);
  check('armed text', p.d.querySelector('[data-key="swim:save"] .os-value').textContent === 'Press A again to save');
  p.d.querySelector('[data-key="swim:save"]').click();
  await tick(); await tick();
  const s = p.calls.find((c) => c[0] === 'outfit_slots.save');
  check('second press saves swim', s && s[1].id === 'swim');
  check('toast shown', p.toasts.length === 1 && p.toasts[0][0] === 'saved');
  check('list reloaded', p.calls.filter((c) => c[0] === 'outfit_slots.list').length === 2);
  check('focus kept', p.d.querySelector('[autofocus]').dataset.key === 'swim:save');

  // pressing another button moves the arm, no call
  p.d.querySelector('[data-key="workout:save"]').click();
  p.d.querySelector('[data-key="workout:reset"]').click();
  check('arm moved', p.d.querySelector('[data-key="workout:save"] .os-value').textContent === 'Save' &&
    p.d.querySelector('[data-key="workout:reset"] .os-value').textContent === 'Press A again to reset');
  check('still no reset call', !p.calls.find((c) => c[0] === 'outfit_slots.reset'));
  p.d.querySelector('[data-key="workout:reset"]').click();
  await tick(); await tick();
  const r = p.calls.find((c) => c[0] === 'outfit_slots.reset');
  check('reset workout', r && r[1].id === 'workout');

  // arm runs out after 3 s
  p.d.querySelector('[data-key="nightwear:save"]').click();
  await new Promise((res) => setTimeout(res, 3100));
  check('arm timed out', p.d.querySelector('[data-key="nightwear:save"] .os-value').textContent === 'Save');
  p.d.querySelector('[data-key="nightwear:save"]').click();
  check('after timeout one press arms again', !p.calls.find((c) => c[0] === 'outfit_slots.save' && c[1].id === 'nightwear'));

  // refused save shows an error toast
  p = page((fn) => fn === 'outfit_slots.list' ? okList() : Promise.resolve({ ok: false, msg: 'the game did not take the outfit' }));
  await tick(); await tick();
  p.d.querySelector('[data-key="bathrobe:save"]').click(); p.d.querySelector('[data-key="bathrobe:save"]').click();
  await tick(); await tick();
  check('error toast', p.toasts[0] && p.toasts[0][1].type === 'error');

  // not available: message + try again
  p = page(() => Promise.resolve({ ok: false, msg: 'only Lucia and Jason have these outfits', rows: [] }));
  await tick(); await tick();
  check('refusal text', p.d.querySelector('.os-note').textContent.includes('only Lucia'));
  check('try again button', !!p.d.querySelector('[data-key="retry"]'));

  // no script: call rejects
  p = page(() => Promise.reject(new Error('outfit_slots.list: no answer from the game')));
  await tick(); await tick();
  check('no answer text', p.d.querySelector('.os-note').textContent.includes('did not answer'));

  console.log(`${pass} passed, ${fail} failed`);
  process.exit(fail ? 1 : 0);
})();
