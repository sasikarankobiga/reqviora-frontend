const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
let instance;class Recognition {constructor(){instance=this;}start(){this.started=true;}stop(){this.onend?.();}abort(){this.aborted=true;}}
const window={SpeechRecognition:Recognition};vm.runInNewContext(fs.readFileSync('web/studio_dictation.js','utf8'),{window,Boolean,String,Error});
const api=window.reqvioraDictation;assert.equal(api.supported(),true);let texts=[],ended=false,errors=[];
api.start('ta-LK',s=>texts.push(s),()=>ended=true,s=>errors.push(s));assert.equal(instance.lang,'ta-LK');assert.equal(instance.started,true);
const final=[{transcript:'test text'}];final.isFinal=true;instance.onresult({resultIndex:0,results:[final]});assert.deepEqual(texts,['test text']);api.stop();assert.equal(ended,true);assert.deepEqual(errors,[]);
api.start('en-US',()=>{},()=>{},()=>{});api.cancel();assert.equal(instance.aborted,true);console.log('PASS: browser dictation bridge mock lifecycle and transcript callback');
