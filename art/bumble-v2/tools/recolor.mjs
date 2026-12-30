// Reusable Bumble growth-stage coat palette conversion. Requires ImageMagick 7 and Node.
// Input: unmirrored original golden 64x64 transparent PNGs in sprites/.
import { execFileSync } from 'node:child_process';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..');
const dir=join(root,'sprites');
const poses=['idle','blink','happy','eat','sleep','back','side','hop','catch_ready','catch_success','catch_miss','run','run_contact','run_stride','eat_bite','eat_chew'];
const ramps={
  1:{coat:[[65,[77,68,87]],[110,[140,123,143]],[150,[192,177,191]],[187,[239,232,231]],[215,[255,250,244]],[255,[255,255,251]]],cream:[[85,[123,105,123]],[145,[202,183,191]],[190,[233,218,219]],[225,[255,249,239]],[255,[255,255,249]]]},
  2:{coat:[[65,[55,34,29]],[110,[83,52,40]],[150,[132,87,61]],[187,[173,121,83]],[215,[213,164,118]],[255,[239,200,157]]],cream:null}
};
function ramp(v,stops){
  if(v<=stops[0][0])return stops[0][1];
  for(let i=1;i<stops.length;i++){
    const [lo,a]=stops[i-1],[hi,b]=stops[i];
    if(v<=hi){const t=(v-lo)/(hi-lo);return a.map((c,j)=>Math.round(c+(b[j]-c)*t));}
  }
  return stops.at(-1)[1];
}
function inside(x,y,poly){
  let state=false;
  for(let i=0,j=poly.length-1;i<poly.length;j=i++){
    const [a,b]=poly[i], [c,d]=poly[j];
    if((b>y)!=(d>y)&&x<(c-a)*(y-b)/(d-b)+a)state=!state;
  }
  return state;
}
// Preserve held food objects. Other poses require no object mask.
const props={
 eat:[[38,40],[40,38],[45,38],[47,40],[47,45],[44,48],[43,51],[41,54],[38,54],[38,51],[40,46],[38,44]],
 catch_success:[[38,40],[40,38],[43,38],[47,39],[49,42],[49,47],[47,50],[44,51],[40,51],[39,48],[39,45]]
};
const foodPoses=new Set(['eat','catch_success','eat_bite','eat_chew']);
// Detect the orange prop region with a high-chroma seed on the right half of
// the 64px image, then grow the box one pixel to preserve edge shading.
// Previously approved adult base poses retain their original manual masks.
function foodBox(raw){
 const points=[];
 for(let i=0;i<raw.length;i+=4){
  const [r,g,b,a]=raw.subarray(i,i+4), x=(i/4)%64,y=Math.floor(i/4/64);
  if(!a||r<=135||r<=g||g<=b||x<30||y<=30)continue;
  const sat=(r-b)/r,hue=60*(g-b)/(r-b);
  if(sat>.84&&hue>20&&hue<55)points.push([x,y]);
 }
 if(!points.length)return null;
 return {x0:Math.min(...points.map(p=>p[0]))-1,x1:Math.max(...points.map(p=>p[0]))+1,y0:Math.min(...points.map(p=>p[1]))-1,y1:Math.max(...points.map(p=>p[1]))+1};
}
for(const stage of ['small','medium','adult'])for(const pose of poses){
 const src=join(dir,`bumble_0_${stage}_${pose}.png`);
 const raw=execFileSync('magick',[src,'-depth','8','rgba:-']);
 if(raw.length!==64*64*4)throw new Error('Unexpected sprite size '+src);
 const box=foodPoses.has(pose)?foodBox(raw):null;
 for(const index of [1,2]){
  const data=Buffer.from(raw);
  for(let i=0;i<data.length;i+=4){
   const [r,g,b,a]=data.subarray(i,i+4);
   if(!a||r<58||r<g||g<b)continue;
   const chroma=r-b, hue=chroma?60*(g-b)/chroma:0, sat=chroma/r;
   if(hue<19||hue>54||sat<0.13)continue; // keep bandana, eyes, pink nose and inner ears
   const x=(i/4)%64,y=Math.floor(i/4/64);
   if(sat>0.52){
    if(stage==='adult'&&props[pose]){
      if(inside(x+.5,y+.5,props[pose]))continue;
    }else if(box&&x>=box.x0&&x<=box.x1&&y>=box.y0&&y<=box.y1)continue;
   }
   const V=.2126*r+.7152*g+.0722*b;
   // Only warm fur is mapped. Cream markings stay cream on brown Bumble.
   const group=sat<.43?'cream':'coat';
   const selected=ramps[index][group];
   if(!selected)continue;
   const rgb=ramp(V,selected);
   for(let c=0;c<3;c++)data[i+c]=rgb[c];
  }
  const out=join(dir,`bumble_${index}_${stage}_${pose}.png`);
  execFileSync('magick',['-size','64x64','-depth','8','rgba:-','PNG32:'+out],{input:data});
  execFileSync('magick',[out,'-flop','PNG32:'+out.replace('.png','_left.png')]);
 }
}
