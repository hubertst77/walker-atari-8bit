// Native Atari display pixels. Output is a pair of editable colour-index maps.
const fs=require('fs'),path=require('path')
let q,seed
function start(n){q=Array.from({length:144},()=>Array(160).fill(0));seed=n}
function rand(n){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return Math.floor(seed/4294967296*n)}
function dot(x,y,c){x=Math.round(x);y=Math.round(y);if(x>=0&&x<160&&y>=0&&y<144)q[y][x]=c}
function rect(x,y,w,h,c){for(let j=0;j<h;j++)for(let i=0;i<w;i++)dot(x+i,y+j,c)}
function line(x,y,a,b,c){let n=Math.max(Math.abs(a-x),Math.abs(b-y),1);for(let i=0;i<=n;i++)dot(x+(a-x)*i/n,y+(b-y)*i/n,c)}
function poly(c,...p){
 let ys=p.filter((_,i)=>i%2)
 for(let y=Math.min(...ys);y<=Math.max(...ys);y++){
  let xs=[]
  for(let i=0;i<p.length;i+=2){let j=(i+2)%p.length,x=p[i],a=p[i+1],b=p[j+1]
   if((a<=y&&b>y)||(a>y&&b<=y))xs.push(x+(p[j]-x)*(y-a)/(b-a))}
  xs.sort((a,b)=>a-b)
  for(let j=0;j<xs.length;j+=2)for(let x=Math.round(xs[j]);x<=Math.round(xs[j+1]);x++)dot(x,y,c)
 }
}
function oval(x,y,w,h,c){for(let j=-h;j<=h;j++){let d=Math.round(w*Math.sqrt(1-(j/h)**2));rect(x-d,y+j,2*d+1,1,c)}}
function stamp(x,y,map){map.split(' ').forEach((r,j)=>[...r].forEach((v,i)=>{if(v!='.')dot(x+i,y+j,+v)}))}
function save(n){fs.writeFileSync(path.join(__dirname,'../art/'+n+'.map'),q.map(r=>r.join('')).join('\n')+'\n')}
const letters={
W:'110000011 110000011 110010011 110111011 111101111 111101111 011000110',
A:'011110 110011 110011 111111 110011 110011 110011',
L:'11000 11000 11000 11000 11000 11000 11111',
K:'110011 110011 110110 111100 110110 110011 110011',
E:'11111 11000 11000 11110 11000 11000 11111',
R:'111110 110011 110011 111110 110110 110011 110011',
M:'1100011 1110111 1111111 1101011 1100011 1100011 1100011',
I:'1111 0110 0110 0110 0110 0110 1111',
S:'011111 110000 110000 011110 000011 000011 111110',
O:'011110 110011 110011 110011 110011 110011 011110',
N:'110011 111011 111011 111111 110111 110111 110011',
C:'011111 110001 110000 110000 110000 110001 011111',
P:'111110 110011 110011 111110 110000 110000 110000',
T:'111111 111111 001100 001100 001100 001100 001100'}
function logo(text,x,y,w,h,lean){
 let g=Array.from({length:7},(_,i)=>[...text].map(c=>letters[c].split(' ')[i]).join(h>20?'0':'00'))
 if(h===21){
   // Scale each glyph separately to leave even, three-pixel counters between letters.
   g=Array.from({length:7},(_,j)=>[...text].map(ch=>{
     let row=letters[ch].split(' ')[j],n=ch==='M'?11:ch==='I'?6:ch==='L'?7:9
     return Array.from({length:n},(_,k)=>row[Math.round(k*(row.length-1)/(n-1))]).join('')
   }).join('000'))
   w=g[0].length
   x=Math.round((98-w)/2)
 }
 let points=[]
 for(let j=0;j<h;j++)for(let i=0;i<w;i++){
  const u=Math.floor(i*g[0].length/w),v=Math.floor(7*j/h)
  if(g[v][u]=='1')points.push([x+i+Math.round(lean*(1-j/h)),y+j,j])
 }
 for(let [a,b] of points)rect(a-1,b-2,4,7,0)
 for(let [a,b] of points)dot(a+(h>20?1:0),b+2,1)
 for(let [a,b,j] of points)dot(a,b,j<h*.46||j==Math.floor(h*.55)||(j==h-1&&h>20)?3:2)
 for(let [a,b,j] of points)if(h>20&&q[b][a-1]==0&&j>h*.55)dot(a,b,3)
}
function mech(x,y,z,night){
 // Armoured cabin, gimbal, reverse joint legs and heel pistons.
 const P=(c,...p)=>poly(c,...p.map((v,i)=>Math.round((i%2?y:x)+v*z)))
 const L=(a,b,d,e,c)=>line(Math.round(x+a*z),Math.round(y+b*z),Math.round(x+d*z),Math.round(y+e*z),c)
 const R=(a,b,w,h,c)=>rect(x+a*z,y+b*z,Math.round(w*z),Math.round(h*z),c)
 const O=(a,b,w,h,c)=>oval(x+a*z,y+b*z,Math.round(w*z),Math.round(h*z),c)
 const s=night?1:2
 P(0,29,30,37,29,47,55,42,76,45,82,24,82,24,77,34,72,37,55)
 P(s,32,34,36,35,45,55,40,74,36,74,40,55)
 L(36,36,44,55,2); L(42,59,39,71,2)
 P(s,34,74,41,74,42,79,26,79,27,77);L(27,78,34,75,2)
 L(39,44,44,55,3);L(44,56,40,73,3);L(26,79,42,79,2);L(32,76,38,76,3);L(42,76,42,79,3);L(39,56,36,71,0);L(29,80,41,80,0)
 P(0,17,28,30,29,38,53,36,60,24,74,26,83,1,83,2,76,14,72,26,55)
 P(s,20,34,28,35,35,54,30,58);P(s,29,55,36,56,22,73,16,73)
 L(20,35,28,55,3);L(28,57,15,73,3);L(31,59,21,71,0);L(35,58,22,73,0);L(23,75,25,81,0);L(21,75,22,79,3)
 O(31,55,5,7,0);O(31,55,4,5,s);O(31,55,2,3,0);L(28,52,31,50,3)
 P(s,15,73,22,73,24,80,3,80,4,77);L(4,77,15,74,3);L(4,78,12,78,3);L(18,75,18,79,0)
 P(0,-1,12,4,3,26,3,29,0,43,0,49,7,49,25,42,36,13,38,1,28)
 P(s,1,13,5,5,25,5,29,9,29,26,22,33,12,33,2,26)
 P(s,30,4,41,2,47,9,47,23,41,33,30,32)
 P(0,2,14,6,9,24,9,27,13,22,20,2,20)
 L(5,6,23,6,3);L(3,12,21,12,3);L(3,14,15,14,2);L(3,21,19,21,3)
 L(29,6,41,4,3);L(42,5,46,10,3);L(31,9,31,24,3)
 for(let j=0;j<4;j++){L(35,12+3*j,45,12+3*j,0);L(35,13+3*j,41,13+3*j,2)}
 L(45,24,41,30,3);L(29,10,29,30,0);L(35,24,41,24,0);L(26,8,28,12,3);L(34,27,42,27,0);L(34,28,38,28,3);L(41,1,41,-7,2);L(41,-7,41,-9,3)
 O(17,28,7,9,0);O(17,28,5,7,s);O(17,28,3,5,0);O(17,28,1,2,3)
 L(13,23,16,21,3)
 P(0,-16,30,14,24,16,29,-16,37);L(-15,31,13,26,3);L(-14,33,14,28,s)
 R(-17,30,4,6,0);R(-16,31,3,2,3)
}
function title(){
 start(17)
 // Backlit Berlin, shredded roof lines, flak towers and smouldering skyline.
 for(let i=0;i<80;i++)dot(rand(160),41+rand(63),1)
 oval(40,85,19,37,1)
 for(let j=0;j<6;j++)rect(16+rand(22),59+rand(32),6+rand(20),1+rand(2),0)
 for(let x=0;x<160;x+=3){let y=82+rand(15);rect(x,y,4,124-y,1)}
 for(let x=0;x<160;x+=9){let h=70+rand(28);rect(x,h,8,122-h,0);rect(x,h-3,2,6,0)
  for(let k=h+4;k<114;k+=7)for(let i=1;i<7;i+=3)if(rand(4))rect(x+i,k,1,3,1)}
 for(let x of [10,58,150]){rect(x-4,76,9,39,0);rect(x-5,74,11,3,1);rect(x,54,1,23,1);rect(x-2,63,5,1,1);dot(x,53,3)}
 for(let x=0;x<160;x+=2)rect(x,111+rand(6),2,25,0)
 for(let k=0;k<110;k++)rect(rand(160),122+rand(21),rand(7)+1,1,1)
 rect(0,125,160,1,1);rect(0,130,160,1,1);rect(0,128,160,1,0)
 for(let x of [12,34,61]){
  if(x===34){stamp(x,111,'...33.. ..3333. ...01.. ...331. ..33333333 ..313.. .3333.. .3..13. .3...3. 33...3. 3....13 33...33');continue}
  stamp(x,107,'..33... .3333.. .0110.. ..31... .3323.. .331333333 .331..1 .231... ..31... ..33... .3.13.. .3..3.. .3..3.. 33..13. 3....3. 33...33')
 }
 mech(88,46,1,false)
 for(let [x,y] of [[56,54],[70,60],[64,48]])stamp(x,y,'..2... 2222222 .010..')
 for(let x=14;x<140;x+=19)rect(x,135,8,1,2)
 for(let x of [0,143])for(let i=0;i<3;i++)rect(x,15+i*6,16,3,2)
 logo('WALKER',16,6,122,31,6)
 rect(26,42,108,1,2);rect(68,42,24,1,3)
 save('title')
}
function victory(){
 start(65)
 for(let i=0;i<88;i++){let x=rand(160),y=rand(87);dot(x,y,rand(6)?1:2)}
 for(let [x,y] of [[11,16],[91,14],[132,31],[60,66]]){rect(x-1,y,3,1,2);rect(x,y-2,1,5,2);dot(x,y,3)}
 oval(121,85,26,51,2);oval(121,86,25,50,3)
 for(let j=0;j<8;j++)rect(91+rand(36),60+rand(37),16+rand(18),1+rand(3),2)
 for(let j=0;j<7;j++)rect(97+rand(30),82+rand(29),21+rand(23),1+rand(2),1)
 poly(2,0,86,16,74,30,85,52,66,73,86,97,82,117,105,143,80,159,68,159,135,0,135)
 poly(1,0,84,12,79,26,93,40,85,53,89,63,78,76,98,97,84,116,110,159,80,159,137,0,137)
 for(let x=0;x<160;x+=4){let y=99+rand(13);rect(x,y,4,130-y,0);if(!rand(3))rect(x,y-6,1,7,0);rect(x+1,y+3,1,2,2)}
 rect(0,115,160,29,0)
 for(let j=0;j<70;j++)rect(rand(158),116+rand(26),2+rand(10),1,j%5?1:2)
 poly(0,57,135,83,117,99,115,115,105,139,108,159,96,159,144,61,144)
 line(77,123,107,110,2);line(100,115,129,109,1)
 for(let j=0;j<23;j++){let u=38+Math.sin(j*.31)*7;rect(u-rand(6),117+j,6+rand(7),1,j%4?2:1)}
 mech(104,63,.56,true)
 logo('MISSION',12,9,71,21,0)
 logo('COMPLETE',4,36,87,21,0)
 rect(15,62,63,1,2);rect(37,62,18,1,3)
 save('victory')
}
title();victory()
