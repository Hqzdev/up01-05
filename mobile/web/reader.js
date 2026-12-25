export async function decodeSnapshot(raw){
 try{
  if(raw.length>2325)throw Error()
  const bytes=Uint8Array.from(atob(raw.slice(5)),c=>c.charCodeAt(0))
  const stream=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('deflate'))
  const chunks=[]
  let total=0
  for await(const chunk of stream){
   total+=chunk.length
   if(total>1048576)throw Error()
   chunks.push(chunk)
  }
  const {history,log}=JSON.parse(await new Blob(chunks).text())
  const valid=rows=>Array.isArray(rows)&&rows.every(row=>typeof row==='string')
  if(valid(history)&&valid(log))return {history,log}
 }catch{}
 return 'Не удалось прочитать данные. Повторите сканирование или выберите передачу по частям.'
}

export class Receiver {
 constructor(){
  this.parts=new Map()
  this.missing=1
 }
 accept(raw){
  const [prefix,id,n,h,i,...body]=raw.split('|')
  if(prefix!=='P05'|| !/^[a-f0-9-]{36}$/i.test(id) ||
     ![n,h,i].every(x=>/^\d{1,6}$/.test(x)) || +h>+n || +i>+n+1)return
  if(+i===0 && !this.id){
   this.id=id
   this.count=+n
   this.history=+h
  }
  if(id!==this.id || +n!==this.count || +h!==this.history)return
  if(+i===this.count+1)this.ended=true
  else if(+i>0 && body.length)this.parts.set(+i,body.join('|'))
  while(this.parts.has(this.missing))this.missing++
  if(this.missing<=this.count)return 'Ждём кусок '+this.missing
  if(!this.ended)return 'Ждём конец'
  const lines=Array.from({length:this.count},(_,k)=>this.parts.get(k+1))
  return {history:lines.slice(0,this.history),log:lines.slice(this.history)}
 }
}

export class Camera {
 constructor(video){
  this.video=video
  this.canvas=document.createElement('canvas')
  this.ctx=this.canvas.getContext('2d',{willReadFrequently:true})
 }
 stop(){
  this.reader=null
  clearTimeout(this.timer)
  this.video.srcObject?.getTracks().forEach(track=>track.stop())
  this.video.srcObject=null
  this.video.hidden=true
 }
 async start(onFrame){
  const reader=this.reader=new Receiver()
  const stream=await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:'environment'}},audio:false})
  if(this.reader!==reader){stream.getTracks().forEach(t=>t.stop());return}
  this.video.hidden=false
  this.video.srcObject=stream
  await this.video.play()
  const tick=async()=>{
   if(this.reader!==reader)return
   if(this.video.readyState>=2){
    const scale=Math.min(1,960/Math.max(this.video.videoWidth,this.video.videoHeight))
    const w=this.canvas.width=Math.round(this.video.videoWidth*scale)
    const h=this.canvas.height=Math.round(this.video.videoHeight*scale)
    this.ctx.drawImage(this.video,0,0,w,h)
    const code=jsQR(this.ctx.getImageData(0,0,w,h).data,w,h,{inversionAttempts:'dontInvert'})
    if(code){
     const result=code.data.startsWith('P05Z|')?await decodeSnapshot(code.data):reader.accept(code.data)
     if(result&&this.reader===reader)await onFrame(result)
    }
   }
   if(this.reader===reader)this.timer=setTimeout(tick,170)
  }
  tick()
 }
}
