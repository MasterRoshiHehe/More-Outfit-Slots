// Outfit Slots: save what the character wears into the wardrobe's Workout Wear, Swimwear, Bathrobe, Underwear or
// Nightwear row, or give a row the game's outfit back. scripts\outfit_slots.luau does the work (phone.call).
// Each change needs two presses of A on the same button, so one press never replaces an outfit.
(function () {
  'use strict';
  const screen = document.getElementById('screen');
  const ARM_MS = 3000;
  let armed = null; // {key, timer}: the button waiting for its second press
  let busy = false;

  function el(tag, attrs, ...kids) {
    const e = document.createElement(tag);
    for (const [k, v] of Object.entries(attrs || {})) {
      if (v === undefined || v === null || v === false) continue;
      if (k === 'class') e.className = v;
      else if (k === 'text') e.textContent = v;
      else if (k.startsWith('on')) e.addEventListener(k.slice(2), v);
      else e.setAttribute(k, v === true ? '' : v);
    }
    for (const kid of kids) if (kid) e.append(kid);
    return e;
  }

  const toast = (msg, bad) => { if (window.sv && msg) sv.toast(msg, bad ? { type: 'error' } : {}); };

  function disarm() {
    if (!armed) return;
    clearTimeout(armed.timer);
    const b = screen.querySelector(`[data-key="${armed.key}"]`);
    if (b) { b.classList.remove('os-armed'); b.querySelector('.os-value').textContent = b.dataset.idle; }
    armed = null;
  }

  async function act(fn, id, key) {
    if (busy) return;
    if (!armed || armed.key !== key) {
      disarm();
      const b = screen.querySelector(`[data-key="${key}"]`);
      b.classList.add('os-armed');
      b.querySelector('.os-value').textContent = fn === 'save' ? 'Press A again to save' : 'Press A again to reset';
      armed = { key, timer: setTimeout(disarm, ARM_MS) };
      return;
    }
    disarm();
    busy = true;
    try {
      const got = await phone.call('outfit_slots.' + fn, { id });
      toast(got && got.msg, !(got && got.ok));
    } catch (e) {
      toast('No answer from Outfit Slots (' + (e.message || e) + ')', true);
    } finally {
      busy = false;
      load(key);
    }
  }

  function fail(text) {
    screen.replaceChildren(
      el('header', { class: 'sv-header' }, el('h1', { class: 'sv-h2', text: 'Outfit Slots' })),
      el('p', { class: 'os-note', text: text }),
      el('button', { class: 'os-row', autofocus: true, 'data-key': 'retry', onclick: () => load() },
        el('span', { class: 'os-name', text: 'Try again' }), el('span', { class: 'os-value' })));
  }

  function button(key, label, idle, onclick) {
    return el('button', { class: 'os-row', 'data-key': key, 'data-idle': idle, onclick },
      el('span', { class: 'os-name', text: label }), el('span', { class: 'os-value', text: idle }));
  }

  function show(page, focusKey) {
    const list = el('div', { class: 'os-list' });
    for (const r of page.rows) {
      list.append(el('div', { class: 'os-pair' },
        button(r.id + ':save', r.label, r.wearing ? 'Wearing now' : 'Save', () => act('save', r.id, r.id + ':save')),
        button(r.id + ':reset', 'Reset', 'Game', () => act('reset', r.id, r.id + ':reset'))));
    }
    const first = (focusKey && list.querySelector(`[data-key="${focusKey}"]`)) || list.querySelector('[data-key]');
    if (first) first.setAttribute('autofocus', '');
    screen.replaceChildren(
      el('header', { class: 'sv-header' }, el('h1', { class: 'sv-h2', text: 'Outfit Slots' })),
      el('p', { class: 'os-note', text: `Save what ${page.who} wears now into a wardrobe outfit. Reset gives it the game's outfit back.` }),
      list);
  }

  async function load(focusKey) {
    try {
      const page = await phone.call('outfit_slots.list');
      if (!page || !page.ok) return fail((page && page.msg) || 'Not available right now.');
      show(page, focusKey);
    } catch (e) {
      fail('Outfit Slots did not answer (' + (e.message || e) + '). Is scripts\\outfit_slots.luau installed?');
    }
  }

  load();
})();
