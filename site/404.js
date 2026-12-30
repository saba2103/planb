// The 25th hour: the 404 page. The 0 is a 24-hour dial; dragging it backwards fits everything into a real day.
{
const $=s=>document.querySelector(s),cv=$('#c'),g=cv.getContext('2d'),say=[...document.querySelectorAll('.say>div')],act=$('#act'),alt=$('#alt');
const still=matchMedia('(prefers-reduced-motion:reduce)');
const TAU=Math.PI*2,INK='#08080A',BLUE='#002DFF',RED='#FA3532',YEL='#FDC633';
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),mix=(a,b,t)=>a+(b-a)*t,smooth=t=>(t=clamp(t,0,1),t*t*(3-2*t));
const F=(w,s)=>w+' '+s+'px Montserrat,Avenir,Arial,sans-serif';

// ---- one ordinary day, in hours ----
const fixed=[[0,6.5,'Sleep'],[7,8,''],[8.75,9.5,''],[9.5,17.5,'Work'],[17.5,18.25,''],[22.5,24,'']];
const free=[[6.5,7],[8,8.75],[18.25,22.5]];
// what people save for the extra hour: name, start, end, resting place (wide, tall) in dial radii
const wishes=[
 ['Do nothing',8,8.5,[-2.72,.12],[-.78,1.74]],
 ['Go for a run',18.25,19,[-2.25,-.86],[-.74,-1.56]],
 ['Cook something real',19.25,20.25,[-1.86,.86],[.5,1.74]],
 ['Call Mum',20.5,21,[1.78,-.84],[.86,-1.3]],
 ['Learn Spanish',21,21.5,[2.6,-.12],[.72,-1.72]],
 ['Read 20 pages',22,22.5,[1.95,.84],[-.66,1.33]]
].map(([name,s,e,wide,tall],i)=>({name,s,e,wide,tall,i,x:0,y:0,vx:0,vy:0,a:0,u:1}));

let W,H,D,R,cx,cy,tall,side,bs,top0,bot,diag,stripes;
function size(){
 D=Math.min(devicePixelRatio||1,2);W=innerWidth;H=innerHeight;cv.width=W*D;cv.height=H*D;
 top0=$('header').offsetHeight;bot=$('footer').offsetTop;
 side=H<=520&&W>=640;if(side){top0=0;bot=H}
 const h=bot-top0;tall=side||W<h*1.35;
 R=tall?Math.min(W*(side?.15:.335),h*.262):Math.min(h*.4,W/7.1);
 bs=clamp(R*.1,10,16);cx=side?W*.74:W/2;cy=top0+h/2+(tall?0:R*.06);diag=Math.hypot(W,H);
 const p=document.createElement('canvas'),n=p.width=p.height=12*D,q=p.getContext('2d');
 q.fillStyle='#F0F0F2';q.fillRect(0,0,n,n);q.strokeStyle='#B9B9C1';q.lineWidth=2.4*D;
 for(const o of[-n,0,n]){q.beginPath();q.moveTo(o-2,n+2);q.lineTo(o+n+2,-2);q.stroke()}
 stripes=g.createPattern(p,'repeat');stripes.setTransform(new DOMMatrix().scale(1/D));
}
addEventListener('resize',size);
const ro=new ResizeObserver(()=>W&&size());ro.observe($('header'));ro.observe($('footer'));

// ---- state ----
let h=0,goal=null,auto=null,intro=true,stage=0,spin=0,seen=0,pointer=null,lastTouch=0,now0=performance.now();
const extra=()=>smooth(h-24);                           // 1 = the 25th hour is open
const ang=t=>t/(24+extra())*TAU-Math.PI/2;
const clock=t=>{const m=Math.round(t*60);return String(Math.floor(m/60)).padStart(2,'0')+':'+String(m%60).padStart(2,'0')};

// a block that can be flat (k=0) or bent into the ring (k=1)
function block(x,y,rot,len,thick,k,rad,fill){
 const r=Math.min(7,len/2.4,thick/2.4),L=len/2-r,T=thick/2-r,c=k/rad,n=Math.max(2,Math.ceil(len/14*k)+1);
 g.save();g.translate(x,y);g.rotate(rot);g.beginPath();
 const pt=(s,o)=>{const f=s*c,X=c>1e-5?Math.sin(f)/c:s,Y=c>1e-5?(1-Math.cos(f))/c:0;g.lineTo(X-o*Math.sin(f),Y+o*Math.cos(f))};
 for(let i=0;i<=n;i++)pt(mix(-L,L,i/n),-T);
 for(let i=n;i>=0;i--)pt(mix(-L,L,i/n),T);
 g.closePath();g.fillStyle=g.strokeStyle=fill;g.lineJoin='round';g.lineWidth=2*r;g.fill();g.stroke();g.restore();
}
function seg(a,b,fill,push=0,tilt=0){
 const A=ang(a),B=ang(b),m=(A+B)/2,rm=R*.85,rr=rm+push,len=(B-A)*rm-3;
 if(len<2)return;
 block(cx+Math.cos(m)*rr,cy+Math.sin(m)*rr,m+Math.PI/2+tilt,len,R*.3,1,rm,fill);
}
const slot=w=>{const m=(ang(w.s)+ang(w.e))/2;return{x:cx+Math.cos(m)*R*.85,y:cy+Math.sin(m)*R*.85,a:m+Math.PI/2,L:(ang(w.e)-ang(w.s))*R*.85-3}};
const flat=w=>{g.font=F(700,bs);return{L:g.measureText(w.name).width+bs*2.1,T:bs*2.8}};

function step(dt,t){
 // move the hand
 const was=h;
 if(auto){auto.t+=dt;const q=clamp(auto.t/auto.d,0,1);h=mix(auto.a,auto.b,auto.f(q));if(q===1){auto=null;intro=false;goal=h}}
 else if(goal!==null){goal=clamp(goal+spin*dt,0,25);spin*=Math.exp(-dt*4);if(!pointer&&goal<.7)goal=Math.max(0,goal-dt*2);h+=(goal-h)*(still.matches?1:1-Math.exp(-dt*16));if(Math.abs(goal-h)<.002)h=goal}
 if(h>=24.98)seen+=dt;else if(h<24)seen=0;
 // the blocks
 for(const w of wishes){
  const s=slot(w),down=h<=w.s+(w.e-w.s)/2,wasDown=was<=w.s+(w.e-w.s)/2;
  if(wasDown&&!down){const o=s.a-Math.PI/2;w.x=s.x;w.y=s.y;w.vx=Math.cos(o)*R*3;w.vy=Math.sin(o)*R*3;w.loose=t}
  if(!wasDown&&down&&!intro){lastHit={w,t};navigator.vibrate&&pointer&&navigator.vibrate(12)}
  w.u=still.matches?+down:clamp(w.u+(down?dt/.55:-dt/.45),0,1);
  const home=tall?w.tall:w.wide,f=flat(w);
  const hx=clamp(cx+home[0]*R,f.L/2+6,W-f.L/2-6),hy=clamp(cy+home[1]*R,top0+f.T/2,bot-f.T/2-R*.04);
  if(still.matches){w.x=hx;w.y=hy;w.a=(w.i%2?1:-1)*.04;continue}
  if(pointer&&pointer.w===w){w.vx+=((pointer.x-w.x)*90-w.vx*14)*dt;w.vy+=((pointer.y-w.y)*90-w.vy*14)*dt}
  else{
   const n=w.i*2.1,sway=tall?.035:.09;
   w.vx+=((hx+Math.sin(t*.5+n)*R*sway-w.x)*2.6-w.vx*1.5)*dt;
   w.vy+=((hy+Math.cos(t*.63+n)*R*sway-w.y)*2.6-w.vy*1.5)*dt;
  }
  w.x+=w.vx*dt;w.y+=w.vy*dt;
  w.a+=(Math.sin(t*.4+n2(w))*(tall?.05:.13)+clamp(w.vx/1600,-.5,.5)-w.a)*dt*3;
  if(!down&&!(t-w.loose<1.8)){ // it bounces off the day: no room while the 25th hour is open
   const ca=Math.cos(w.a),sa=Math.sin(w.a),l=clamp((cx-w.x)*ca+(cy-w.y)*sa,-f.L/2+f.T/2,f.L/2-f.T/2);
   const px=w.x+ca*l-cx,py=w.y+sa*l-cy,d=Math.hypot(px,py)||1,min=R*1.08+f.T/2;
   if(d<min){const nx=px/d,ny=py/d,v=w.vx*nx+w.vy*ny;w.x+=nx*(min-d)*.5;w.y+=ny*(min-d)*.5;if(v<0){w.vx-=1.7*v*nx;w.vy-=1.7*v*ny}}
   if(w.x<20&&w.vx<0||w.x>W-20&&w.vx>0)w.vx*=-.7;
   if(w.y<10&&w.vy<0||w.y>H-20&&w.vy>0)w.vy*=-.7;
  }
 }
 // floating blocks nudge each other apart, so every name stays readable
 for(const a of wishes)for(const b of wishes)if(a.i<b.i&&a.u===0&&b.u===0){
  const A=flat(a),B=flat(b),dx=b.x-a.x,dy=b.y-a.y,ox=(A.L+B.L)/2+6-Math.abs(dx),oy=A.T*1.12-Math.abs(dy);
  if(ox>0&&oy>0){const k=dt*30;if(ox<oy){const q=ox*k*Math.sign(dx||1);a.vx-=q;b.vx+=q}else{const q=oy*k*Math.sign(dy||1);a.vy-=q;b.vy+=q}}
 }
 const st=intro?0:h<=.01?2:h<24?1:0;if(st!==stage)setStage(st);
}
const n2=w=>w.i*1.7;let lastHit=null;

function setStage(s){
 stage=s;say.forEach((d,i)=>d.classList.toggle('on',i===s));
 act.className=s===2?'':'main';alt.className=s===2?'home main':'home';
 act.textContent=s===2?'Break it again':'Rewind the day';
}
function aria(){const v=Math.round(h*2)/2;if(+cv.getAttribute('aria-valuenow')!==v){cv.setAttribute('aria-valuenow',v);cv.setAttribute('aria-valuetext',v>24?clock(v)+', an hour that does not exist':clock(v)+(v===0?', everything fits':''))}}

function draw(t){
 g.setTransform(D,0,0,D,0,0);g.fillStyle=INK;g.fillRect(0,0,W,H);
 const e=extra(),p=clamp((24-h)/24,0,1),lit=intro?0:p;
 // the real day floods back in
 if(lit>0){g.fillStyle=BLUE;g.beginPath();g.arc(cx,cy,R*1.0+Math.pow(lit,1.5)*diag*.75,0,TAU);g.fill()}
 // the two fours
 const away=smooth((lit-.25)/.7);
 g.fillStyle='#fff';g.textAlign='center';g.textBaseline='alphabetic';
 const wob=still.matches?0:Math.sin(t*.7)*R*.02*e;
 const fs=(tall?1.75:2.1)*R/.7,off=tall?[R*.98,R*1.02]:[R*2.13,0];
 if(away<1){g.font=F(900,fs);const cap=fs*.35,dx=side?0:away*W*(tall?.95:.62),dy=side?away*H:0;
  g.fillText('4',cx-off[0]-dx,cy-off[1]+cap+wob-dy);g.fillText('4',cx+off[0]+dx,cy+off[1]+cap-wob+dy)}
 // the zero
 g.fillStyle=INK;g.beginPath();g.arc(cx,cy,R*1.07,0,TAU);g.fill();
 free.forEach(s=>seg(s[0],s[1],stripes));
 fixed.forEach(s=>seg(s[0],s[1],RED));
 g.fillStyle='#000';g.textBaseline='middle';g.font=F(700,clamp(R*.085,9,20));
 fixed.forEach(s=>{if(s[2]){const m=(ang(s[0])+ang(s[1]))/2;g.fillText(s[2],cx+Math.cos(m)*R*.85,cy+Math.sin(m)*R*.85)}});
 g.fillStyle='rgba(255,255,255,.62)';g.font=F(600,clamp(R*.07,9,16));
 if(stage!==2)[6,12,18,24].forEach(n=>{const a=ang(n);g.fillText(n,cx+Math.cos(a)*R*.6,cy+Math.sin(a)*R*.6)});
 if(e>.01){const j=still.matches?0:Math.sin(t*2.3)*R*.018,push=e*R*.3+j;
  // 25 is drawn as an extra slice, pushed out of the circle
  const A=ang(24),B=ang(24)+(TAU-(ang(24)+Math.PI/2)),mid=(A+B)/2-e*.13,rm=R*.85,len=(B-A)*rm-3;
  if(len>2){block(cx+Math.cos(mid)*(rm+push),cy+Math.sin(mid)*(rm+push),mid+Math.PI/2+(still.matches?0:Math.sin(t*1.7)*.05*e),len,R*.3,1,rm,stripes);
  if(e>.9){g.save();g.translate(cx+Math.cos(mid)*(rm+push),cy+Math.sin(mid)*(rm+push));g.rotate(mid+Math.PI/2);g.fillStyle='#000';g.font=F(800,clamp(R*.085,9,20));g.fillText('25',0,0);g.restore()}}
 }
 // the blocks
 for(const w of wishes){const s=slot(w),f=flat(w),u=smooth(w.u);let da=(s.a-w.a+Math.PI)%TAU;if(da<0)da+=TAU;da-=Math.PI;
  const arc=Math.sin(u*Math.PI)*R*.16;
  block(mix(w.x,s.x,u),mix(w.y,s.y,u)-arc,w.a+da*u,mix(f.L,s.L,u),mix(f.T,R*.3,u),u,R*.85,YEL);
  if(u<.45){g.save();g.globalAlpha=1-u/.45;g.translate(mix(w.x,s.x,u),mix(w.y,s.y,u)-arc);g.rotate(w.a+da*u);g.fillStyle='#000';g.font=F(700,bs);g.fillText(w.name,0,1);g.restore()}
  if(u>.8&&!tall&&!intro&&lit>.05){const m=s.a-Math.PI/2,x=cx+Math.cos(m)*R*1.17,left=Math.cos(m)<0;
   g.globalAlpha=(u-.8)/.2*smooth((away-.6)/.4);g.textAlign=left?'right':'left';g.fillStyle='#fff';g.font=F(600,clamp(R*.07,14,18));
   g.fillText(left?w.name+'  '+clock(w.s):clock(w.s)+'  '+w.name,x+(left?-6:6),cy+Math.sin(m)*R*1.17);g.globalAlpha=1;g.textAlign='center'}
 }
 // the hand
 const a=ang(h),hint=stage===0&&!pointer&&!intro?1:0,k=clamp(R*.13,15,24),kx=cx+Math.cos(a)*R*1.2,ky=cy+Math.sin(a)*R*1.2;
 g.strokeStyle=INK;g.lineWidth=9;g.lineCap='round';g.beginPath();g.moveTo(cx+Math.cos(a)*R*.7,cy+Math.sin(a)*R*.7);g.lineTo(kx,ky);g.stroke();
 g.strokeStyle='#fff';g.lineWidth=4;g.stroke();
 if(hint&&!still.matches){const q=(t*.7)%1;g.globalAlpha=(1-q)*.7;g.lineWidth=2;g.beginPath();g.arc(kx,ky,k+q*k*1.1,0,TAU);g.stroke();g.globalAlpha=1}
 g.fillStyle=INK;g.beginPath();g.arc(kx,ky,k+3,0,TAU);g.fill();g.fillStyle='#fff';g.beginPath();g.arc(kx,ky,k,0,TAU);g.fill();
 g.save();g.translate(kx,ky);g.rotate(a+Math.PI/2);g.fillStyle=BLUE;
 for(const o of[-.52,.06]){g.beginPath();g.moveTo(o*k,0);g.lineTo((o+.5)*k,-.4*k);g.lineTo((o+.5)*k,.4*k);g.fill()}g.restore();
 // the middle of the zero
 let big=clock(h),small='';
 if(stage===2){const d=new Date(),end=new Date(d.getFullYear(),d.getMonth(),d.getDate()+1);big=((end-d)/36e5).toFixed(5);small='hours left today'}
 else if(h>=24.98&&!intro)small=Math.floor(seen)+(Math.floor(seen)===1?' second in':' seconds in');
 else if(!intro&&lastHit&&t-lastHit.t<1.4&&h<24)small=lastHit.w.name+' fits';
 else if(!intro)small=h>24?'not a real time':'going backwards';
 g.fillStyle='#fff';g.font=F(800,R*(stage===2?.215:.31));
 const cw=g.measureText('0').width,wd=[...big].map(c=>/\d/.test(c)?cw:cw*.5),tot=wd.reduce((x,y)=>x+y,0);let x=cx-tot/2;
 [...big].forEach((c,i)=>{g.fillText(c,x+wd[i]/2,cy-R*.03);x+=wd[i]});
 g.font=F(600,clamp(R*.09,10,17));g.fillText(small,cx,cy+R*.2,R*1.08);
}

// ---- hands on ----
const at=ev=>({x:ev.clientX,y:ev.clientY});
cv.addEventListener('pointerdown',ev=>{
 if(intro)return;const q=at(ev);cv.setPointerCapture(ev.pointerId);cv.classList.add('hold');
 const ha=ang(h),onKnob=Math.hypot(q.x-cx-Math.cos(ha)*R*1.2,q.y-cy-Math.sin(ha)*R*1.2)<34;
 const w=onKnob?undefined:wishes.findLast(w=>{if(w.u>0)return false;const f=flat(w),c=Math.cos(-w.a),s=Math.sin(-w.a),dx=q.x-w.x,dy=q.y-w.y;return Math.abs(dx*c-dy*s)<f.L/2+6&&Math.abs(dx*s+dy*c)<f.T/2+6});
 pointer={...q,w,a:Math.atan2(q.y-cy,q.x-cx),t:ev.timeStamp};if(!w){auto=null;goal=h;spin=0}
});
cv.addEventListener('pointermove',ev=>{
 if(!pointer)return;const q=at(ev);
 if(!pointer.w){
  let d;const near=Math.hypot(q.x-cx,q.y-cy);
  if(near<R*.25)d=0;else{const a=Math.atan2(q.y-cy,q.x-cx);d=a-pointer.a;if(d>Math.PI)d-=TAU;if(d<-Math.PI)d+=TAU;pointer.a=a}
  const dh=d*25/TAU,dt=Math.max(.008,(ev.timeStamp-pointer.t)/1e3);goal=clamp(goal+dh,0,25);spin=mix(spin,dh/dt,.3);pointer.t=ev.timeStamp;
 }
 pointer.x=q.x;pointer.y=q.y;
});
const up=()=>{if(pointer&&!pointer.w)spin=clamp(spin,-30,30);pointer=null;cv.classList.remove('hold')};
cv.addEventListener('pointerup',up);cv.addEventListener('pointercancel',up);
addEventListener('wheel',ev=>{if(intro)return;auto=null;spin=0;goal=clamp((goal??h)-clamp(ev.deltaY,-120,120)*.008,0,25)},{passive:true});
cv.addEventListener('keydown',ev=>{const m={ArrowLeft:-.5,ArrowDown:-.5,ArrowRight:.5,ArrowUp:.5,PageDown:-3,PageUp:3,Home:-25,End:25}[ev.key];if(m===undefined||intro)return;ev.preventDefault();auto=null;spin=0;goal=clamp((goal??h)+m,0,25)});
const ease=q=>q<.5?2*q*q:1-Math.pow(-2*q+2,2)/2;
const run=(to,d)=>{spin=0;if(still.matches){auto=null;goal=to;return}auto={a:h,b:to,t:0,d,f:ease}};
act.onclick=()=>{if(intro)return;stage===2?run(25,1.8):run(0,Math.max(1.2,h/25*7))};

// ---- start: the day plays forwards, runs past midnight, and breaks ----
let last=0;
function frame(ms){const t=ms/1e3,dt=Math.min(.033,t-last||.016);last=t;step(dt,t);aria();draw(t);requestAnimationFrame(frame)}
const start=()=>{size();if(still.matches){h=goal=25;intro=false}else auto={a:6,b:25,t:0,d:1.9,f:q=>1-Math.pow(1-q,2.6)};requestAnimationFrame(frame)};
Promise.race([Promise.all([document.fonts.load('900 40px Montserrat','4'),document.fonts.load('600 16px Montserrat','a')]),new Promise(r=>setTimeout(r,800))]).then(start,start);
document.fonts.ready.then(()=>W&&size());
}
