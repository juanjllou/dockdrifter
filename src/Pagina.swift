extension Telefono {
    /// La cabina que se abre en el teléfono. Una sola página, sin librerías ni archivos de afuera.
    /// Siempre se dibuja acostada: con el teléfono parado se gira sola, para que sirva con el giro bloqueado.
    static let pagina = #"""
    <!doctype html><html lang=es><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1,maximum-scale=1,viewport-fit=cover"><title>DockDrifter</title>
    <meta name=apple-mobile-web-app-capable content=yes><meta name=mobile-web-app-capable content=yes><meta name=apple-mobile-web-app-status-bar-style content=black-translucent><meta name=apple-mobile-web-app-title content=DockDrifter><meta name=theme-color content="#0b0c10">
    <link rel=apple-touch-icon href="/{{CLAVE}}/icono.png"><link rel=icon href="/{{CLAVE}}/icono.png"><link rel=manifest href="/{{CLAVE}}/app.json">
    <style>
    :root{--c:{{COLOR}};--il:env(safe-area-inset-left);--ir:env(safe-area-inset-right);--ib:env(safe-area-inset-bottom)}
    @media(orientation:portrait){:root{--il:env(safe-area-inset-top);--ir:env(safe-area-inset-bottom);--ib:env(safe-area-inset-left)}}
    *{box-sizing:border-box;margin:0;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none;-webkit-tap-highlight-color:transparent}
    html,body{height:100%;overflow:hidden;overscroll-behavior:none;touch-action:none;background:#0b0c10;color:#fff;font:700 16px -apple-system,system-ui,sans-serif}
    #s{position:fixed;left:0;top:0;transform-origin:0 0;overflow:hidden;touch-action:none;background:radial-gradient(60% 90% at 24% 60%,color-mix(in srgb,var(--c) 30%,transparent),transparent 70%),linear-gradient(#0008,#0000 40%,#000a),repeating-conic-gradient(#1b1d23 0 25%,#13151a 0 50%) 0 0/calc(2.4*var(--u)) calc(2.4*var(--u))}
    #s>*{position:absolute}
    #rue{left:calc(var(--il) + 3*var(--u));bottom:calc(var(--ib) + 3*var(--u));width:calc(92*var(--u));height:calc(92*var(--u));filter:drop-shadow(0 calc(2*var(--u)) calc(2.5*var(--u)) #000c)}
    #v{width:100%;height:100%;will-change:transform}
    #der{right:calc(var(--ir) + 4*var(--u));bottom:calc(var(--ib) + 4*var(--u));top:calc(5*var(--u));width:calc(66*var(--u));perspective:calc(150*var(--u))}
    .ped{position:absolute;bottom:0;transform-origin:50% 100%;transition:transform .07s;border-radius:calc(3.4*var(--u));background:linear-gradient(100deg,#f3f5f8,#a9b0ba 30%,#dfe3e8 52%,#868d98 85%,#c3c8cf);box-shadow:inset 0 0 0 calc(.5*var(--u)) #fff9,inset 0 calc(-1.6*var(--u)) calc(2*var(--u)) #0006,0 calc(3*var(--u)) calc(3*var(--u)) #000b}
    .ped i{position:absolute;inset:calc(3*var(--u));border-radius:calc(2*var(--u));background:radial-gradient(circle,#0c0d10 0 38%,#5a606a 42% 50%,#0000 54%) 0 0/calc(7*var(--u)) calc(7*var(--u)) round}
    .ped b{position:absolute;left:0;right:0;bottom:calc(3.5*var(--u));text-align:center;font-size:calc(4.4*var(--u));letter-spacing:.08em;color:#fff;text-shadow:0 1px 3px #000,0 0 6px #000}
    #f{left:0;width:calc(34*var(--u));height:calc(41*var(--u))}#g{right:0;width:calc(30*var(--u));height:100%}
    #g.on{transform:rotateX(26deg)}#f.on{transform:rotateX(24deg)}.ped.on{filter:brightness(.8) drop-shadow(0 0 calc(2*var(--u)) var(--l))}#g{--l:#39e07f}#f{--l:#ff4b3e}
    #mid{top:calc(20*var(--u));height:calc(40*var(--u));width:calc(40*var(--u))}
    #tab{position:absolute;left:0;right:0;top:0;height:calc(40*var(--u));border-radius:calc(3.5*var(--u));background:linear-gradient(160deg,#0d1218,#05070a);box-shadow:inset 0 0 0 calc(.5*var(--u)) #39404c,0 calc(1.4*var(--u)) calc(3*var(--u)) #000a;text-align:center;overflow:hidden;padding-top:calc(1.8*var(--u))}
    #luz{display:flex;justify-content:center;gap:calc(.9*var(--u));height:calc(2.2*var(--u))}#luz i{width:calc(2.2*var(--u));border-radius:50%;background:#242a33}
    #vel{font:800 calc(12.5*var(--u))/1 ui-rounded,-apple-system,system-ui,sans-serif;font-variant-numeric:tabular-nums;margin-top:calc(.8*var(--u))}#vel small{font-size:calc(3.2*var(--u));color:#8d97a6;margin-left:calc(1*var(--u))}
    #t{font-size:calc(4.4*var(--u));font-variant-numeric:tabular-nums;color:#ffd43a;height:1.25em}#n{font-size:calc(3.3*var(--u));color:#aeb7c4;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;padding:0 calc(2*var(--u))}
    #tab.d{box-shadow:inset 0 0 0 calc(.7*var(--u)) #ff7a1a,0 0 calc(5*var(--u)) #ff7a1a99}
    #d{position:absolute;left:0;width:calc(34*var(--u));top:0;bottom:calc(43*var(--u));border-radius:calc(3.4*var(--u));background:linear-gradient(160deg,#20242c,#0d0f13);box-shadow:inset 0 0 0 calc(.5*var(--u)) #4a515d,0 calc(2*var(--u)) calc(3*var(--u)) #000b;padding:calc(3*var(--u)) 0 calc(1*var(--u))}#d svg{display:block;width:100%;height:100%;overflow:visible}
    #d b{position:absolute;left:0;right:0;bottom:calc(1.6*var(--u));text-align:center;font-size:calc(4.2*var(--u));letter-spacing:.06em;text-shadow:0 1px 3px #000,0 0 6px #000}#d.on{box-shadow:inset 0 0 0 calc(.8*var(--u)) #ff7a1a,0 0 calc(4*var(--u)) #ff7a1a99}
    #pal{transform-box:view-box;transform-origin:50px 128px;transition:transform .09s cubic-bezier(.3,1.5,.6,1)}#d.on #pal{transform:rotate(-9deg) translateY(16px) scale(1.06,.86)}#d.on #aro{stroke:#ff7a1a;filter:drop-shadow(0 0 5px #ff7a1a)}
    #av{left:calc(var(--il) + 3*var(--u));top:calc(3*var(--u));display:flex;align-items:center;gap:calc(1.6*var(--u));font-size:calc(3.9*var(--u));background:#000a;border-radius:99px;padding:calc(1*var(--u)) calc(3*var(--u)) calc(1*var(--u)) calc(1.4*var(--u));max-width:calc(74*var(--u))}
    #j{min-width:calc(6.4*var(--u));height:calc(6.4*var(--u));border-radius:50%;background:var(--c);display:grid;place-items:center;font-size:calc(4.2*var(--u));text-shadow:0 1px 2px #0008}
    #car{position:absolute;left:50%;bottom:calc(1.6*var(--u));height:calc(11*var(--u));transform:translateX(-50%);filter:drop-shadow(0 0 calc(1.4*var(--u)) var(--c))}
    #gua{left:50%;transform:translateX(-50%);bottom:calc(var(--ib) + 5*var(--u));font:700 calc(4.6*var(--u)) -apple-system,system-ui;color:#111;background:#ffd43a;border:0;border-radius:99px;padding:calc(2.4*var(--u)) calc(5*var(--u));box-shadow:0 4px 18px #000c;z-index:3}
    #hoja{inset:0;background:#07080bf2;display:none;flex-direction:column;align-items:center;justify-content:center;text-align:center;gap:calc(3.4*var(--u));font-size:calc(5.4*var(--u));line-height:1.35;padding:calc(6*var(--u)) calc(14*var(--u));z-index:4;font-weight:600}
    #hoja img{width:calc(20*var(--u));border-radius:22%}#hoja b{color:#ffd43a}#hoja small{color:#aeb7c4;font-size:calc(4.2*var(--u))}
    #mar{padding:0 var(--ir) 0 var(--il);visibility:hidden}
    #pul{left:calc(var(--il) + 3*var(--u));width:calc(92*var(--u));bottom:calc(var(--ib) + 24*var(--u));text-align:center;font-size:calc(4.8*var(--u));color:#ffd43a;text-shadow:0 1px 4px #000,0 0 10px #000;pointer-events:none}
    [hidden]{display:none!important}
    </style>
    <div id=s><div id=mar></div>
    <div id=rue><svg id=v viewBox="-100 -100 200 200"><defs>
    <radialGradient id=ga r=.5><stop offset=.76 stop-color=#050608 /><stop offset=.86 stop-color=#3a3d45 /><stop offset=.92 stop-color=#24262c /><stop offset=1 stop-color=#08090b /></radialGradient>
    <linearGradient id=me x2=1 y2=1><stop stop-color=#f2f4f7 /><stop offset=.45 stop-color=#8d949f /><stop offset=.6 stop-color=#d5d9df /><stop offset=1 stop-color=#6b727d /></linearGradient>
    <filter id=gr><feTurbulence type=fractalNoise baseFrequency=1.1 numOctaves=2 /><feColorMatrix values="0 0 0 0 1 0 0 0 0 1 0 0 0 0 1 0 0 0 .5 -.16"/><feComposite in2=SourceGraphic operator=in /></filter></defs>
    <g fill=url(#me) stroke=#3c4149 stroke-width=1><path d="M-79-15L-27-17V17L-79 9Z"/><path d="M79-15L27-17V17L79 9Z"/><path d="M-14 24L-17 79H17L14 24Z"/></g>
    <g fill=#0b0c10 stroke=#5b626d><circle cx=-68 cy=-3 r=5.4 /><circle cx=-53 cy=-2 r=6.4 /><circle cx=-37 cy=-1 r=7.2 /><circle cx=68 cy=-3 r=5.4 /><circle cx=53 cy=-2 r=6.4 /><circle cx=37 cy=-1 r=7.2 /><circle cy=66 r=5.4 /><circle cy=51 r=6.2 /><circle cy=36 r=6.8 /></g>
    <path fill-rule=evenodd fill=url(#ga) d="M0-99A99 99 0 1 1 0 99A99 99 0 1 1 0-99ZM0-76A76 76 0 1 0 0 76A76 76 0 1 0 0-76Z"/>
    <path fill-rule=evenodd fill=#fff filter=url(#gr) opacity=.2 d="M0-99A99 99 0 1 1 0 99A99 99 0 1 1 0-99ZM0-76A76 76 0 1 0 0 76A76 76 0 1 0 0-76Z"/>
    <circle r=79.5 fill=none stroke=var(--c) stroke-width=1.7 stroke-dasharray="4.2 2.6"/>
    <path d="M-10.5-98.4A99 99 0 0 1 10.5-98.4L8.1-75.6A76 76 0 0 0-8.1-75.6Z" fill=#ffd43a />
    <circle r=28 fill=#15171c stroke=url(#me) stroke-width=4 /><g fill=url(#me) stroke=#30343b stroke-width=.6><circle cx=23 r=2.6 /><circle cx=11.5 cy=19.9 r=2.6 /><circle cx=-11.5 cy=19.9 r=2.6 /><circle cx=-23 r=2.6 /><circle cx=-11.5 cy=-19.9 r=2.6 /><circle cx=11.5 cy=-19.9 r=2.6 /></g>
    <circle r=17 fill=var(--c) /><circle r=17 fill=none stroke=#0006 stroke-width=2 /><text y=5.6 text-anchor=middle font-size=16 font-weight=900 font-style=italic fill=#fff stroke=#0005 stroke-width=.6>DD</text></svg></div>
    <div id=pul>‹ &nbsp;desliza el pulgar&nbsp; ›</div>
    <div id=mid><div id=tab><div id=luz><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i></div><div id=vel><span id=k>0</span><small>km/h</small></div><div id=t></div><div id=n></div><img id=car alt="" hidden></div></div>
    <div id=der><div id=d><svg viewBox="0 0 100 150" preserveAspectRatio="xMidYMax meet"><defs><linearGradient id=pa><stop stop-color=#6c737e /><stop offset=.35 stop-color=#f4f6f8 /><stop offset=1 stop-color=#5d646f /></linearGradient><linearGradient id=go><stop stop-color=#08090b /><stop offset=.4 stop-color=#454a55 /><stop offset=1 stop-color=#08090b /></linearGradient></defs>
    <rect id=aro x=16 y=112 width=68 height=34 rx=10 fill=#15171c stroke=#4a515d stroke-width=3 /><path d="M30 140L38 112H62L70 140Z" fill=#08090b /><g stroke=#2d3139 stroke-width=2.4><path d="M34 132H66M36 124H64M38 117H62"/></g>
    <g id=pal><path d="M43 128L40 60H60L57 128Z" fill=url(#pa) stroke=#3c4149 /><g fill=#1a1c21><circle cx=50 cy=112 r=3 /><circle cx=50 cy=100 r=3 /><circle cx=50 cy=88 r=3 /></g><rect x=31 y=6 width=38 height=64 rx=16 fill=url(#go) stroke=#000 /><g stroke=#0009 stroke-width=2.6><path d="M32 26H68M32 34H68M32 42H68M32 50H68M32 58H68"/></g><rect x=38 y=-1 width=24 height=14 rx=6 fill=#e0252c stroke=#7a0d12 /></g></svg><b>DERRAPE</b></div><div class=ped id=f><i></i><b>FRENO</b></div><div class=ped id=g><i></i><b>GAS</b></div></div>
    <div id=av><span id=j>{{JUGADOR}}</span><span id=e>Conectando…</span></div>
    <button id=gua hidden>Guárdalo en tu pantalla de inicio</button>
    <div id=hoja><img src="/{{CLAVE}}/icono.png" alt=""><p id=pasos></p><small>La próxima vez: abre DockDrifter en el Mac y toca este icono. Toca para cerrar.</small></div>
    </div>
    <script>
    const $=i=>document.getElementById(i),est=$('e'),S=$('s'),TOPE=90,clave='{{CLAVE}}',fijo='{{FIJO}}'
    let ang=0,quien=null,x0=0,w,vivo=0,otro=0,vel=0,parado=false,W=0,H=0,u=1,visto=0
    const dedos=new Map()
    function medir(){const a=innerWidth,b=innerHeight;parado=b>a;W=Math.max(a,b);H=Math.min(a,b);S.style.width=W+'px';S.style.height=H+'px';S.style.transform=parado?`translateX(${a}px) rotate(90deg)`:'none'
     const m=getComputedStyle($('mar'));u=Math.min(H/100,(W-parseFloat(m.paddingLeft)-parseFloat(m.paddingRight))/209);S.style.setProperty('--u',u+'px');const r=caja($('rue')),d=caja($('der'));$('mid').style.left=(r.x+r.w+d.x)/2-20*u+'px'}
    // Del dedo en la pantalla al punto en la cabina, esté el teléfono parado o acostado.
    const P=e=>parado?{x:e.clientY,y:innerWidth-e.clientX}:{x:e.clientX,y:e.clientY}
    function caja(n){let x=0,y=0,m=n;while(m&&m!==S){x+=m.offsetLeft;y+=m.offsetTop;m=m.offsetParent}return{x,y,w:n.offsetWidth,h:n.offsetHeight}}
    function girar(v){ang=Math.max(-TOPE,Math.min(TOPE,v));$('v').style.transform=`rotate(${ang}deg)`}
    function volver(){if(quien!==null)return;girar(ang*.72);if(Math.abs(ang)>.6)requestAnimationFrame(volver);else girar(0);manda()}
    // El timón se maneja deslizando el pulgar a los lados: donde se apoya es el centro, y pasarse del tope no aleja la vuelta.
    function desliza(p){const r=20*u;if(p.x-x0>r)x0=p.x-r;if(p.x-x0<-r)x0=p.x+r;girar((p.x-x0)/r*TOPE);if(Math.abs(ang)>TOPE*.6)$('pul').hidden=true}
    // Cerca del centro responde suave, para corregir poquito.
    const giro=()=>{const a=Math.max(0,Math.abs(ang)/TOPE-.04)/.96;return(ang<0?1:-1)*Math.pow(a,1.4)}
    // Un solo pulgar hace todo: el gas a la derecha y, pegados a él, la palanca arriba y el freno abajo. Se pasa de uno a otro sin soltar la pantalla.
    // Cada uno llega hasta el siguiente, y para cambiar hay que pasarse un poco: así un dedo en el borde no titila.
    function zona(d,p){const g=caja($('g')),k=caja($('d')),f=caja($('f')),m=1.5*u;if(!d.z&&p.x<k.x-8*u)return
     const x=g.x-u+(d.z==='g'?-m:d.z?m:0),y=(k.y+k.h+f.y)/2+(d.z==='d'?m:d.z==='f'?-m:0);d.z=p.x>x?'g':p.y<y?'d':'f';if(d.z==='g')d.gas=1;if(d.z==='f')d.gas=0}
    S.addEventListener('pointerdown',e=>{if(e.target.closest('#gua,#hoja,#av'))return;e.preventDefault();const p=P(e),r=caja($('rue'));$('gua').hidden=true
     const izq=p.x<r.x+r.w+14*u;if(izq&&quien===null){quien=e.pointerId;x0=p.x-ang/TOPE*20*u;return}
     if(!izq){const d={};zona(d,p);dedos.set(e.pointerId,d);if(d.z==='d'&&navigator.vibrate)navigator.vibrate(18);pisar()}})
    addEventListener('pointermove',e=>{const p=P(e);if(e.pointerId===quien){desliza(p);manda()}
     else if(dedos.has(e.pointerId)){zona(dedos.get(e.pointerId),p);pisar()}})
    const suelta=e=>{if(e.pointerId===quien){quien=null;volver()}if(dedos.delete(e.pointerId))pisar()};addEventListener('pointerup',suelta);addEventListener('pointercancel',suelta)
    let bot=0
    function pisar(){const D=[...dedos.values()],f=D.some(d=>d.z==='f'),h=D.some(d=>d.z==='d'),g=!f&&D.some(d=>d.z==='g'||(d.z==='d'&&(d.gas||vel>60)));bot=(g?1:0)|(f?2:0)|(h?4:0);$('g').classList.toggle('on',g);$('f').classList.toggle('on',f);$('d').classList.toggle('on',h);manda()}
    function manda(){if(vivo)w.send(giro().toFixed(2)+','+bot)}
    setInterval(manda,60)
    const luces=[...document.querySelectorAll('#luz i')]
    function tablero(m){vel=m.v;$('k').textContent=Math.round(m.v*.4);$('t').textContent=m.t;$('tab').classList.toggle('d',!!m.d);const n=Math.round(m.v/620*luces.length);luces.forEach((l,i)=>l.style.background=i<n?(i<4?'#39e07f':i<7?'#ffd43a':'#ff3b30'):'#242a33');if(dedos.size)pisar()}
    function presenta(m){document.documentElement.style.setProperty('--c',m.color);$('j').textContent=m.j;$('n').textContent=m.nombre;est.textContent=m.de>1?'Jugador '+m.j+' · conectado':'Conectado: mira tu Mac';$('car').src=`/${clave}/carro.png?${++visto}`;$('car').hidden=false}
    function abre(){otro=0;w=new WebSocket(`ws://${location.hostname}:{{PUERTO}}/`,clave);w.onopen=()=>{w.send(clave)}
     w.onmessage=e=>{const m=JSON.parse(e.data);if(m.fuera)otro=1;else if(m.nombre!==undefined){vivo=1;presenta(m)}else tablero(m)}
     w.onclose=()=>{vivo=0;tablero({v:0,t:'',d:0});est.textContent=otro?'Otro teléfono maneja este carro. Toca aquí para volver':'Sin conexión. ¿El juego está abierto?';if(!otro)setTimeout(vuelve,1200)}}
    // El juego pudo abrirse de nuevo: se carga la página otra vez, que trae la entrada correcta.
    async function vuelve(){try{const r=await fetch(`/${clave}/aqui`,{cache:'no-store'});if(r.ok){location.reload();return}est.textContent='Este código ya no sirve. Escanea el nuevo en el Mac'}catch{}setTimeout(vuelve,1500)}
    $('av').onclick=()=>{if(otro)abre()}
    // El nombre del Mac no cambia aunque cambie su dirección: con él sirve el icono guardado.
    const suelto=navigator.standalone||matchMedia('(display-mode: fullscreen),(display-mode: standalone)').matches
    if(fijo&&location.host!==fijo&&!suelto){const c=new AbortController();setTimeout(()=>c.abort(),2500);fetch(`http://${fijo}/${clave}/aqui`,{mode:'no-cors',cache:'no-store',signal:c.signal}).then(()=>{if(!dedos.size&&quien===null)location.replace(`http://${fijo}/${clave}`)}).catch(()=>{})}
    $('gua').hidden=suelto;$('gua').onclick=()=>{$('gua').hidden=true;$('hoja').style.display='flex'};$('hoja').onclick=()=>$('hoja').style.display='none'
    $('pasos').innerHTML=/iPhone|iPad|Macintosh/.test(navigator.userAgent)?'Toca <b>Compartir</b> en Safari, baja y escoge <b>Agregar a inicio</b>.':'Abre el menú <b>⋮</b> del navegador y escoge <b>Agregar a la pantalla principal</b>.'
    addEventListener('resize',medir);medir();setTimeout(medir,300);abre();document.oncontextmenu=e=>e.preventDefault()
    document.addEventListener('visibilitychange',()=>{if(document.hidden){quien=null;dedos.clear();girar(0);pisar()}})
    </script></html>
    """#
}
