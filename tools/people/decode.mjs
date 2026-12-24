// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Unpack Mesh2Motion clips: node decode.mjs ANIMATIONS_DIR CLIPS.json name …
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { MeshoptDecoder } from 'meshoptimizer';
import { dequantize } from '@gltf-transform/functions';
import fs from 'fs';
await MeshoptDecoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ 'meshopt.decoder': MeshoptDecoder });
const [,, dir, out, ...names] = process.argv; const res = {};
for (const n of names) {
  const d = await io.read(`${dir}/${n}.glb`);
  const a = d.getRoot().listAnimations()[0]; const o = {};
  for (const c of a.listChannels()) {
    const p = c.getTargetPath(); if (p === 'scale') continue;
    const s = c.getSampler(), i = s.getInput(), v = s.getOutput(), e = [], t = [], x = [];
    for (let k = 0; k < i.getCount(); k++) t.push(+i.getElement(k, x)[0].toFixed(4));
    for (let k = 0; k < v.getCount(); k++) e.push(v.getElement(k, []).map(q => +q.toFixed(5)));
    o[c.getTargetNode().getName() + '|' + p] = { m: s.getInterpolation(), t, v: e };
  }
  res[n] = o;
}
fs.writeFileSync(out, JSON.stringify(res));
