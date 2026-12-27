'use strict';
{
const $=i=>document.getElementById(i),C={b:'#1D6DF8',r:'#FA294E',y:'#FDC633',g:'#37C058',o:'#FB8B28'};
const f=h=>{const m=Math.round(h*60),H=m/60|0,M=m%60;return H?(M?`${H}h ${M}m`:`${H}h`):`${M}m`};
const P=(h,r)=>{const a=h/24*2*Math.PI-Math.PI/2;return(300+r*Math.cos(a)).toFixed(2)+' '+(300+r*Math.sin(a)).toFixed(2)};
const arc=(a,b,c,r,w)=>b-a<.02?'':`<path d="M${P(a+.03,r)}A${r} ${r} 0 ${+(b-a>12)} 1 ${P(b-.03,r)}" fill="none" stroke="${c}" stroke-width="${w}"/>`;
const hat=(id,a,b)=>`<defs><pattern id="${id}" width="8" height="8" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="8" height="8" fill="${a}"/><rect width="2.5" height="8" fill="${b}"/></pattern></defs>`;
const now=()=>{const d=new Date;return d.getHours()+d.getMinutes()/60+(d.getSeconds()+d.getMilliseconds()/1e3)/3600};
/* countdown */
const small=matchMedia('(max-width:820px)');let late=null;
const tick=()=>{const l=24-now(),n=l<=3;$('num').textContent=n?'24':l.toFixed(small.matches?2:5);
if(n!==late){late=n;$('line').textContent=n?'hours tomorrow. What are they for?':"hours left today. Most people don't count them.";$('sub').textContent=n?'Today is done. Plan B starts with the hours you have next, then helps you decide what fits.':'Plan B does. It starts with the hours you have, then helps you decide what fits.'}};
tick();setInterval(()=>{if(!document.hidden)tick()},matchMedia('(prefers-reduced-motion:reduce)').matches?36000:70);
/* calculator */
const R=[['Sleep',7.5,C.g],['Work or study',8,C.b],['Travel',1.5,C.r],['Meals and getting ready',3,C.o]];
$('rows').innerHTML=R.map((x,i)=>`<div class="row"><i style="background:${x[2]}"></i><span>${x[0]}</span><div class="st"><button data-i="${i}" data-d="-.5" aria-label="Less ${x[0]}">&minus;</button><output id="o${i}"></output><button data-i="${i}" data-d=".5" aria-label="More ${x[0]}">+</button></div></div>`).join('');
const calc=()=>{const [s,w,t,m]=R.map(x=>x[1]),free=24-s-w-t-m;R.forEach((x,i)=>$('o'+i).textContent=f(x[1]));
const seq=[[s,C.g],[m/3,C.o],[t/2,C.r],[w/2,C.b],[m/3,C.o],[w/2,C.b],[t/2,C.r],[free/2,0],[m/3,C.o],[free/2,0]];let h=0,o=hat('q2','#f1f1f3','#c2c2c9')+`<circle cx="300" cy="300" r="250" fill="none" stroke="url(#q2)" stroke-width="56"/>`,c='';
for(const[d,k]of seq){if(k)c+=arc(h,h+d,k,250,56);h+=d}
$('r2').innerHTML=o+c+`<g text-anchor="middle" font-family="Montserrat,Arial" fill="#000"><text x="300" y="248" font-size="24" font-weight="600" fill="#002DFF">Yours</text><text x="300" y="326" font-size="76" font-weight="800" letter-spacing="-3">${f(free)}</text><text x="300" y="368" font-size="22" font-weight="500" fill="#5c5c62">out of 24</text></g>`;
$('out').textContent=free===0?'Nothing left. Now you know why it feels that way.':free<=2?`${f(free)}. That's all there was, every day.`:`${f(free)} is yours. Decide before someone else does.`;
$('cardn').textContent=f(free);$('r4').innerHTML=hat('q4','#26262c','#4a4a52')+`<circle cx="300" cy="300" r="250" fill="none" stroke="url(#q4)" stroke-width="56"/>`+c};
$('rows').onclick=e=>{const b=e.target.closest('button');if(!b)return;const x=R[b.dataset.i],d=+b.dataset.d,sum=R.reduce((a,r)=>a+r[1],0);if(x[1]+d<0||sum+d>24)return;x[1]+=d;calc()};calc();
/* day */
const D=[[0,7.5,C.g],[7.5,9,C.o],[9,9.5,C.r],[9.5,13.5,C.b],[13.5,14.5,C.o],[14.5,18,C.b],[18,18.5,C.r],[18.5,19.5,C.y],[20,21,C.o]];
const S=[[0,'You start with 24.','Scroll. Spend them the way a normal day does.'],[2,'Sleep takes the first cut.','Seven and a half hours, gone before you wake up. Worth it.'],[7.6,'Then the small things.','Breakfast, a shower, the commute. Nobody plans for them. Everybody pays for them.'],[9.6,'Work is Fixed.',"It won't move, so it goes on the plan first."],[14.5,'Something comes up.','It always does. Flexible tasks make room for it.'],[18.5,'What moved today is still there tomorrow.','Move it and carry on. No guilt.'],[21,'This part is yours.','Most people find out it existed when it is over.'],[23.4,'Your day. Reverse engineered.','Start with the hours. Then decide.']];
let cur=-1;const day=()=>{const t=$('track'),p=Math.min(1,Math.max(0,-t.getBoundingClientRect().top/(t.offsetHeight-innerHeight))),h=p*24;
let o=hat('q3','#17171b','#36363d')+`<circle cx="300" cy="300" r="262" fill="none" stroke="#17171b" stroke-width="42"/>`+arc(0,Math.min(h,23.99),'url(#q3)',262,42);
for(const[a,b,k]of D)if(h>a)o+=arc(a,Math.min(b,h),k,262,42);
o+=`<path d="M${P(h,232)}L${P(h,292)}" stroke="#fff" stroke-width="5" stroke-linecap="round"/>`;$('r3').innerHTML=o;
const m=Math.min(1439,h*60|0),H=m/60|0;$('clock').textContent=p===1?'Midnight':`${H%12||12}:${String(m%60).padStart(2,'0')} ${H<12?'AM':'PM'}`;
let i=S.length-1;while(S[i][0]>h)i--;if(i!==cur){cur=i;const x=i===0?['','This is where they go.','Scroll through a normal day.']:i===S.length-1?['','That was a normal day.','Now try yours.']:S[i];$('sh').textContent=x[1];$('sp').textContent=x[2]}};
addEventListener('scroll',day,{passive:true});addEventListener('resize',()=>{day();tick()});
/* method */
const bar=a=>`<div class="bar">${a.map(([n,k])=>`<u ${k==='h'?'class="hat"':''} style="flex:${n} 1 0;${k==='h'?'':'background:'+k}"></u>`).join('')}</div>`;
$('steps').innerHTML=[['Start with 24','Not with a list. The hours come first, because they are the part you cannot change.',[[24,'#000']]],['Place what is Fixed','Sleep, work, the train. Things that will not move for you.',[[17,C.r],[7,'h']]],['Add what is Flexible','Things you want to do and could move if you had to.',[[17,C.r],[4,C.y],[3,'h']]],['See what is Available','The honest number. Spend it, protect it, or leave it alone.',[[17,'#d9d9de'],[4,'#d9d9de'],[3,'#002DFF']]]].map(([t,p,a])=>`<div>${bar(a)}<h3>${t}</h3><p>${p}</p></div>`).join('');
/* surprise */
const F=[['Gym',1],['Groceries',1],['Call with a friend',1],['Dinner',1.5],['Reading',.5]];let sur=false,mv=new Set;
$('dbar').innerHTML=['r','x','y','h'].map(k=>`<u id="d${k}" ${k==='h'?'class="hat"':`style="background:${k==='x'?'#000':C[k]}"`}></u>`).join('');
const demo=()=>{const fx=F.reduce((a,x,i)=>a+(mv.has(i)?0:x[1]),0),av=24-17-fx-(sur?3:0);for(const[k,n]of[['r',17],['x',sur?3:0],['y',fx],['h',Math.max(0,av)]]){$('d'+k).style.flex=`${n} 1 0`;$('d'+k).style.display=n?'':'none'}
$('state').textContent=av<0?`Over by ${f(-av)}. Something has to move.`:sur?`${av?f(av)+' to spare. ':'It fits. '}Nothing was lost.`:`17h Fixed, ${f(fx)} Flexible, ${f(av)} Available`;$('state').style.color=av<0?'#d3123a':'#000';
$('hit').textContent=sur?'Start again':'Drop in a 3h surprise';
$('flex').innerHTML=F.map((x,i)=>`<button data-i="${i}" aria-pressed="${mv.has(i)}"><i></i><span>${x[0]}, ${f(x[1])}</span><em>${mv.has(i)?'Tomorrow':'Move'}</em></button>`).join('')};
$('hit').onclick=()=>{sur=!sur;mv.clear();demo()};$('flex').onclick=e=>{const b=e.target.closest('button');if(!b)return;const i=+b.dataset.i;mv.has(i)?mv.delete(i):mv.add(i);demo();$('flex').children[i].focus()};demo();
/* invite */
const say=t=>{$('msg').textContent=t};
$('f').onsubmit=async e=>{e.preventDefault();const form=e.target,cfg=window.PLANB_SITE;
if($('website').value){form.reset();say("You're on the list.");return}
$('send').disabled=true;say('Sending...');
try{if(!cfg?.url||!cfg?.key)throw new Error('no config');
const res=await fetch(cfg.url+'/rest/v1/rpc/request_invite',{method:'POST',headers:{apikey:cfg.key,'Content-Type':'application/json'},body:JSON.stringify({p_email:$('email').value.trim(),p_is_adult:$('age').checked})});
if(!res.ok)throw Object.assign(new Error('refused'),{status:res.status});
form.reset();say("You're on the list. We'll email you when your invite is ready.")}
catch(err){say(err.status===400?"That email doesn't look right. Please check it and try again.":"That didn't go through. Please try again in a few minutes.")}
finally{$('send').disabled=false}};
document.querySelectorAll('a[href="#join"],a[href="#method"],a[href="#sci"],#skip').forEach(a=>a.onclick=e=>{e.preventDefault();$(a.hash.slice(1)).scrollIntoView({behavior:matchMedia('(prefers-reduced-motion:reduce)').matches?'auto':'smooth'})});
day();
}
