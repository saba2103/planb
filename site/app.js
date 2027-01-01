'use strict';
{
const $=i=>document.getElementById(i);
const CALM=matchMedia('(prefers-reduced-motion:reduce)').matches;
if(CALM)document.documentElement.classList.add('still');
const COL={sleep:'#37C058',work:'#1D6DF8',meal:'#FB8B28',gym:'#FDC633',travel:'var(--travel)',client:'#FA3532',free:0};
const now=()=>{const d=new Date;return d.getHours()+d.getMinutes()/60+(d.getSeconds()+d.getMilliseconds()/1e3)/3600};
const fh=h=>{const m=Math.round(h*60),H=m/60|0,M=m%60;return H?(M?`${H}h ${M}m`:`${H}h`):`${M}m`};
const ck=h=>{const m=Math.round(h*60)%1440,H=m/60|0;return `${H%12||12}${m%60?':'+String(m%60).padStart(2,'0'):''} ${H<12?'AM':'PM'}`};
const clamp=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)),part=(p,a,b)=>clamp((p-a)/(b-a)),ease=p=>p*p*(3-2*p);
/* one sample day, used everywhere. F = Fixed, X = Flexible, S = the surprise */
const DAY=[['Sleep',0,7,'sleep','F'],['Breakfast',7,1,'meal','X'],['Commute',8,1,'travel','F'],['Work',9,4,'work','F'],['Lunch',13,1,'meal','X'],['Work',14,4,'work','F'],['Commute',18,1,'travel','F'],['Dinner',19,1,'meal','X'],['Gym',20,1,'gym','X'],['Late client call',19,3,'client','S'],['Sleep',23,1,'sleep','F']];
const plan=step=>DAY.map(([n,a,d,c,k],i)=>{let on=k==='F'?step>=1:k==='X'?step>=2:step>=3,at=a,gone=false;
  if(step>=3&&n==='Dinner')at=22;if(step>=3&&n==='Gym'){on=false;gone=true}return{i,n,at,d,c,k:k==='S'?'F':k,on,gone}});
const sums=p=>{const s=k=>p.filter(x=>x.on&&x.k===k).reduce((a,x)=>a+x.d,0),F=s('F'),X=s('X');return{F,X,A:24-F-X}};
const P=(h,r,c=300)=>{const a=h/24*2*Math.PI-Math.PI/2;return(c+r*Math.cos(a)).toFixed(2)+' '+(c+r*Math.sin(a)).toFixed(2)};
const arc=(a,b,col,r,w,x='')=>b-a<.05?'':`<path d="M${P(a+.05,r)}A${r} ${r} 0 ${+(b-a>12)} 1 ${P(b-.05,r)}" fill="none" stroke="${col}" stroke-width="${w}" ${x}/>`;
const I={home:'<path d="M3 10.5 12 3l9 7.5V21h-6v-6H9v6H3z" fill="currentColor"/>',cal:'<path d="M4 6h16v14H4zM4 10h16M8 3v4M16 3v4" fill="none" stroke="currentColor" stroke-width="2"/>',ch:'<path d="M5 20V10M12 20V4M19 20v-7" stroke="currentColor" stroke-width="3"/>',td:'<path d="M4 4h16v16H4zM8 12l3 3 5-6" fill="none" stroke="currentColor" stroke-width="2"/>',du:'<circle cx="12" cy="12" r="9" fill="none" stroke="currentColor" stroke-width="2"/><path d="M12 7v5l3 2" fill="none" stroke="currentColor" stroke-width="2"/>',se:'<circle cx="12" cy="8" r="4" fill="none" stroke="currentColor" stroke-width="2"/><path d="M4 21c1-5 4-7 8-7s7 2 8 7" fill="none" stroke="currentColor" stroke-width="2"/>'};
const ic=k=>`<svg viewBox="0 0 24 24" aria-hidden="true">${I[k]}</svg>`;
const apps=[];
const app=(el,{dark=false,phone=false,step=2}={})=>{
  const logo=`/img/logo-${dark?'on-black':'on-white'}.svg`,from=phone?7:6,px=phone?30:29,H=24-from;
  const bar='<div class="bar"><i data-f style="background:#FA3532"></i><i data-x style="background:#FDC633"></i><i data-a class="hat"></i></div><div class="lg" data-lg></div>';
  const tl=`<div class="card tl">${Array.from({length:H/2|0},(_,i)=>from+1+i*2).map(h=>`<div class="hr" style="top:${(h-from)*px+8}px"><span>${ck(h)}</span></div>`).join('')}<div data-tk></div><div class="now" data-now></div></div>`;
  el.classList.add('app');el.setAttribute('role','img');el.setAttribute('aria-label','The PlanB app showing a sample day');
  el.innerHTML=phone?`<div><div class="ui ph ${dark?'dark':''}"><div class="top"><img class="logo" src="${logo}" alt=""><img class="a" src="/img/avatar.webp" alt=""></div><div class="big" data-n></div><div class="mut" style="font-size:15px;margin-top:4px">hours left today</div>${bar}${tl}</div><div class="toast"></div></div>`
  :`<div><div class="ui ${dark?'dark':''}"><div class="side"><img class="logo" src="${logo}" alt=""><div class="new">New Task</div>${[['home','Home'],['cal','Calendar'],['ch','Charts'],['td','Todo'],['du','Task Dump'],['se','Settings']].map(([k,t],i)=>`<div class="nav ${i?'':'on'}">${ic(k)}${t}</div>`).join('')}<div class="left">Hours left today<b data-n></b>Ticks down every second</div><div class="me"><img src="/img/avatar.webp" alt="">Saba</div></div>
  <div class="main"><div class="hd"><div><b data-hi></b><span class="mut" data-d></span></div><div class="new">New Task</div></div>
  <div class="col"><div class="card"><div class="num"><div><span class="mut">Available today</span><br><b data-av></b></div><div style="text-align:right"><b data-n></b><br><span class="mut">hours left today</span></div></div>${bar}</div>${tl}</div>
  <div class="col"><div class="card"><b>Planned today</b><div class="pl"><svg data-ring viewBox="0 0 600 600"></svg><div class="list" data-list></div></div></div><div class="card" style="flex:1"><b>Todos</b><div style="margin-top:8px"><div class="td x"><i></i>Pay the electricity bill</div><div class="td"><i></i>Call home</div><div class="td"><i></i>Return the library book</div><div class="td"><i></i>Book the dentist</div></div></div></div></div></div><div class="toast"></div></div>`;
  const q=s=>el.querySelectorAll(s),W=phone?390:1280;
  const fit=()=>el.style.setProperty('--s',el.clientWidth/W);new ResizeObserver(fit).observe(el);fit();el.style.aspectRatio=phone?'390/800':'1280/800';
  q('[data-tk]')[0].innerHTML=DAY.map(x=>'<div class="tk off"></div>').join('');
  const o={el,set(s,msg=''){o.step=s;const p=plan(s),m=sums(p),tk=q('.tk');
    p.forEach(x=>{const e=tk[x.i],a=Math.max(x.at,from),b=x.at+x.d,vis=x.on&&b>from;e.className='tk'+(vis?'':' off')+(x.c==='meal'||x.c==='sleep'||x.c==='gym'?' dk':'');e.style.cssText=`top:${(a-from)*px+8}px;height:${Math.max(0,b-a)*px}px;background:${COL[x.c]}`;const t=`<b>${x.n}</b>${phone?'':`<span>${ck(x.at)}, ${fh(x.d)}</span>`}<em>${x.k==='F'?'Fixed':'Flexible'}</em>`;if(e.dataset.t!==t){e.dataset.t=t;e.innerHTML=t}});
    for(const[k,v]of[['f',m.F],['x',m.X],['a',m.A]])q(`.bar [data-${k}]`).forEach(e=>e.style.flexGrow=v);
    q('[data-lg]')[0].innerHTML=`<span><i style="background:#FA3532"></i>${fh(m.F)} Fixed</span><span><i style="background:#FDC633"></i>${fh(m.X)} Flexible</span><span><i class="hat"></i>${fh(m.A)} Available</span>`;
    if(!phone){q('[data-av]')[0].textContent=fh(m.A);let r=`<circle cx="300" cy="300" r="240" fill="none" stroke="var(--soft)" stroke-width="84"/>`;p.filter(x=>x.on).forEach(x=>r+=arc(x.at,x.at+x.d,COL[x.c],240,84));q('[data-ring]')[0].innerHTML=r+`<text x="300" y="330" text-anchor="middle" font-size="108" font-weight="800" letter-spacing="-4" fill="var(--ink)">${fh(24-m.A)}</text>`;
      const g={sleep:'Sleep',work:'Work',travel:'Travel',client:'Clients',meal:'Meals',gym:'Health'};q('[data-list]')[0].innerHTML=Object.keys(g).map(k=>[k,p.filter(x=>x.on&&x.c===k).reduce((a,x)=>a+x.d,0)]).filter(x=>x[1]).map(([k,v])=>`<div><i style="background:${COL[k]}"></i>${g[k]}<span>${fh(v)}</span></div>`).join('')}
    const t=q('.toast')[0];if(msg)t.textContent=msg;t.classList.toggle('on',!!msg)},
   tick(){const n=now();q('[data-n]').forEach(e=>e.textContent=(24-n).toFixed(phone?4:5));const w=q('[data-now]')[0];w.style.display=n>from?'':'none';w.style.top=(n-from)*px+8+'px';
    if(!phone){q('[data-hi]')[0].textContent=`Good ${n<12?'morning':n<17?'afternoon':'evening'}, Saba`;q('[data-d]')[0].textContent=new Date().toLocaleDateString('en-GB',{weekday:'long',day:'numeric',month:'long',year:'numeric'})}}};
  o.set(step);o.tick();apps.push(o);return o};
const live=()=>{const n=24-now();document.querySelectorAll('[data-live]').forEach(e=>e.textContent=n.toFixed(innerWidth<=820?+(e.dataset.m||2):5));apps.forEach(a=>{const r=a.el.getBoundingClientRect();if(r.bottom>0&&r.top<innerHeight)a.tick()})};
setInterval(()=>{if(!document.hidden)live()},CALM?36e5:80);
/* progress through a pinned scene, 0 to 1 */
const prog=e=>clamp(-e.getBoundingClientRect().top/Math.max(1,e.offsetHeight-innerHeight));
const onscroll2=f=>{let q=false;const g=()=>{q=false;f()};addEventListener('scroll',()=>{if(!q){q=true;requestAnimationFrame(g)}},{passive:true});addEventListener('resize',f);f()};
/* calculator */
const ROWS=[['Sleep',8,'sleep'],['Work and the commute',10,'work'],['Meals and getting ready',3,'meal']];
const yours=()=>24-ROWS.reduce((a,x)=>a+x[1],0);
const calc=(box,cb)=>{box.innerHTML=ROWS.map((x,i)=>`<div class="row"><i style="background:${COL[x[2]]}"></i><span>${x[0]}</span><div class="st"><button type="button" data-i="${i}" data-d="-.5" aria-label="Less: ${x[0]}">&minus;</button><output></output><button type="button" data-i="${i}" data-d=".5" aria-label="More: ${x[0]}">+</button></div></div>`).join('');
  const put=()=>{box.querySelectorAll('output').forEach((e,i)=>e.textContent=fh(ROWS[i][1]));const f=yours();document.querySelectorAll('[data-yours]').forEach(e=>e.textContent=fh(f));cb&&cb(f)};
  box.onclick=e=>{const b=e.target.closest('button');if(!b)return;const r=ROWS[b.dataset.i],d=+b.dataset.d;if(r[1]+d<0||yours()-d<0)return;r[1]+=d;put()};put()};
/* invite form. The server answers a repeat like a first request, so nobody can test who is on the list. */
const form=()=>{const b=$('f').closest('.in'),sec=b.parentElement,K='planb-asked',ask=b.innerHTML;
/* only a yes stays in this browser, never the address */
const get=()=>{try{return localStorage.getItem(K)}catch{return null}},put=()=>{try{localStorage.setItem(K,'1')}catch{}};
const reply=quiet=>{sec.classList.toggle('full',!quiet);b.classList.add('done');
b.innerHTML=`<div><h2 tabindex="-1">You’re on the list. <span>Your days are about to look different.</span></h2><p>The first invites go out in February, a few at a time. We’ll email you when it’s your turn.</p>${quiet?'<button class="other" type="button">Use a different email</button>':''}</div>`;
const o=b.querySelector('.other');if(o)o.onclick=()=>{start();$('email').focus()};
if(!quiet){b.querySelector('h2').focus({preventScroll:true});go(scrollY+sec.getBoundingClientRect().top)}};
const start=()=>{sec.classList.remove('full');b.classList.remove('done');b.innerHTML=ask;const m=$('email'),say=(t,bad)=>{$('msg').textContent=t;if(bad){m.setAttribute('aria-invalid','true');m.focus()}else m.removeAttribute('aria-invalid')};
$('f').onsubmit=async e=>{e.preventDefault();if($('send').disabled)return;const WRONG='That email doesn’t look right. Check it and try again.',cfg=window.PLANB_SITE;
if($('website').value){reply();return}
m.value=m.value.trim();if(!m.value||!m.checkValidity()){say(WRONG,true);return}
$('send').disabled=true;say('Sending…');
try{if(!cfg?.url||!cfg?.key)throw new Error('no config');
const res=await fetch(cfg.url+'/rest/v1/rpc/request_invite',{method:'POST',headers:{apikey:cfg.key,'Content-Type':'application/json'},body:JSON.stringify({p_email:m.value}),signal:AbortSignal.timeout?.(15000)});
if(!res.ok)throw Object.assign(new Error('refused'),{code:(await res.json().catch(()=>({}))).code});
put();reply()}
catch(err){$('send').disabled=false;if(err.code==='22023')say(WRONG,true);else say(navigator.onLine===false?'You’re offline. Your email is still here, so try again when you’re back.':err.code==='54000'?'A lot of people are asking right now. Please try again in an hour.':'That didn’t go through. Please try again in a few minutes.')}}};
get()?reply(true):start()};
const FAQ=[['What does it run on?','The web first. The iPhone and Android apps come next.'],['What does it cost?',"It's free during early access. If that ever changes, you'll see the price before you pay anything."],['When will my invite come?',"The first invites go out in February, a few at a time. You'll get one email when it's your turn."],['Who can see my plans?',"Your plans are private to your account, so no other member can see them. We don't sell your data or show ads."]];
const faq=el=>{el.addEventListener('toggle',e=>{if(e.target.open)el.querySelectorAll('details[open]').forEach(d=>{if(d!==e.target)d.open=false})},true);el.innerHTML=FAQ.map(([q,a],i)=>`<details ${i===0?'open':''}><summary>${q}</summary><p>${a}</p></details>`).join('')};
const NOTE="Every planner I tried began with a list, and a list never tells you it's full. A day does. So I'm building the one that starts there. If you join early, what you tell me decides what comes next.";
/* footer: the same sample day, lit from midnight back to morning, then the logo rises */
const foot=()=>{const el=document.querySelector('.end');if(!el)return;const hrs=Array(24).fill('free');plan(2).filter(x=>x.on).forEach(x=>{for(let h=x.at;h<x.at+x.d;h++)hrs[h]=x.c});
const g=(t,l)=>`<div><h3>${t}</h3><ul>${l.map(([n,h])=>`<li><a href="${h}"${h.startsWith('http')?' target="_blank" rel="noopener"':''}>${n}</a></li>`).join('')}</ul></div>`;
el.innerHTML=`<div class="in"><h2><span>You’ve reached the end.</span><span>That’s where we start.</span></h2><div class="hrs" role="img" aria-label="One sample day, as 24 hour blocks">${hrs.map((c,i)=>`<i class="${c==='free'?'f':c}" style="--i:${i};--c:${c==='travel'?'#4D4D4D':COL[c]||'none'}"></i>`).join('')}</div><div class="lk">${g('Write to us',[['hello@planbackwards.app','mailto:hello@planbackwards.app']])}${g('Follow along',[['Instagram','https://www.instagram.com/planbackwards'],['X','https://x.com/planbackwards24'],['LinkedIn','https://www.linkedin.com/company/planbackwards']])}${g('Legal',[['Privacy','/privacy'],['Terms','/terms']])}</div></div><div class="giant"><div class="lg"></div><p class="tag"><b>Your day. Reverse engineered.</b></p><p class="c">© 2027 PlanB</p></div>`;
if(CALM||!('IntersectionObserver'in window))return;
[['.hrs','w1',.6],['.giant','w2',.45]].forEach(([s,w,t])=>{const e=el.querySelector(s);e.classList.add(w);new IntersectionObserver((x,o)=>{if(x.some(y=>y.isIntersecting)){o.disconnect();e.classList.remove(w);e.classList.add('go')}},{threshold:t}).observe(e)})};
foot();
/* smooth scrolling: the wheel sets a target and the page eases to it. Touch, keys and the scrollbar stay the browser's own. */
let goal=0,at=0,then=0,going=false;const stop=()=>{going=false};
const glide=n=>{if(!going)return;if(Math.abs(scrollY-at)>2){stop();return}at+=(goal-at)*(1-Math.exp(-Math.min(50,n-then)/110));then=n;if(Math.abs(goal-at)<.5)at=goal;scrollTo(0,at);if(at===goal){stop();return}at=Math.abs(scrollY-at)>2?scrollY:at;requestAnimationFrame(glide)};
const go=y=>{goal=Math.max(0,Math.min(document.documentElement.scrollHeight-innerHeight,y));if(CALM){scrollTo(0,goal);return}if(!going){going=true;at=scrollY;then=performance.now();requestAnimationFrame(glide)}};
addEventListener('wheel',e=>{if(e.ctrlKey||e.metaKey||e.shiftKey||CALM||Math.abs(e.deltaX)>Math.abs(e.deltaY))return;e.preventDefault();go((going?goal:scrollY)+e.deltaY*[1,33,innerHeight][e.deltaMode])},{passive:false});
['touchstart','pointerdown','keydown'].forEach(k=>addEventListener(k,stop,{passive:true}));
/* the page */
$('note').textContent=NOTE;faq($('faq'));form();app($('app1'));app($('ph1'),{phone:true});const a2=app($('app2'),{step:0}),p2=app($('ph2'),{phone:true,step:0});
const sm=()=>innerWidth<=820,K=$('stack'),B=[...K.children],hr=x=>(g[2]===1?Math.round(x*2)/2:Math.round(x))+'h';let g=[1,1,1];
const bands=()=>{let used=0;ROWS.forEach((r,i)=>{const h=r[1]*g[i];used+=h;B[i].style.setProperty('--h',h/24*100);B[i].querySelectorAll('span')[1].textContent=hr(h);B[i].style.visibility=h?'':'hidden'});const l=24-used;B[3].style.setProperty('--h',l/24*100);$('lv').textContent=hr(l);$('yb').textContent=yours()+'h';$('ln').textContent=g[0]===0?'Today':g[2]===1?'Yours':'Left'};
calc($('rows'),()=>bands());
const F=[['Start with 24.','The day opens empty, with every hour in it.'],['Place what is Fixed.','Sleep, the commute, work. They take 18 before you choose anything.'],['Add what is Flexible.','Lunch, dinner, the gym. Two hours are still open, and you can see them.'],['Then something comes up.','A three-hour call lands. You pick what moves, and the day still adds up.']];
$('fs').innerHTML=F.map(()=>'<i></i>').join('');let fi=-1;
const upd=()=>{const p=CALM?1:prog($('day')),e=ease(part(p,.72,.9));g=[ease(part(p,.05,.2)),ease(part(p,.25,.43)),ease(part(p,.48,.58))];K.classList.toggle('live',e===1);bands();
K.style.width=sm()?'100%':100-54*e+'%';K.style.height=sm()?100-62*e+'%':'100%';
B.forEach((b,i)=>{const t=b.querySelector('p');if(t)t.style.opacity=i===3?1-part(p,.02,.06):part(g[i],.8,1)*(1-part(e,0,.25))});
const q=CALM?.9:prog($('film')),j=Math.min(3,q*4|0);if(j!==fi){fi=j;document.querySelectorAll('#film .bg').forEach((e,k)=>e.classList.toggle('on',k<j));document.querySelector('#film .stick').style.color=j===2?'#08080a':'#fff';$('fh').textContent=F[j][0];$('fp').textContent=F[j][1];[...$('fs').children].forEach((e,k)=>e.classList.toggle('on',k<=j));const m=j===3?'Gym moved to tomorrow':'';a2.set(j,m);p2.set(j,m)}};
onscroll2(upd);const len=()=>$('big').classList.toggle('l',24-now()>=10);len();setInterval(len,6e4);live()
document.querySelectorAll('a[href^="#"]').forEach(a=>a.onclick=e=>{e.preventDefault();go(scrollY+$(a.hash.slice(1)).getBoundingClientRect().top);history.replaceState(null,'',a.hash)});
}
