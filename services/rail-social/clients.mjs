import { spawn } from 'node:child_process'
import { mkdtempSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { fileURLToPath } from 'node:url'
import assert from 'node:assert/strict'
import {service,storage} from './server.mjs'

const db=storage(':memory:'),{server}=service({db,origin:'https://localhost'})
const cwd=fileURLToPath(new URL('../../godot/',import.meta.url))
const scratch=mkdtempSync(join(tmpdir(),'runner-integration-'))
await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
const play=team=>new Promise((resolve,reject)=>{
 const cmd=process.env.GODOT||'godot'
 const child=spawn(cmd,['--headless','--max-fps','60','--script','tests/league_integration.gd','--',String(server.address().port),team],{
   cwd,timeout:80000,env:{...process.env,XDG_DATA_HOME:join(scratch,team)}})
 let out=''
 child.on('error',reject)
 for(const pipe of [child.stdout,child.stderr]) pipe.on('data',b=>{out+=b})
 child.on('close',status=>{
   console.log(team,out)
   const m=out.match(/FINISHED (\d+)/)
   if(status||!m||/ERROR:|FAIL:/.test(out))return reject(Error('Client failed '+team))
   resolve(m[1])
 })
})
try {
 const results=await Promise.allSettled(['Deccan','Konkan'].map(play))
 assert.ok(results.every(r=>r.status==='fulfilled'))
 assert.equal(results[0].value,results[1].value)
 console.log('Same course, both scores persisted.')
} finally {server.close();db.close();rmSync(scratch,{recursive:true,force:true})}
