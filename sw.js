// Red primero (para recibir actualizaciones) y copia guardada cuando no hay cobertura.
const C='balmax-v10', FILES=['./','index.html','manifest.webmanifest','icon-180.png','icon-192.png','icon-512.png'];
self.addEventListener('install',e=>e.waitUntil(caches.open(C).then(c=>c.addAll(FILES)).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil(self.clients.claim()));
self.addEventListener('fetch',e=>{
  if(e.request.method!=='GET') return;
  // la base de datos nunca se sirve desde la copia guardada
  const u=new URL(e.request.url); if(u.origin!==location.origin&&!/fonts\.(googleapis|gstatic)\.com$/.test(u.hostname)) return;
  const net=fetch(e.request,{cache:'no-cache'}).then(r=>{if(r.ok||r.type==='opaque'){const copy=r.clone();caches.open(C).then(c=>c.put(e.request,copy));}return r;});
  const slow=new Promise((_,no)=>setTimeout(no,3000));
  e.respondWith(Promise.race([net,slow]).catch(()=>caches.match(e.request,{ignoreSearch:true}).then(r=>r||net)));
});
