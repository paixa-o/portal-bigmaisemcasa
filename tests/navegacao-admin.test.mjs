import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';

const codigo = readFileSync(new URL('../global/js/administracao/navegacao-central.js', import.meta.url), 'utf8');

function montarCenario() {
  const observados = [];
  let atualizar;

  function elemento(id, parentElement = null) {
    return {
      id, parentElement, hidden: false, disabled: false, tagName: 'BUTTON',
      dataset: {}, listeners: {}, cliques: 0,
      addEventListener(tipo, callback) { this.listeners[tipo] = callback; },
      click() { this.cliques++; },
      closest(seletor) {
        assert.equal(seletor, '[hidden]');
        for (let atual = this; atual; atual = atual.parentElement) {
          if (atual.hidden) return atual;
        }
        return null;
      }
    };
  }
  const painel = elemento('painelAcessos');
  const compartilhado = elemento('grupo', painel);
  const destinoA = elemento('destinoA', compartilhado);
  const destinoB = elemento('destinoB', compartilhado);
  const menu = elemento('centralNavegacao');
  const atalhoA = elemento('atalhoA');
  const atalhoB = elemento('atalhoB');
  atalhoA.dataset.centralDestino = 'destinoA';
  atalhoB.dataset.centralDestino = 'destinoB';
  menu.querySelectorAll = () => [atalhoA, atalhoB];
  const itens = { painelAcessos: painel, centralNavegacao: menu, destinoA, destinoB };
  const contexto = {
    document: { getElementById(id) { return itens[id] || null; } },
    getComputedStyle(el) { return { display: el.display || 'block' }; },
    MutationObserver: class {
      constructor(callback) { atualizar = callback; }
      observe(el) { observados.push(el.id); }
    },
  };
  runInNewContext(codigo, contexto, { filename: 'navegacao-central.js' });
  return { painel, destinoA, destinoB, atalhoA, atalhoB, menu, observados, atualizar };
}

test('cada destino e ancestral compartilhado é observado somente uma vez', () => {
  const c = montarCenario();
  assert.deepEqual(c.observados, ['painelAcessos', 'destinoA', 'grupo', 'destinoB']);
  assert.equal(new Set(c.observados).size, c.observados.length);
  assert.equal(c.menu.hidden, false);
});

test('encaminha clique e mantém visibilidade e estado dos atalhos', () => {
  const c = montarCenario();
  c.atalhoA.listeners.click();
  assert.equal(c.destinoA.cliques, 1);
  c.destinoA.hidden = true;
  c.atualizar();
  assert.equal(c.atalhoA.hidden, true);
  assert.equal(c.atalhoB.hidden, false);
  c.destinoB.disabled = true;
  c.atualizar();
  assert.equal(c.atalhoB.disabled, true);
  c.atalhoB.listeners.click();
  assert.equal(c.destinoB.cliques, 0);
  c.painel.hidden = true;
  c.atualizar();
  assert.equal(c.menu.hidden, true);
});

test('destino com display none fica oculto mesmo sem atributo hidden', () => {
  const c = montarCenario();
  c.destinoA.display = 'none';
  c.atualizar();
  assert.equal(c.atalhoA.hidden, true);
  assert.equal(c.atalhoB.hidden, false);
});
