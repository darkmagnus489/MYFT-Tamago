import {execFileSync} from 'node:child_process';
import {join,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),dir=join(root,'sprites');
const poses=['idle','blink','happy','eat','sleep','back','side','hop','catch_ready','catch_success','catch_miss','run','run_contact','run_stride','eat_bite','eat_chew'];
// Isolated cookie protection bounds, measured from the finished 64px Golden frames.
// [x0,y0,x1,y1], inclusive. Only warm pixels within the bounds need protection.
const cookie={
 small:{eat:[36,54,44,60],catch_success:[35,45,42,51],eat_bite:[39,47,45,52],eat_chew:[39,51,44,56]},
 medium:{eat:[42,50,50,59],catch_success:[39,41,46,49],eat_bite:[39,40,47,47],eat_chew:[39,44,48,51]},
 adult:{eat:[45,46,53,54],catch_success:[40,35,49,43],eat_bite:[42,36,52,44],eat_chew:[43,40,53,48]}
};
const ramps={
 1:[[30,[30,37,58]],[52,[55,74,117]],[83,[75,99,151]],[122,[100,134,185]],[170,[151,190,230]],[205,[186,218,243]],[255,[223,238,250]]],
 2:[[30,[43,26,52]],[52,[77,45,89]],[83,[108,70,126]],[122,[144,99,158]],[170,[177,132,188]],[205,[207,170,214]],[255,[242,211,244]]]
};
function ramp(value,stops){
 if(value<=stops[0][0])return stops[0][1];
 for(let i=1;i<stops.length;i++){const [a,c]=stops[i-1],[b,d]=stops[i];if(value<=b){const t=(value-a)/(b-a);return c.map((v,j)=>Math.round(v+(d[j]-v)*t));}}
 return stops.at(-1)[1];
}
function mag(args,input){return execFileSync('magick',args,{input,maxBuffer:8*1024*1024});}
function png(data,file){mag(['-size','64x64','-depth','8','rgba:-','PNG32:'+file],data);}
for(const stage of ['small','medium','adult'])for(const pose of poses){
 const base=join(dir,'liger_0_'+stage+'_'+pose+'.png'),raw=mag([base,'-depth','8','rgba:-']);
 for(const idx of [1,2]){
  const data=Buffer.from(raw),box=cookie[stage][pose];
  for(let i=0;i<data.length;i+=4){
   const [r,g,b,a]=data.subarray(i,i+4);if(!a||r<65||r-g<10||r-b<12||g<b-15)continue;
   const sat=(r-b)/r,hue=60*(g-b)/Math.max(r-b,1);
   if(r>=160&&(sat<.40||hue<13||hue>55))continue; // cream, blush and pink accents
   if(r<160&&sat<.25)continue; // outline/neutral shadows
   const x=i/4%64,y=Math.floor(i/4/64);
   if(box&&x>=box[0]&&y>=box[1]&&x<=box[2]&&y<=box[3])continue;
   const v=.2126*r+.7152*g+.0722*b,c=ramp(v,ramps[idx]);data[i]=c[0];data[i+1]=c[1];data[i+2]=c[2];
  }
  png(data,join(dir,'liger_'+idx+'_'+stage+'_'+pose+'.png'));
 }
 for(const idx of [0,1,2]){
  const f=join(dir,'liger_'+idx+'_'+stage+'_'+pose+'.png');
  mag([f,'-flop','PNG32:'+f.replace('.png','_left.png')]);
 }
}
