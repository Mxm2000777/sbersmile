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
async function createMap(stores, broken = false, initialWidth = 390) {
  const events = {};
  const markers = [];
  const messages = [];
  const element = { clientWidth: initialWidth, clientHeight: 760 };
  let center, bounds, boundsOptions, icon, tileOptions, prefix, archiveBytes;
  const leaflet = {
    map(mapElement) {
      if (broken) throw Error('Map initialization failed');
      assert.equal(mapElement.clientWidth, 390);
      return {
        attributionControl: { setPrefix(value) { prefix = value; } },
        setView(coordinates) { center = coordinates; return this; },
        fitBounds(coordinates, options) {
          bounds = coordinates;
          boundsOptions = options;
          return this;
        },
      };
    },
    divIcon(options) { icon = options; return options; },
    marker(coordinates, options) {
      const marker = {
        coordinates, options,
        addTo() { return this; },
        getElement() {
          return { setAttribute: (name, value) => { this[name] = value; } };
        },
        on(_, callback) { this.click = callback; },
      };
      markers.push(marker);
      return marker;
    },
  };
  const protomaps = {
    leafletLayer(options) {
      tileOptions = options;
      return {
        once(name, callback) { events[name] = callback; },
        addTo() {},
      };
    },
  };
  const scripts = [...template.matchAll(/<script>([\s\S]*?)<\/script>/g)];
  assert.equal(scripts[0][1], '__LEAFLET_JS__');
  assert.equal(scripts[1][1], '__PMTILES_JS__');
  assert.equal(scripts[2][1], '__PROTOMAPS_JS__');
  const script = scripts[3][1].replace('__MAP_CONFIG__', JSON.stringify({ stores }));
  const context = vm.createContext({
    L: leaflet,
    protomapsL: protomaps,
    pmtiles: {
      FileSource: class { constructor(file) { this.file = file; } },
      PMTiles: class {
        constructor(source) { this.source = source; }
        async getHeader() {
          return { minLat: 61.97, minLon: 129.62, maxLat: 62.12, maxLon: 129.85, maxZoom: 15 };
        }
      },
    },
    File: class { constructor(parts) { archiveBytes = Buffer.concat(parts); } },
    atob,
    document: { getElementById: () => element },
    requestAnimationFrame: callback => {
      element.clientWidth = 390;
      callback();
    },
    SmileMap: { postMessage: message => messages.push(JSON.parse(message)) },
  });
  await vm.runInContext(script + "\nappendArchive('AQID'); initMap();", context);
  return { events, markers, messages, center, bounds, boundsOptions, icon, tileOptions, prefix, archiveBytes };
}

test('Empty data opens the bundled Yakutsk map with OpenStreetMap attribution', async () => {
  const map = await createMap([]);
  assert.equal(map.markers.length, 0);
  assert.equal(map.center[0], 62.0272);
  assert.equal(map.center[1], 129.7322);
  assert.deepEqual(map.archiveBytes, Buffer.from([1, 2, 3]));
  assert.ok(map.tileOptions.url.source.file);
  assert.equal(map.tileOptions.maxDataZoom, 15);
  assert.equal(map.prefix, false);
  assert.match(map.tileOptions.attribution, /www\.openstreetmap\.org\/copyright/);
  assert.deepEqual(map.messages, []);
  map.events.tileload();
  map.events.load();
  assert.deepEqual(map.messages, [{ type: 'ready' }]);
});

test('The map waits for the viewport, fits stores, and sends selected IDs to Flutter', async () => {
  const map = await createMap([store], false, 0);
  assert.equal(map.markers.length, 1);
  assert.equal(map.markers[0].coordinates[0], store.latitude);
  assert.equal(map.markers[0].coordinates[1], store.longitude);
  assert.equal(map.markers[0]['aria-label'], store.name);
  assert.equal(map.bounds[0][0], store.latitude);
  assert.equal(map.bounds[0][1], store.longitude);
  assert.equal(map.boundsOptions.maxZoom, 14);
  assert.equal(map.icon.iconSize[0], 32);
  map.markers[0].click();
  assert.deepEqual(map.messages, [{ type: 'select', id: 'test' }]);
});

test('A viewport with no loaded tiles and initialization errors notify Flutter', async () => {
  const map = await createMap([]);
  map.events.load();
  assert.deepEqual(map.messages, [{ type: 'error', reason: 'tiles' }]);
  assert.deepEqual((await createMap([], true)).messages, [{ type: 'error', reason: 'initialization' }]);
});
