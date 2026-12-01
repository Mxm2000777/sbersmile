// Run: node --test test/smile_map_js_test.cjs
const { readFileSync } = require('node:fs');
const vm = require('node:vm');
const test = require('node:test');
const assert = require('node:assert/strict');

const template = readFileSync('assets/smile_map.html', 'utf8');
const store = {
  id: 'test', name: 'Тест', address: 'Якутск',
  latitude: 62.0272, longitude: 129.7322,
};
function createMap(stores, broken = false) {
  const events = {};
  const markers = [];
  const messages = [];
  let options;
  class Map {
    constructor(_, config) {
      if (broken) throw Error('WebGL unavailable');
      options = config;
    }
    on(name, callback) { events[name] = callback; }
  }
  class Marker {
    constructor(_, config) { this.config = config; markers.push(this); }
    on(_, callback) { this.click = callback; }
  }
  const script = template.match(/<script>([\s\S]*?)<\/script>/)[1]
    .replace('__MAP_CONFIG__', JSON.stringify({ key: 'test-key', stores }));
  const context = vm.createContext({
    mapgl: { Map, Marker },
    SmileMap: { postMessage: message => messages.push(JSON.parse(message)) },
  });
  vm.runInContext(script + '\ninitMap();', context);
  return { events, markers, messages, options };
}

test('Empty data opens Yakutsk without invented store markers', () => {
  const map = createMap([]);
  assert.equal(map.markers.length, 0);
  assert.equal(map.options.center[0], 129.7322);
  assert.equal(map.options.center[1], 62.0272);
  map.events.idle();
  assert.deepEqual(map.messages, [{ type: 'ready' }]);
});

test('Each store becomes a marker; clicking sends its ID to Flutter', () => {
  const map = createMap([store]);
  assert.equal(map.markers.length, 1);
  assert.equal(map.markers[0].config.coordinates[0], store.longitude);
  assert.equal(map.markers[0].config.coordinates[1], store.latitude);
  map.markers[0].click();
  assert.deepEqual(map.messages, [{ type: 'select', id: 'test' }]);
});

test('Style and initialization errors notify Flutter', () => {
  const map = createMap([]);
  map.events.styleloaderror();
  assert.deepEqual(map.messages, [{ type: 'error' }]);
  assert.deepEqual(createMap([], true).messages, [{ type: 'error' }]);
});
