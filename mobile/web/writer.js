// Safari implements synchronous file access in a dedicated worker.
onmessage=async ({data})=>{
 try{
  const handle=await data.file.createSyncAccessHandle()
  try{
   const bytes=new TextEncoder().encode(data.json)
   if(handle.write(bytes,{at:0})!==bytes.length)throw Error('Не хватает памяти')
   handle.truncate(bytes.length)
   handle.flush()
  }finally{handle.close()}
  postMessage(null)
 }catch(e){postMessage(e.message)}
}
