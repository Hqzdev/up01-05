const cacheName='prolet-05-v024-release-1'
const pages=['./','index.html','order.wasm','wasm_exec.js','jsQR.js','style.css','app.js','store.js','writer.js','icon.png','VERSION','reader.js']
self.addEventListener('install',e=>e.waitUntil(caches.open(cacheName).then(cache=>cache.addAll(pages))))
self.addEventListener('activate',e=>e.waitUntil(self.clients.claim()))
self.addEventListener('fetch',e=>{
 if(e.request.method==='GET')e.respondWith(caches.open(cacheName).then(async cache=>(await cache.match(e.request))||fetch(e.request)))
})
