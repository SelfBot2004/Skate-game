import {NodeIO} from '@gltf-transform/core';
import {prune} from '@gltf-transform/functions';
const io = new NodeIO(); const d=await io.read(process.argv[2]);await d.transform(prune());await io.write(process.argv[3],d);
