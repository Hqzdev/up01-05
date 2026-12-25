export class OrderFile {
 async open(){
  const directory=await navigator.storage.getDirectory()
  this.file=await directory.getFileHandle('prolet.json',{create:true})
  const raw=await (await this.file.getFile()).text()
  return raw?JSON.parse(raw):{history:[],log:[]}
 }
 async save(state){
  if(!this.file.createWritable){
   const worker=new Worker('writer.js')
   try{
    return await new Promise((resolve,reject)=>{
     worker.onmessage=({data})=>data?reject(Error(data)):resolve()
     worker.onerror=reject
     worker.postMessage({file:this.file,json:JSON.stringify(state)})
    })
   }finally{worker.terminate()}
  }
  const stream=await this.file.createWritable()
  await stream.write(JSON.stringify(state))
  await stream.close()
 }
}
