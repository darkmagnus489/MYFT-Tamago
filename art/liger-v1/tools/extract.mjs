import {execFileSync} from 'node:child_process';
import {join,dirname} from 'node:path';
import {mkdirSync,writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..'),dir=join(root,'sprites');mkdirSync(dir,{recursive:true});
const poses=['idle','blink','happy','eat','sleep','back','side','hop','catch_ready','catch_success','catch_miss','run','run_contact','run_stride','eat_bite','eat_chew'];
const stages={small:35,medium:42,adult:52},offsets={hop:-7,run:-3,run_stride:-3};
const metadata={};
function mag(args,input){return execFileSync('magick',args,{input,maxBuffer:32*1024*1024});}
function raw(file){return mag([file,'-depth','8','rgba:-']);}
function png(data,w,h,file){mag(['-size',w+'x'+h,'-depth','8','rgba:-','PNG32:'+file],data);}
for(const [stage,target] of Object.entries(stages)){
 const src=join(root,'source','golden_'+stage+'_atlas_original.png');
 const [w,h]=mag(['identify','-format','%w %h',src]).toString().split(' ').map(Number);
 const rgba=raw(src),seen=new Uint8Array(w*h),components=[];
 for(let i=0;i<w*h;i++){if(seen[i]||rgba[4*i+3]<128)continue;seen[i]=1;const pixels=[i];let x0=w,y0=h,x1=0,y1=0;
  for(let j=0;j<pixels.length;j++){const k=pixels[j],x=k%w,y=Math.floor(k/w);x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);
   for(let yy=y-1;yy<=y+1;yy++)for(let xx=x-1;xx<=x+1;xx++){if(xx<0||yy<0||xx>=w||yy>=h)continue;const l=yy*w+xx;if(!seen[l]&&rgba[4*l+3]>=128){seen[l]=1;pixels.push(l);}}
  }
  const cell=Math.floor((x0+x1+1)/2/(w/4))+4*Math.floor((y0+y1+1)/2/(h/4));
  components.push({cell,x0,y0,width:x1-x0+1,height:y1-y0+1,pixels});
 }
 if(components.length!==16||new Set(components.map(c=>c.cell)).size!==16)throw Error(stage+': atlas does not contain 16 distinct alpha-connected cells');
 components.sort((a,b)=>a.cell-b.cell);
 const scale=Math.min(target/components[0].height,60/Math.max(...components.map(c=>c.width)),...components.map(c=>(60+(offsets[poses[c.cell]]||0))/c.height));
 metadata[stage]={nominal_idle_art_height:Math.round(components[0].height*scale),source_scale:scale,poses:{}};
 for(const c of components){
  const name=poses[c.cell],cw=c.width,ch=c.height,crop=Buffer.alloc(cw*ch*4);
  for(const k of c.pixels){const x=k%w,y=Math.floor(k/w),i=((y-c.y0)*cw+x-c.x0)*4;rgba.copy(crop,i,k*4,k*4+4);crop[i+3]=255;}
  const tw=Math.round(cw*scale),th=Math.round(ch*scale),scaled=mag(['-size',cw+'x'+ch,'-depth','8','rgba:-','-filter','point','-resize',tw+'x'+th+'!','-depth','8','rgba:-'],crop);
  const canvas=Buffer.alloc(64*64*4),x0=Math.floor((64-tw)/2),y0=62+(offsets[name]||0)-th;
  if(x0<1||y0<1||x0+tw>63||y0+th>63)throw Error('Clipped sprite '+stage+' '+name);
  for(let y=0;y<th;y++)for(let x=0;x<tw;x++){const si=(y*tw+x)*4,di=((y+y0)*64+x+x0)*4;if(scaled[si+3]>=128){scaled.copy(canvas,di,si,si+4);canvas[di+3]=255;}}
  png(canvas,64,64,join(dir,'liger_0_'+stage+'_'+name+'.png'));
  metadata[stage].poses[name]={source_rect:[c.x0,c.y0,cw,ch],placed_rect:[x0,y0,tw,th]};
 }
 console.log(stage,'idle art height',metadata[stage].nominal_idle_art_height,'common scale',scale.toFixed(4));
}
writeFileSync(join(root,'extraction.json'),JSON.stringify(metadata,null,2)+'\n');
