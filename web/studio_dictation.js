(() => {
  let active;
  const cancel = () => {
    const previous = active;
    active = null;
    if (!previous) return;
    previous.onresult = null;
    previous.onerror = null;
    previous.onend = null;
    previous.abort();
  };

  window.reqvioraDictation = {
    supported: () => Boolean(window.SpeechRecognition || window.webkitSpeechRecognition),
    start: (language, onText, onEnd, onError) => {
      const Recognition = window.SpeechRecognition || window.webkitSpeechRecognition;
      if (!Recognition) {
        onError('Browser dictation is unavailable.');
        onEnd();
        return;
      }
      cancel();
      const r = new Recognition();
      active = r;
      r.lang = language;
      r.continuous = true;
      r.interimResults = false;
      r.onresult = e => {
        if (active !== r) return;
        for (let i = e.resultIndex; i < e.results.length; i++) {
          if (active !== r) return;
          if (e.results[i].isFinal) onText(e.results[i][0].transcript);
        }
      };
      r.onerror = e => {
        if (active === r) onError(String(e.error || 'Speech recognition failed'));
      };
      r.onend = () => {
        if (active !== r) return;
        active = null;
        onEnd();
      };
      try {
        r.start();
      } catch (e) {
        if (active !== r) return;
        active = null;
        onError(String(e));
        onEnd();
      }
    },
    stop: () => { if (active) active.stop(); },
    cancel
  };
})();
