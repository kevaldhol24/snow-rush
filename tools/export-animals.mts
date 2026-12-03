// Exports Fart Rafting's code-made animals (TootRapids src/world/Animals.ts) as .glb files for Godot.
// Copy into a TootRapids checkout and run there: npx tsx export-animals.mts <outDir>
import * as fs from 'node:fs';
import * as path from 'node:path';
import * as THREE from 'three';

// Animals.ts touches requestAnimationFrame only in prepareAnimals; nothing else needs the DOM.
const { makeAnimal, ALL_SPECIES } = await import(path.resolve('src/world/Animals.ts'));

const out = process.argv[2];
fs.mkdirSync(out, { recursive: true });

interface Prim { pos: Float32Array; nor: Float32Array; col: Float32Array; idx: Uint32Array }

function collect(root: THREE.Object3D): Prim[] {
  root.updateMatrixWorld(true);
  const prims: Prim[] = [];
  root.traverse((o) => {
    const m = o as THREE.Mesh;
    if (!m.isMesh) return;
    let g = (m.geometry as THREE.BufferGeometry).clone();
    g.applyMatrix4(m.matrixWorld);
    if (!g.index) {
      const n = g.attributes.position.count;
      const ix = new Uint32Array(n);
      for (let i = 0; i < n; i++) ix[i] = i;
      g.setIndex(new THREE.BufferAttribute(ix, 1));
    }
    if (!g.attributes.normal) g.computeVertexNormals();
    const n = g.attributes.position.count;
    const col = new Float32Array(n * 4);
    const c = g.attributes.color as THREE.BufferAttribute | undefined;
    for (let i = 0; i < n; i++) {
      col[i * 4] = c ? c.getX(i) : 1;
      col[i * 4 + 1] = c ? c.getY(i) : 1;
      col[i * 4 + 2] = c ? c.getZ(i) : 1;
      col[i * 4 + 3] = 1;
    }
    const pos = new Float32Array(n * 3);
    const nor = new Float32Array(n * 3);
    for (let i = 0; i < n; i++) {
      pos.set([g.attributes.position.getX(i), g.attributes.position.getY(i), g.attributes.position.getZ(i)], i * 3);
      nor.set([g.attributes.normal.getX(i), g.attributes.normal.getY(i), g.attributes.normal.getZ(i)], i * 3);
    }
    prims.push({ pos, nor, col, idx: Uint32Array.from(g.index!.array as ArrayLike<number>) });
  });
  return prims;
}

function glb(prims: Prim[], name: string): Buffer {
  const chunks: Buffer[] = [];
  let offset = 0;
  const views: object[] = [];
  const accessors: object[] = [];
  const add = (arr: Float32Array | Uint32Array, target: number, acc: object) => {
    const b = Buffer.from(arr.buffer, arr.byteOffset, arr.byteLength);
    const pad = (4 - (b.length % 4)) % 4;
    views.push({ buffer: 0, byteOffset: offset, byteLength: b.length, target });
    chunks.push(b, Buffer.alloc(pad));
    offset += b.length + pad;
    accessors.push({ bufferView: views.length - 1, ...acc });
    return accessors.length - 1;
  };
  const primitives = prims.map((p) => {
    const min = [Infinity, Infinity, Infinity], max = [-Infinity, -Infinity, -Infinity];
    for (let i = 0; i < p.pos.length; i += 3) for (let k = 0; k < 3; k++) { min[k] = Math.min(min[k], p.pos[i + k]); max[k] = Math.max(max[k], p.pos[i + k]); }
    const n = p.pos.length / 3;
    return {
      attributes: {
        POSITION: add(p.pos, 34962, { componentType: 5126, count: n, type: 'VEC3', min, max }),
        NORMAL: add(p.nor, 34962, { componentType: 5126, count: n, type: 'VEC3' }),
        COLOR_0: add(p.col, 34962, { componentType: 5126, count: n, type: 'VEC4' }),
      },
      indices: add(p.idx, 34963, { componentType: 5125, count: p.idx.length, type: 'SCALAR' }),
      material: 0,
    };
  });
  const bin = Buffer.concat(chunks);
  const json = {
    asset: { version: '2.0', generator: 'fart-rafting animal export' },
    scene: 0,
    scenes: [{ nodes: [0] }],
    nodes: [{ name, mesh: 0 }],
    meshes: [{ name, primitives }],
    materials: [{ name: `${name}_skin`, pbrMetallicRoughness: { baseColorFactor: [1, 1, 1, 1], metallicFactor: 0, roughnessFactor: 0.8 } }],
    buffers: [{ byteLength: bin.length }],
    bufferViews: views,
    accessors,
  };
  let js = Buffer.from(JSON.stringify(json));
  js = Buffer.concat([js, Buffer.alloc((4 - (js.length % 4)) % 4, 0x20)]);
  const header = Buffer.alloc(12);
  header.writeUInt32LE(0x46546c67, 0);
  header.writeUInt32LE(2, 4);
  header.writeUInt32LE(12 + 8 + js.length + 8 + bin.length, 8);
  const jh = Buffer.alloc(8); jh.writeUInt32LE(js.length, 0); jh.writeUInt32LE(0x4e4f534a, 4);
  const bh = Buffer.alloc(8); bh.writeUInt32LE(bin.length, 0); bh.writeUInt32LE(0x004e4942, 4);
  return Buffer.concat([header, jh, js, bh, bin]);
}

for (const sp of ALL_SPECIES as string[]) {
  const a = makeAnimal(sp);
  const prims = collect(a.root);
  const file = path.join(out, `${sp}.glb`);
  fs.writeFileSync(file, glb(prims, sp));
  const tris = prims.reduce((s, p) => s + p.idx.length / 3, 0);
  console.log(`${sp}: ${prims.length} meshes, ${tris} tris -> ${file}`);
}
