import {OrderFile} from './store.js'
const file=new OrderFile()
const el = id => document.getElementById(id)
const form = document.querySelector('form')
let state = {history:[],log:[]}
function show(id,lines){
 const box=el(id)
 box.replaceChildren()
 for(const line of lines.slice().reverse()){
  const row=document.createElement('article')
  row.textContent=line
  box.append(row)
 }
}
function render(){
 show('journal',state.log.length?state.log:['Журнал пуст'])
 show('rows',state.history.length?state.history:['История пуста'])
}
function message(text,error=false){
 el('answer').textContent=text
 el('answer').classList.toggle('error',error)
}
async function update(next){
 try {await file.save(next)} catch(e){message('Ошибка записи файла',true);throw e}
 state=next
 render()
}
function clock(){return new Date().toTimeString().slice(0,5)}
form.oninput=()=>message('')
form.onsubmit=async event=>{
 event.preventDefault()
 const [employee,grade,mass,cut]=['employee','grade','mass','cut'].map(id=>el(id).value.trim())
 const result=calculateOrder(grade,mass,cut)
 const failed=result==='Ввод не принят'
 const fields=failed?[clock(),employee]:[clock(),employee,grade,mass,cut]
 const line=fields.filter(Boolean).join(', ')+' — '+result
 const history=failed?state.history:[...state.history,line]
 const log=[...state.log,(failed?'[ERROR] ':'[INFO] ')+line]
 await update({history,log})
 message(result,failed)
}
el('clear').onclick=async()=>{
 await update({history:[],log:[...state.log,'[INFO] '+clock()+' — История очищена']})
 form.reset()
 message('')
}
async function start(){
 form.reset()
 el('version').textContent=(await (await fetch('VERSION')).text()).trim()
 const go=new Go()
 const binary=await WebAssembly.instantiate(await (await fetch('order.wasm')).arrayBuffer(),go.importObject)
 go.run(binary.instance)
 state=await file.open()
 render()
 message('')
 el('submitOrder').disabled=false
}
start().catch(e=>message('Ошибка запуска: '+e.message,true))

import {Camera} from './reader.js'
const camera=new Camera(el('preview'))
function stop(){
 camera.stop()
 el('receive').textContent='Принять с компьютера'
 el('submitOrder').disabled=el('clear').disabled=false
}
el('receive').onclick=async()=>{
 if(camera.reader){stop();message('Приём остановлен');return}
 if((state.history.length||state.log.length)&&!confirm('После полного приёма история и журнал телефона будут заменены копией с компьютера. Продолжить?'))return
 el('submitOrder').disabled=el('clear').disabled=true
 el('receive').textContent='Остановить приём'
 message('Наведите камеру на QR-код с экрана Mac')
 try{
  await camera.start(async result=>{
   if(typeof result==='string'){message(result);return}
   camera.stop()
   try{await update(result);form.reset();message('Приём закончен')}finally{stop()}
  })
 }catch{stop();message('Откройте страницу по HTTPS и разрешите доступ к камере',true)}
}
window.addEventListener('pagehide',()=>{if(camera.reader)stop()})
if ('serviceWorker' in navigator) navigator.serviceWorker.register('./sw.js')
