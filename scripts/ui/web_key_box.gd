class_name WebKeyBox
extends RefCounted
## 웹판 API 키 넣기: 게임 글자 칸(캔버스)은 브라우저 붙여넣기가 안 돼서, 페이지 위에 진짜 입력 칸을 잠깐 띄운다.
## 칸을 길게 눌러 붙여넣기 또는 "붙여넣기" 단추(브라우저가 허락할 때). 키는 받자마자 user:// 에만 저장하고 페이지에서 지운다.

const JS_OPEN: String = """(function(){
var old=document.getElementById('sbkey'); if(old) old.remove();
window.sbKeyResult=null;
var d=document.createElement('div'); d.id='sbkey';
d.style.cssText='position:fixed;inset:0;z-index:99999;background:rgba(8,8,16,.82);display:flex;align-items:center;justify-content:center;font-family:sans-serif';
var b='flex:1;font-size:16px;padding:12px 0;background:#2c2f45;color:#efe9dc;border:2px solid #4f6a6a;border-radius:0';
d.innerHTML='<div style="background:#23253a;border:3px solid #4f6a6a;padding:16px;width:min(88vw,440px);color:#efe9dc">'
+'<div style="font-size:18px;margin-bottom:10px;color:#e8c170">Claude API 키</div>'
+'<input id="sbkey_in" type="password" autocomplete="off" autocapitalize="off" spellcheck="false" placeholder="여기를 길게 눌러 붙여넣기" style="width:100%;box-sizing:border-box;font-size:16px;padding:12px;background:#14151f;color:#efe9dc;border:2px solid #e8c170;border-radius:0">'
+'<div style="display:flex;gap:8px;margin-top:12px"><button id="sbkey_paste" style="'+b+'">붙여넣기</button><button id="sbkey_ok" style="'+b+';border-color:#e8c170">저장</button><button id="sbkey_no" style="'+b+'">취소</button></div>'
+'<div id="sbkey_msg" style="font-size:13px;color:#9aa3a8;margin-top:8px">이 기기 안에만 저장합니다.</div></div>';
document.body.appendChild(d);
var inp=document.getElementById('sbkey_in'), msg=document.getElementById('sbkey_msg');
function done(k){ window.sbKeyResult={done:true,key:k}; d.remove(); }
document.getElementById('sbkey_ok').onclick=function(){ done(inp.value.trim()); };
document.getElementById('sbkey_no').onclick=function(){ done(null); };
document.getElementById('sbkey_paste').onclick=function(){
  if(!navigator.clipboard||!navigator.clipboard.readText){ msg.textContent='여기선 단추 붙여넣기가 막혀 있어요. 칸을 길게 눌러 붙여 넣으세요.'; inp.focus(); return; }
  navigator.clipboard.readText().then(function(t){ inp.value=(t||'').trim(); msg.textContent=inp.value?'붙여 넣었습니다. 저장을 누르세요.':'클립보드가 비어 있어요.'; })
  .catch(function(){ msg.textContent='여기선 단추 붙여넣기가 막혀 있어요. 칸을 길게 눌러 붙여 넣으세요.'; inp.focus(); });
};
inp.addEventListener('keydown',function(e){ e.stopPropagation(); if(e.key==='Enter') done(inp.value.trim()); if(e.key==='Escape') done(null); });
inp.addEventListener('keyup',function(e){ e.stopPropagation(); });
setTimeout(function(){ inp.focus(); },50);
})();"""


static func available() -> bool:
	return OS.has_feature("web")


static func open() -> void:
	JavaScriptBridge.eval(JS_OPEN, true)


## 아직이면 {"done": false}. 끝나면 {"done": true, "key": 글 또는 null(취소)}. 읽은 뒤 페이지에서 지운다.
static func poll() -> Dictionary:
	var raw: Variant = JavaScriptBridge.eval("JSON.stringify(window.sbKeyResult||null)", true)
	var r: Variant = ForgePrompt.parse_json(String(raw)) if raw is String else null
	if typeof(r) != TYPE_DICTIONARY or not bool((r as Dictionary).get("done", false)):
		return {"done": false}
	JavaScriptBridge.eval("window.sbKeyResult=null", true)
	return r
