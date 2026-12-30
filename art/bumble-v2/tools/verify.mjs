import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..');
const manifest=JSON.parse(readFileSync(join(root,'manifest.json'),'utf8'));
const stages=Object.keys(manifest.stages),variants=Object.keys(manifest.variants),poses=Object.keys(manifest.pose_cells);
function rgba(file,w,h){
 const path=join(root,file);
 assert.equal(execFileSync('magick',['identify','-format','%wx%h',path],{encoding:'utf8'}),w+'x'+h,path);
 const raw=execFileSync('magick',[path,'-depth','8','rgba:-']);assert.equal(raw.length,w*h*4);
 return raw;
}
const cache=new Map();
function sprite(name){if(!cache.has(name))cache.set(name,rgba('sprites/'+name,64,64));return cache.get(name);}
function comparePixel(a,i,b,j){assert.equal(a[i+3],b[j+3]);if(a[i+3])for(let c=0;c<3;c++)assert.equal(a[i+c],b[j+c]);}
function cellCompare(atlas,atlasW,sprite,x0,y0){
 for(let y=0;y<64;y++)for(let x=0;x<64;x++)comparePixel(sprite,(y*64+x)*4,atlas,((y+y0)*atlasW+x+x0)*4);
}
let count=0;
for(const stage of stages)for(const v of variants)for(const pose of poses){
 const prefix='bumble_'+v+'_'+stage+'_'+pose;
 const a=sprite(prefix+'.png'),b=sprite(prefix+'_left.png'),gold=sprite('bumble_0_'+stage+'_'+pose+'.png');
 let opaque=0,transparent=0;
 for(let y=0;y<64;y++)for(let x=0;x<64;x++){
   const i=(y*64+x)*4,j=(y*64+63-x)*4;
   assert(a[i+3]===0||a[i+3]===255);
   if(a[i+3]){opaque++;assert(x>0&&x<63&&y>0&&y<63,'Art touches canvas edge: '+prefix);}else transparent++;
   comparePixel(a,i,b,j);assert.equal(a[i+3],gold[i+3]);
 }
 assert(opaque>200&&transparent>200,prefix);count+=2;
}
assert.equal(readdirSync(join(root,'sprites')).filter(f=>f.endsWith('.png')).length,count);
let atlases=0;
for(const stage of stages)for(const v of variants)for(const dir of ['right','left']){
 const a=rgba('atlases/bumble_'+v+'_'+stage+'_'+dir+'.png',256,256);
 for(const pose of poses){
  const {x,y}=manifest.pose_cells[pose];cellCompare(a,256,sprite('bumble_'+v+'_'+stage+'_'+pose+(dir==='left'?'_left':'')+'.png'),x,y);
 }
 atlases++;
}
assert.equal(readdirSync(join(root,'atlases')).filter(f=>f.endsWith('.png')).length,atlases);
const matches=JSON.parse(readFileSync(join(root,'matching_game_candidates/matching_manifest.json'),'utf8'));
const matchAtlas=rgba('matching_game_candidates/matching_atlas.png',256,192);
assert.equal(new Set(matches.cards.map(c=>c.id)).size,matches.cards.length);
for(const c of matches.cards){
 const a=rgba('matching_game_candidates/'+c.file,64,64);
 assert.deepEqual(a,sprite(c.source));cellCompare(matchAtlas,256,a,c.cell.column*64,c.cell.row*64);
}
console.log('Verified '+count+' transparent 64×64 frames, '+atlases+' exact 256×256 atlases, variant alpha masks and horizontal mirrors, '+matches.cards.length+' matching-game candidate tiles.');
