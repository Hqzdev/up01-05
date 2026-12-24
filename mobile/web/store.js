export class OrderFile {
 async open(){
  const directory=await navigator.storage.getDirectory()
  this.file=await directory.getFileHandle('prolet.json',{create:true})
  const raw=await (await this.file.getFile()).text()
  return raw?JSON.parse(raw):{history:[],log:[]}
 }
 async save(state){
  const stream=await this.file.createWritable()
  await stream.write(JSON.stringify(state))
  await stream.close()
 }
}
