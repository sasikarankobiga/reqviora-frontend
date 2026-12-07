const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
let instance;class Recognition {constructor(){instance=this;}start(){this.started=true;}stop(){this.onend?.();}abort(){this.aborted=true;}}
const window={SpeechRecognition:Recognition};vm.runInNewContext(fs.readFileSync('web/studio_dictation.js','utf8'),{window,Boolean,String,Error});
const api=window.reqvioraDictation;assert.equal(api.supported(),true);let texts=[],ended=false,errors=[];
api.start('ta-LK',s=>texts.push(s),()=>ended=true,s=>errors.push(s));assert.equal(instance.lang,'ta-LK');assert.equal(instance.started,true);
const final=[{transcript:'test text'}];final.isFinal=true;instance.onresult({resultIndex:0,results:[final]});assert.deepEqual(texts,['test text']);api.stop();assert.equal(ended,true);assert.deepEqual(errors,[]);
api.start('en-US',()=>{},()=>{},()=>{});api.cancel();assert.equal(instance.aborted,true);console.log('PASS: browser dictation bridge mock lifecycle and transcript callback');

const events=[];
api.start('en-US',s=>events.push(s),()=>events.push('old end'),s=>events.push(s));
const old=instance;
const staleResult=old.onresult, staleError=old.onerror, staleEnd=old.onend;
api.start('ta-LK',s=>events.push(s),()=>events.push('new end'),s=>events.push(s));
assert.equal(old.aborted,true);
assert.equal(old.onresult,null);
staleResult({resultIndex:0,results:[final]});
staleError({error:'aborted'});
staleEnd();
assert.deepEqual(events,[]);
instance.onresult({resultIndex:0,results:[final]});
api.stop();
assert.deepEqual(events,['test text','new end']);
api.start('en-US',s=>events.push(s),()=>events.push('cancel end'),s=>events.push(s));
const cancelledEnd=instance.onend;
api.cancel();
cancelledEnd();
assert.deepEqual(events,['test text','new end']);
console.log('PASS: stale dictation callbacks cannot affect a newer or cancelled session');
