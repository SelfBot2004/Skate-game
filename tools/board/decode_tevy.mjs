import fs from 'node:fs';
import {NodeIO} from '@gltf-transform/core';
import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {dequantize} from '@gltf-transform/functions';
import {MeshoptDecoder} from 'meshoptimizer';
import {PNG} from 'pngjs';
import Basis from './basis.cjs';
await MeshoptDecoder.ready;
const basis = await Basis({wasmBinary:fs.readFileSync('node_modules/three/examples/jsm/libs/basis/basis_transcoder.wasm')}); basis.initializeBasis();
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
const d=await io.read(process.argv[2]);
await d.transform(dequantize());
for (const t of d.getRoot().listTextures()) {
 const f=new basis.KTX2File(t.getImage());
 if (!f.isValid() || !f.startTranscoding()) throw Error(t.getName());
 const output=new Uint8Array(f.getImageTranscodedSizeInBytes(0,0,0,13));
 if(!f.transcodeImage(output,0,0,0,13,0,-1,-1)) throw Error('transcode '+t.getName());
 const p=new PNG({width:f.getWidth(),height:f.getHeight()});p.data=Buffer.from(output);
 t.setImage(PNG.sync.write(p)).setMimeType('image/png');
 f.close();f.delete();
}
for(const e of d.getRoot().listExtensionsUsed()) if(['EXT_meshopt_compression','KHR_mesh_quantization','KHR_texture_basisu'].includes(e.extensionName)) e.dispose();
await io.write(process.argv[3],d);
