import {readFile,mkdir,writeFile} from 'node:fs/promises';
const engine=(await readFile('worker/engine.mjs','utf8')).replace(/^export /gm,'');
const page=await readFile('web/index.html','utf8');
let worker=await readFile('worker/index.js','utf8');
worker=worker.replace("import {fresh,act,level,catalog} from './engine.mjs';",engine).replace('const PAGE = __PAGE__;','const PAGE = '+JSON.stringify(page)+';');
await mkdir('dist/server',{recursive:true});await mkdir('dist/.openai',{recursive:true});
await writeFile('dist/server/index.js',worker);await writeFile('dist/.openai/hosting.json',await readFile('.openai/hosting.json'));
console.log('Built dependency-free Dot World Worker.');
