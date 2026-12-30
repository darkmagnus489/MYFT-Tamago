// Mechanical pixel-art asset export. Node.js + ImageMagick 7.
import {execFileSync} from 'node:child_process';
import {join,dirname} from 'node:path';
import {mkdirSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
const root=join(dirname(fileURLToPath(import.meta.url)),'..');
const src=join(root,'source'),out=join(root,'runtime'),ref=join(root,'reference');
mkdirSync(out,{recursive:true});mkdirSync(ref,{recursive:true});
const W=336,H=280;
const mag=(args,input)=>execFileSync('magick',args,input?{input}:{});
function png(raw,w,h,path){mag(['-size',w+'x'+h,'-depth','8','rgba:-','PNG32:'+path],raw);}
function readRoom(name){const b=mag([join(src,name),'-filter','point','-resize',W+'x'+H+'!','-depth','8','rgba:-']);if(b.length!==W*H*4)throw Error('Unexpected room size');return b;}
// Exact raster spans of the four visible glass panes on the approved 336×280
// room canvas. The wooden frame, mullions, curtain pixels and outline stay opaque.
// Format: first y, last y, left pane x0..x1, right pane x0..x1 (inclusive).
const spans=[
 [36,40,156,173,181,198],[41,41,155,173,181,198],[42,45,155,173,181,200],
 [46,46,154,173,181,200],[47,48,153,173,181,200],[49,50,153,173,181,201],
 [51,53,152,173,181,201],[54,54,152,173,181,203],[55,56,150,173,181,203],
 [57,59,149,173,181,205],[60,61,148,173,181,207],[62,62,147,173,181,207],
 [63,63,147,173,181,208],[70,83,146,173,181,209],[84,87,146,173,181,208],[88,95,148,173,181,206]
];
const day=readRoom('room_day_original.png'),neutral=readRoom('room_neutral_original.png');
for(const [name,data] of [['day',day],['neutral',neutral]]){
 const fg=Buffer.from(data);
 for(const [y0,y1,a,b,c,d] of spans)for(let y=y0;y<=y1;y++)for(const [l,r] of [[a,b],[c,d]])for(let x=l;x<=r;x++){
  const i=(y*W+x)*4;fg.fill(0,i,i+4);
 }
 png(fg,W,H,join(out,'room_'+name+'_foreground.png'));
 png(data,W,H,join(ref,'room_'+name+'_opaque_reference.png'));
}
const mask=Buffer.alloc(W*H*4);for(let i=3;i<mask.length;i+=4)mask[i]=255;
for(const [y0,y1,a,b,c,d] of spans)for(let y=y0;y<=y1;y++)for(const [l,r] of [[a,b],[c,d]])for(let x=l;x<=r;x++){
 const i=(y*W+x)*4;mask[i]=mask[i+1]=mask[i+2]=255;
}
png(mask,W,H,join(ref,'window_aperture_mask.png'));
// Exact original clear day view: crop is concealed behind curtain/frame foreground.
const dayref=join(ref,'room_day_opaque_reference.png');
mag([dayref,'-crop','64x60+146+36','+repage','PNG32:'+join(out,'window_original_day.png')]);
const views=['clear_day','clear_night','rain_day','rain_night','snow_day','snow_night'];
for(let i=0;i<views.length;i++){
 mag([join(src,'window_views_original.png'),'-crop','512x512+'+(i%3*512)+'+'+(Math.floor(i/3)*512),'+repage','-filter','point','-resize','64x60!','PNG32:'+join(out,'window_'+views[i]+'.png')]);
}
// Each decor stays replaceable with the same fixed-size transparent texture slot.
for(const [name,crop,dim] of [['rug_default','1150x887+0+0','198x96'],['bed_default','624x887+1150+0','78x62']]){
 mag([join(src,'decor_original.png'),'-crop',crop,'+repage','-channel','A','-threshold','50%','+channel','-trim','+repage','-filter','point','-resize',dim,'-background','none','-gravity','center','-extent',dim,'PNG32:'+join(out,name+'.png')]);
}
console.log('Exported room foregrounds, window views and replaceable decor.');
