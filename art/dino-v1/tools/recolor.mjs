import {execFileSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
import {join,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),dir=join(root,'sprites');
const metadata=JSON.parse(readFileSync(join(root,'extraction.json'),'utf8'));
const poses=['idle','blink','happy','eat','sleep','back','side','hop','catch_ready','catch_success','catch_miss','run','run_contact','run_stride','eat_bite','eat_chew'];
const food=new Set(['eat','catch_success','eat_bite','eat_chew']);
// Piecewise ramps use luminance, preserving source texture, relative contrast,
// dark spots and highlights, while mapping the original visual palette by region.
const ramps={
 1:{
  skin:[[15,[20,12,15]],[45,[78,30,39]],[70,[137,45,58]],[105,[180,74,66]],[155,[224,133,112]],[190,[239,161,136]],[230,[255,211,184]],[255,[255,245,229]]],
  spine:[[15,[24,18,9]],[55,[90,55,19]],[100,[165,104,30]],[160,[226,166,60]],[183,[247,193,81]],[215,[255,222,130]],[255,[255,247,201]]],
  belly:[[20,[23,17,15]],[85,[115,71,50]],[145,[180,122,87]],[195,[230,177,128]],[230,[255,219,177]],[255,[255,246,219]]]},
 2:{
  skin:[[15,[13,18,25]],[45,[23,49,75]],[70,[35,80,114]],[105,[58,126,154]],[155,[111,178,197]],[190,[151,208,218]],[230,[203,238,242]],[255,[241,253,255]]],
  spine:[[15,[20,13,25]],[55,[66,43,88]],[100,[120,85,149]],[160,[174,133,196]],[183,[195,161,215]],[215,[218,187,235]],[255,[246,233,255]]],
  belly:[[20,[15,24,23]],[85,[54,104,88]],[145,[115,166,143]],[195,[173,214,191]],[230,[212,239,219]],[255,[242,255,243]]]}
};
function ramp(value,stops){
 if(value<=stops[0][0])return stops[0][1];
 for(let i=1;i<stops.length;i++){const [a,c]=stops[i-1],[b,d]=stops[i];if(value<=b){const t=(value-a)/(b-a);return c.map((v,j)=>Math.round(v+(d[j]-v)*t));}}
 return stops.at(-1)[1];
}
function hue(r,g,b){const hi=Math.max(r,g,b),lo=Math.min(r,g,b),d=hi-lo;if(!d)return 0;return ((hi===r?60*(g-b)/d:hi===g?60*((b-r)/d+2):60*((r-g)/d+4))+360)%360;}
function mag(args,input){return execFileSync('magick',args,{input,maxBuffer:8*1024*1024});}
function png(data,file){mag(['-size','64x64','-depth','8','rgba:-','PNG32:'+file],data);}
let cookiePixels=0;
for(const stage of ['small','medium','adult'])for(const pose of poses){
 const base=join(dir,'dino_0_'+stage+'_'+pose+'.png'),raw=mag([base,'-depth','8','rgba:-']);
 const [x0,y0,w,h]=metadata[stage].poses[pose].placed_rect;
 for(const idx of [1,2]){
  const data=Buffer.from(raw);
  for(let i=0;i<data.length;i+=4){
   const [r,g,b,a]=data.subarray(i,i+4);if(!a)continue;
   const max=Math.max(r,g,b),min=Math.min(r,g,b),d=max-min,hu=hue(r,g,b);
   if(max<31||d<12||d/Math.max(max,1)<.10)continue;
   const x=i/4%64,y=Math.floor(i/4/64),rx=(x-x0)/w,ry=(y-y0)/h;
   let kind;
   if(hu>=69&&hu<=205)kind='skin';
   else if(hu>=46&&hu<69)kind='belly';
   else if(hu>=13&&hu<46)kind='spine';
   else continue; // neutral outlines and mouth/tongue
   // All corrected food poses are seated; the cookie is in a lower-right region,
   // never overlapping the dorsal plates. Preserve warm, saturated cookie pixels.
   if(food.has(pose)&&rx>.60&&ry>.51&&ry<.87&&kind!=='skin'&&(kind==='spine'||d/max>.46)){
    cookiePixels++;continue;
   }
   const lum=.2126*r+.7152*g+.0722*b,c=ramp(lum,ramps[idx][kind]);
   data[i]=c[0];data[i+1]=c[1];data[i+2]=c[2];
  }
  png(data,join(dir,'dino_'+idx+'_'+stage+'_'+pose+'.png'));
 }
 for(const idx of [0,1,2]){
  const f=join(dir,'dino_'+idx+'_'+stage+'_'+pose+'.png');
  mag([f,'-flop','PNG32:'+f.replace('.png','_left.png')]);
 }
}
console.log('Variants and mirrors built; '+cookiePixels+' food mask pixel instances preserved.');
