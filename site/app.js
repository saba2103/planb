'use strict';
{
const $=i=>document.getElementById(i),C={b:'#1D6DF8',r:'#FA3532',v:'#8A4DFF',y:'#FDC633',g:'#37C058',o:'#FB8B28'};
const f=h=>{const m=Math.round(h*60),H=m/60|0,M=m%60;return H?(M?`${H}h ${M}m`:`${H}h`):`${M}m`};
const P=(h,r)=>{const a=h/24*2*Math.PI-Math.PI/2;return(300+r*Math.cos(a)).toFixed(2)+' '+(300+r*Math.sin(a)).toFixed(2)};
const arc=(a,b,c,r,w)=>b-a<.02?'':`<path d="M${P(a+.03,r)}A${r} ${r} 0 ${+(b-a>12)} 1 ${P(b-.03,r)}" fill="none" stroke="${c}" stroke-width="${w}"/>`;
const hat=(id,a,b)=>`<defs><pattern id="${id}" width="8" height="8" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="8" height="8" fill="${a}"/><rect width="2.5" height="8" fill="${b}"/></pattern></defs>`;
const now=()=>{const d=new Date;return d.getHours()+d.getMinutes()/60+(d.getSeconds()+d.getMilliseconds()/1e3)/3600};
/* countdown */
const small=matchMedia('(max-width:820px)');let late=null;
const tick=()=>{const l=24-now(),n=l<=3;$('num').textContent=n?'24':l.toFixed(small.matches?2:5);
if(n!==late){late=n;$('line').textContent=n?'hours tomorrow. What are they for?':"hours left today. Most people don't count them."}};
tick();setInterval(()=>{if(!document.hidden)tick()},matchMedia('(prefers-reduced-motion:reduce)').matches?36000:70);
/* calculator */
const R=[['Sleep',7.5,C.g],['Work or study',8,C.b],['Travel',1.5,C.v],['Meals and getting ready',3,C.o]];
$('rows').innerHTML=R.map((x,i)=>`<div class="row"><i style="background:${x[2]}"></i><span>${x[0]}</span><div class="st"><button data-i="${i}" data-d="-.5" aria-label="Less ${x[0]}">&minus;</button><output id="o${i}"></output><button data-i="${i}" data-d=".5" aria-label="More ${x[0]}">+</button></div></div>`).join('');
let yours='';let segs=[],sum='';const calc=()=>{const [s,w,t,m]=R.map(x=>x[1]),free=24-s-w-t-m;R.forEach((x,i)=>$('o'+i).textContent=f(x[1]));
const seq=[[s,C.g],[m/3,C.o],[t/2,C.v],[w/2,C.b],[m/3,C.o],[w/2,C.b],[t/2,C.v],[free/2,0],[m/3,C.o],[free/2,0]];segs=[];sum=f(free);let h=0,o=hat('q2','#f1f1f3','#c2c2c9')+`<circle cx="300" cy="300" r="250" fill="none" stroke="url(#q2)" stroke-width="56"/>`,c='';
for(const[d,k]of seq){segs.push([h,h+d,k]);if(k)c+=arc(h,h+d,k,250,56);h+=d}
$('r2').innerHTML=o+c+`<g text-anchor="middle" font-family="Montserrat,Arial" fill="#000"><text x="300" y="248" font-size="24" font-weight="600" fill="#002DFF">Yours</text><text x="300" y="326" font-size="76" font-weight="800" letter-spacing="-3">${f(free)}</text><text x="300" y="368" font-size="22" font-weight="500" fill="#5c5c62">out of 24</text></g>`;
$('out').textContent=free===0?'Nothing left. Now you know why it feels that way.':free<=2?`${f(free)}. That's all there was, every day.`:`${f(free)} is yours. Decide before someone else does.`;
$('cardn').textContent=f(free);yours=free?`${f(free)} is yours.`:'Nothing left.';if($('bar').classList.contains('on'))$('barn').textContent=yours;$('r4').innerHTML=hat('q4','#26262c','#4a4a52')+`<circle cx="300" cy="300" r="250" fill="none" stroke="url(#q4)" stroke-width="56"/>`+c};
$('rows').onclick=e=>{const b=e.target.closest('button');if(!b)return;const x=R[b.dataset.i],d=+b.dataset.d,sum=R.reduce((a,r)=>a+r[1],0);if(x[1]+d<0||sum+d>24)return;x[1]+=d;calc()};calc();
/* day */
const D=[[0,7.5,C.g],[7.5,9,C.o],[9,9.5,C.v],[9.5,13.5,C.b],[13.5,14.5,C.o],[14.5,18.5,C.b],[18.5,19,C.v],[21,22,C.o]];
const S=[[0,'You start with 24.','Scroll. Spend them the way a normal day does.'],[1.5,'Sleep takes the first cut.','Seven and a half hours, gone before you wake up. Worth it.'],[7.5,'Then the small things.','Breakfast, a shower, the commute. Nobody plans for them. Everybody pays for them.'],[9.5,'Work is Fixed.',"It won't move, so it goes on the plan first."],[14.5,'Something comes up.','It always does. Flexible tasks make room for it.'],[19,'This part is yours.','Most people find out it existed when it is over.']];
let cur=-1,swap;const day=()=>{const t=$('track'),p=Math.min(1,Math.max(0,-t.getBoundingClientRect().top/(t.offsetHeight-innerHeight))),h=p*24;
let o=hat('q3','#17171b','#36363d')+`<circle cx="300" cy="300" r="262" fill="none" stroke="#17171b" stroke-width="42"/>`+arc(0,Math.min(h,23.99),'url(#q3)',262,42);
for(const[a,b,k]of D)if(h>a)o+=arc(a,Math.min(b,h),k,262,42);
o+=`<path d="M${P(h,232)}L${P(h,292)}" stroke="#fff" stroke-width="5" stroke-linecap="round"/>`;$('r3').innerHTML=o;
const m=Math.min(1439,h*60|0),H=m/60|0;$('clock').textContent=p===1||m===0?'Midnight':`${H%12||12}:${String(m%60).padStart(2,'0')} ${H<12?'AM':'PM'}`;
let i=S.length-1;while(S[i][0]>h)i--;if(i!==cur){cur=i;const x=S[i],put=()=>{$('sh').textContent=S[cur][1];$('sp').textContent=S[cur][2];$('scene').classList.remove('sw')};if($('sh').textContent){$('scene').classList.add('sw');clearTimeout(swap);swap=setTimeout(put,160)}else put()}};
const calm=matchMedia('(prefers-reduced-motion:reduce)');
/* ring: from the dark section to the calculator. Both rings hold the same ten parts, so every edge can slide. */
const FROM=[[0,7.5,C.g],[7.5,9,C.o],[9,9.5,C.v],[9.5,13.5,C.b],[13.5,14.5,C.o],[14.5,18.5,C.b],[18.5,19,C.v],[19,21,0],[21,22,C.o],[22,24,0]];
const mix=(a,b,p)=>a+(b-a)*p,hue=(a,b,p)=>`rgb(${a.map((v,i)=>mix(v,b[i],p)|0)})`,ease=p=>p*p*(3-2*p),part=(p,a,b)=>Math.min(1,Math.max(0,(p-a)/(b-a)));
const fly=()=>{const A=$('r3').getBoundingClientRect(),B=$('r2').getBoundingClientRect(),gone=-$('stick').getBoundingClientRect().top,ay=A.top+A.height/2+gone,by=B.top+B.height/2;
const left=Math.max(1,Math.min(by-(ay-gone),$('h2').getBoundingClientRect().top+gone)),p=calm.matches?+(gone>0):part(gone/left,0,1),mid=p>0&&p<1;
$('r3').style.visibility=p>0&&!calm.matches?'hidden':'';$('r2').style.visibility=p<1&&!calm.matches?'hidden':'';$('fly').style.visibility=mid?'visible':'hidden';
$('scene').style.opacity=calm.matches?1:1-part(p,0,.22);$('h2').style.setProperty('--in',calm.matches?1:part(p,small.matches?.92:.65,small.matches?1:.95).toFixed(3));
if(!mid)return;
const e=ease(p),w=mix(A.width,B.width,e),x=mix(A.left+A.width/2,B.left+B.width/2,e),y=mix(ay-gone,by,p),r=mix(262,250,e),t=mix(42,56,e),bg=hue([23,23,27],[241,241,243],e),ln=hue([54,54,61],[194,194,201],e);
$('fly').style.transform=`translate(${x-w/2}px,${y-w/2}px) scale(${w/600})`;
$('fly').innerHTML=hat('q5',bg,ln)+`<circle cx="300" cy="300" r="${r}" fill="none" stroke="url(#q5)" stroke-width="${t}"/>`+FROM.map((s,i)=>s[2]?arc(mix(s[0],segs[i][0],e),mix(s[1],segs[i][1],e),s[2],r,t):'').join('')+`<path d="M300 ${300-r-30}L300 ${300-r+30}" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity="${1-part(p,0,.3)}"/><g opacity="${part(p,.7,1)}" text-anchor="middle" font-family="Montserrat,Arial" fill="#000"><text x="300" y="248" font-size="24" font-weight="600" fill="#002DFF">Yours</text><text x="300" y="326" font-size="76" font-weight="800" letter-spacing="-3">${sum}</text><text x="300" y="368" font-size="22" font-weight="500" fill="#5c5c62">out of 24</text></g>`};
addEventListener('scroll',()=>{day();fly()},{passive:true});addEventListener('resize',()=>{day();fly();tick()});
/* smooth scrolling: the wheel sets a target and the page eases to it. Touch, keys and the scrollbar stay the browser's own. */
let goal=0,at=0,then=0,going=false;const stop=()=>{going=false};
const glide=n=>{if(!going)return;if(Math.abs(scrollY-at)>2){stop();return}at+=(goal-at)*(1-Math.exp(-Math.min(50,n-then)/110));then=n;if(Math.abs(goal-at)<.5)at=goal;scrollTo(0,at);if(at===goal){stop();return}at=Math.abs(scrollY-at)>2?scrollY:at;requestAnimationFrame(glide)};
const go=y=>{goal=Math.max(0,Math.min(document.documentElement.scrollHeight-innerHeight,y));if(calm.matches){scrollTo(0,goal);return}if(!going){going=true;at=scrollY;then=performance.now();requestAnimationFrame(glide)}};
addEventListener('wheel',e=>{if(e.ctrlKey||e.metaKey||e.shiftKey||calm.matches||Math.abs(e.deltaX)>Math.abs(e.deltaY))return;e.preventDefault();go((going?goal:scrollY)+e.deltaY*[1,33,innerHeight][e.deltaMode])},{passive:false});
['touchstart','pointerdown','keydown'].forEach(k=>addEventListener(k,stop,{passive:true}));
/* method */
const bar=a=>`<div class="bar">${a.map(([n,k])=>`<u ${k==='h'?'class="hat"':''} style="flex:${n} 1 0;${k==='h'?'':'background:'+k}"></u>`).join('')}</div>`;
const leg=a=>`<div class="lg">${a.map(([k,t])=>`<span><i ${k==='h'?'class="hat"':`style="background:${k}"`}></i>${t}</span>`).join('')}</div>`;
$('steps').innerHTML=[['Start with 24','Not with a list. The hours come first, because they are the part you cannot change.',[[24,'#000']],[['#000','24h']]],['Place what is Fixed','Sleep, work, the train. Things that will not move for you.',[[17,C.r],[7,'h']],[[C.r,'17h Fixed']]],['Add what is Flexible','Things you want to do and could move if you had to.',[[17,C.r],[4,C.y],[3,'h']],[[C.r,'17h'],[C.y,'4h Flexible']]],['See what is Available','The honest number. Spend it, protect it, or leave it alone.',[[17,C.r],[4,C.y],[3,'h']],[[C.r,'17h'],[C.y,'4h'],['h','3h Available']]]].map(([t,p,a,l])=>`<div>${bar(a)}${leg(l)}<h3>${t}</h3><p>${p}</p></div>`).join('');
/* surprise */
const F=[['Gym',1],['Groceries',1],['Call with a friend',1],['Dinner',1.5],['Reading',.5]];let sur=false,mv=new Set;
$('dbar').innerHTML=['r','x','y','h'].map(k=>`<u id="d${k}" ${k==='h'?'class="hat"':`style="background:${k==='x'?'#000':C[k]}"`}></u>`).join('');
const demo=()=>{const fx=F.reduce((a,x,i)=>a+(mv.has(i)?0:x[1]),0),av=24-17-fx-(sur?3:0);for(const[k,n]of[['r',17],['x',sur?3:0],['y',fx],['h',Math.max(0,av)]]){$('d'+k).style.flex=`${n} 1 0`;$('d'+k).style.display=n?'':'none'}
$('state').textContent=av<0?`Over by ${f(-av)}. Something has to move.`:sur?`${av?f(av)+' to spare. ':'It fits. '}Nothing was lost.`:`${f(av)} Available`;$('dlg').innerHTML=leg([[C.r,'17h Fixed'],...(sur?[['#000','3h surprise']]:[]),...(fx?[[C.y,f(fx)+' Flexible']]:[]),...(av>0?[['h',f(av)+' Available']]:[])]);$('state').style.color=av<0?'#d3123a':'#000';
$('hit').textContent=sur?'Start again':'Drop in a 3h surprise';
$('flex').innerHTML=F.map((x,i)=>`<button data-i="${i}" aria-pressed="${mv.has(i)}"><i></i><span>${x[0]}, ${f(x[1])}</span><em>${mv.has(i)?'Tomorrow':'Move'}</em></button>`).join('')};
$('hit').onclick=()=>{sur=!sur;mv.clear();demo()};$('flex').onclick=e=>{const b=e.target.closest('button');if(!b)return;const i=+b.dataset.i;mv.has(i)?mv.delete(i):mv.add(i);demo();$('flex').children[i].focus()};demo();
/* invite */
const say=t=>{$('msg').textContent=t};
$('f').onsubmit=async e=>{e.preventDefault();const form=e.target,cfg=window.PLANB_SITE;
const done=()=>{form.reset();say('');$('ask').hidden=true;$('done').hidden=false;$('doneh').focus({preventScroll:true});$('join').scrollIntoView();bars()};
if($('website').value){done();return}
$('send').disabled=true;say('Sending...');
try{if(!cfg?.url||!cfg?.key)throw new Error('no config');
const res=await fetch(cfg.url+'/rest/v1/rpc/request_invite',{method:'POST',headers:{apikey:cfg.key,'Content-Type':'application/json'},body:JSON.stringify({p_email:$('email').value.trim(),p_is_adult:$('age').checked})});
if(!res.ok)throw Object.assign(new Error('refused'),{status:res.status});
done()}
catch(err){say(err.status===400?"That email doesn't look right. Please check it and try again.":"That didn't go through. Please try again in a few minutes.")}
finally{$('send').disabled=false}};
/* the card as a picture; it only holds the free hours, never the email */
const card=async()=>{await Promise.all(['800 100px Montserrat','700 40px Montserrat','500 34px Montserrat'].map(x=>document.fonts.load(x)));
const c=document.createElement('canvas'),x=c.getContext('2d');c.width=1200;c.height=757;x.fillStyle='#0b0b0e';x.fillRect(0,0,1200,757);
const s=$('r4').cloneNode(true),im=new Image;s.setAttribute('xmlns','http://www.w3.org/2000/svg');s.setAttribute('width',936);s.setAttribute('height',936);
im.src='data:image/svg+xml,'+encodeURIComponent(s.outerHTML);await im.decode();x.drawImage(im,432,-166);
x.fillStyle='#fff';x.font='700 44px Montserrat';x.fillText('Plan B',66,104);x.font='800 112px Montserrat';x.fillText($('cardn').textContent,62,634);
x.fillStyle='#c9c9d0';x.font='500 32px Montserrat';x.fillText('a day, spent on purpose',66,690);return new Promise(r=>c.toBlob(r,'image/png'))};
$('share').onclick=async()=>{try{const file=new File([await card()],'planb-card.png',{type:'image/png'});
if(navigator.canShare?.({files:[file]})&&matchMedia('(pointer:coarse)').matches){await navigator.share({files:[file],text:`${$('cardn').textContent} a day, spent on purpose. ${location.origin}`});return}
const a=document.createElement('a');a.href=URL.createObjectURL(file);a.download=file.name;a.click();setTimeout(()=>URL.revokeObjectURL(a.href),6e4);$('shmsg').textContent='Saved as a picture. Your email is never on the card.'}
catch(e){if(e.name!=='AbortError')$('shmsg').textContent="The picture didn't work. A screenshot of the card will do."}};
/* phone: the invite button follows, except on the first screen and the form */
const bars=()=>{const j=$('join').getBoundingClientRect(),e=document.activeElement===$('email');$('barn').textContent=$('h2').getBoundingClientRect().top>innerHeight/2?'Plan B':yours;$('bar').classList.toggle('on',scrollY>innerHeight*.9&&!e&&!(j.top<innerHeight*.8)&&$('done').hidden)};
addEventListener('scroll',bars,{passive:true});addEventListener('resize',bars);bars();
document.querySelectorAll('a[href^="#"]').forEach(a=>a.onclick=e=>{e.preventDefault();go(scrollY+$(a.hash.slice(1)).getBoundingClientRect().top)});
day();fly();
}
