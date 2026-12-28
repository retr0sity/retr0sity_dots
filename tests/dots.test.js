// Tests for the settings and the install scripts. Run with: node --test tests/dots.test.js
const { test } = require('node:test'), assert = require('node:assert/strict');
const fs = require('fs'), path = require('path');
const read = (file) => fs.readFileSync(path.join(__dirname, '..', file), 'utf8');
const installers = ['install.sh', 'install-endeavouros.sh', 'install-manjaro.sh', 'install-fedora.sh', 'install-opensuse.sh'];
const hypr = read('hypr/hyprland.conf');

// Without comments, but keep // inside texts such as addresses
const plain = (jsonc) => jsonc.replace(/("(?:\\.|[^"\\])*")|\/\/.*|\/\*[\s\S]*?\*\//g, (_, text) => text ?? '').replace(/,(\s*[}\]])/g, '$1');

const missing = (program) => installers.filter((file) => !new RegExp(`(^|[\\s/])${program}`, 'im').test(read(file).replace(/^\s*(#|print_).*$/gm, '')));

test('the waybar settings can be read, and every module in the bar is known', () => {
  const bar = JSON.parse(plain(read('waybar/config.jsonc')));
  for (const place of ['modules-left', 'modules-center', 'modules-right'])
    for (const module of bar[place] ?? []) if (module.startsWith('custom/')) assert.ok(bar[module], module);
});

test('every button of the logout screen can be read', () => {
  const buttons = JSON.parse(`[${read('wlogout/layout').replace(/}\s*{/g, '},{')}]`);
  assert.equal(buttons.length, 6);
  assert.equal(new Set(buttons.map((b) => b.keybind)).size, 6);
});

test('no key does two things', () => {
  const seen = new Map();
  let map = '';
  for (const line of hypr.split('\n')) {
    const submap = line.match(/^submap\s*=\s*(\w+)/);
    if (submap) map = submap[1];
    const bind = line.match(/^bind[a-z]*\s*=\s*([^,]*),\s*([^,]+),/);
    if (!bind) continue;
    const key = [map, ...bind.slice(1).map((s) => s.trim().toLowerCase())].join(' ');
    assert.ok(!seen.has(key), `${line} / ${seen.get(key)}`);
    seen.set(key, line);
  }
  assert.ok(seen.size > 40);
});

test('every install script installs the basics and copies every folder', () => {
  for (const program of ['hyprland', 'waybar', 'kitty', 'wofi', 'dunst', 'swaybg', 'thunar', 'grimblast', 'wlogout', 'playerctl']) assert.deepEqual(missing(program), [], program);
  for (const file of installers) assert.match(read(file), /hypr waybar dunst kitty wofi wlogout/);
});

test('swayosd is installed everywhere', () => assert.deepEqual(missing('swayosd'), []));
test('cliphist is installed everywhere', () => assert.deepEqual(missing('cliphist'), []));
test('hyprlock is installed everywhere', () => assert.deepEqual(missing('hyprlock'), []));
test('nmtui-dark is installed everywhere, for the network button in the bar', () => {
  for (const file of installers) assert.match(read(file), /^sudo install -Dm755 "\$SCRIPT_DIR\/scripts\/nmtui-dark" \/usr\/local\/bin\/nmtui-dark$/m, file);
});
