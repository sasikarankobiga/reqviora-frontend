(() => {
  let active;
  window.reqvioraDictation = {
    supported: () => Boolean(window.SpeechRecognition || window.webkitSpeechRecognition),
    start: (language, onText, onEnd, onError) => {
      const Recognition=window.SpeechRecognition || window.webkitSpeechRecognition;
      if (!Recognition) { onError('Browser dictation is unavailable.'); return; }
      if (active) active.abort();
      const r=new Recognition(); active=r;
      r.lang=language; r.continuous=true; r.interimResults=false;
      r.onresult=e=>{ for(let i=e.resultIndex;i<e.results.length;i++)if(e.results[i].isFinal)onText(e.results[i][0].transcript); };
      r.onerror=e=>onError(String(e.error||'Speech recognition failed'));
      r.onend=()=>{if(active===r)active=null;onEnd();};
      try{r.start();}catch(e){active=null;onError(String(e));onEnd();}
    },
    stop:()=>{if(active)active.stop();},
    cancel:()=>{if(active){active.onresult=null;active.onerror=null;active.onend=null;active.abort();active=null;}}
  };
})();
