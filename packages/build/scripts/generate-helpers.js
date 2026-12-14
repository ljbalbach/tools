// @ts-check
const babelCore = require('@babel/core');
const path = require('path');
const fs = require('fs');
const babelPresetMinify =
  require('babel-preset-minify')({}, {simplifyComparisons: false});

/**
 * Babel helpers needed only for ES module transformation. We bundle these with
 * the require.js AMD module loader instead so that the AMD transform does not
 * depend on loading all Babel helpers.
 */
const amdHelpers = [
  'interopRequireDefault',
  'interopRequireWildcard',
];

// Passing no whitelist array emits all helpers from the installed @babel/helpers
// version (including objectSpread2, createSuper, createForOfIteratorHelper,
// private field/method helpers, etc.), preventing runtime TypeErrors when
// plugins emit newer Babel 7 helpers.
minifyAndWriteJs(
  // @ts-ignore
  babelCore.buildExternalHelpers(),
  'babel-helpers-full.min.js');

minifyAndWriteJs(
  // @ts-ignore
  babelCore.buildExternalHelpers(amdHelpers),
  'babel-helpers-amd.min.js');

const dir = path.dirname(require.resolve('regenerator-runtime'));
const js = fs.readFileSync(path.join(dir, 'runtime.js'), 'utf-8');
minifyAndWriteJs(js, 'regenerator-runtime.min.js');

/**
 * @param {string} js
 * @param {string} filename
 */
function minifyAndWriteJs(js, filename) {
  const minified =
    // @ts-ignore
    babelCore.transform(js, {presets: [babelPresetMinify]}).code;
  const libDir = path.join(__dirname, '..', 'lib');
  try {
    fs.mkdirSync(libDir);
  } catch (e) { /* don't care */ }
  fs.writeFileSync(path.join(libDir, filename), minified, {encoding: 'utf-8'});
}
