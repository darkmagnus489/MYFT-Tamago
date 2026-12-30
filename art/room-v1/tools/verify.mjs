import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {join,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),W=336,H=280;
function read(name,w,h){
 const path=join(root,name);
 assert.equal(execFileSync('magick',['identify','-format','%wx%h',path],{encoding:'utf8'}),w+'x'+h,path);
 const raw=execFileSync('magick',[path,'-depth','8','rgba:-']);assert.equal(raw.length,w*h*4);return raw;
}
const mask=read('reference/window_aperture_mask.png',W,H),day=read('runtime/room_day_foreground.png',W,H),neutral=read('runtime/room_neutral_foreground.png',W,H),ref=read('reference/room_day_opaque_reference.png',W,H);
const views=['original_day','clear_day','clear_night','rain_day','rain_night','snow_day','snow_night'];
let hole=0;
for(let y=0;y<H;y++)for(let x=0;x<W;x++){
 const i=(y*W+x)*4,cut=mask[i]===255;
 assert.equal(day[i+3],cut?0:255);assert.equal(neutral[i+3],day[i+3]);
 if(cut){assert(x>=146&&x<210&&y>=36&&y<96);hole++;}
}
assert(hole>2000&&hole<64*60);
const exact=read('runtime/window_original_day.png',64,60);
for(let y=0;y<H;y++)for(let x=0;x<W;x++){
 const i=(y*W+x)*4;
 if(day[i+3])assert.deepEqual(day.subarray(i,i+4),ref.subarray(i,i+4));
 else {const j=((y-36)*64+(x-146))*4;assert.deepEqual(exact.subarray(j,j+4),ref.subarray(i,i+4));}
}
for(const view of views){const data=read('runtime/window_'+view+'.png',64,60);for(let i=3;i<data.length;i+=4)assert.equal(data[i],255);}
for(const [name,w,h] of [['rug_default',198,96],['bed_default',78,62]]){
 const data=read('runtime/'+name+'.png',w,h);let transparent=0,opaque=0;
 for(let i=3;i<data.length;i+=4){assert(data[i]===0||data[i]===255);if(data[i])opaque++;else transparent++;}
 assert(transparent>0&&opaque>0);
}
console.log('PASS: 2 matched RGBA room foregrounds; '+hole+' aperture pixels in both; 7 opaque exact-size views; exact original day reconstruction; 2 independent alpha decor textures.');
