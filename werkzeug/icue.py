# iCUE nachgestellt, ohne Fenster: python icue.py plan.json (Helfer muss laufen)
import sys,os,json
sys.stdout.reconfigure(encoding='utf8')
os.environ['QT_QPA_PLATFORM']='offscreen'; os.environ['QTWEBENGINE_CHROMIUM_FLAGS']='--disable-gpu --mute-audio'
from PyQt6.QtWidgets import QApplication
from PyQt6.QtWebEngineWidgets import QWebEngineView
from PyQt6.QtWebEngineCore import QWebEngineScript,QWebEngineSettings,QWebEnginePage
from PyQt6.QtCore import QUrl,QTimer,Qt,QPoint
from PyQt6.QtTest import QTest
plan=json.load(open(sys.argv[1],encoding='utf8'))
class P(QWebEnginePage):
    def javaScriptConsoleMessage(s,l,m,n,q): (print('[konsole]',m[:420],flush=True), 'Uncaught' in m and QTimer.singleShot(300,a.quit))
a=QApplication(sys.argv[:1]);v=QWebEngineView();p=P(v);v.setPage(p);v.resize(*plan['groesse'])
p.settings().setAttribute(QWebEngineSettings.WebAttribute.LocalContentCanAccessRemoteUrls,True)
s=QWebEngineScript();s.setInjectionPoint(QWebEngineScript.InjectionPoint.DocumentCreation);s.setWorldId(QWebEngineScript.ScriptWorldId.MainWorld)
s.setSourceCode('window.iCUE_initialized=true;window.iCUELanguage="de";'+''.join(f'window.{k}={json.dumps(w)};' for k,w in plan['werte'].items()));p.scripts().insert(s)
STAND='''(function(){var r={kanal:aktuell,meldung:document.getElementById("meldung").hidden?"":m1.textContent,bild:video.videoWidth+"x"+video.videoHeight,zeit:+video.currentTime.toFixed(1),muted:video.muted,gesperrt:tonGesperrt,pc:pc&&pc.connectionState,info:info};if(pc)pc.getStats().then(s=>{s.forEach(x=>{if(x.type=="inbound-rtp")r[x.kind]=x.kind=="video"?[x.framesPerSecond,x.framesDropped,Math.round(x.jitterBufferDelay/x.jitterBufferEmittedCount*1000)+"ms"]:[x.audioLevel,x.totalAudioEnergy]});console.log("STAND "+JSON.stringify(r))});else console.log("STAND "+JSON.stringify(r))})()'''
def tu(x):
    if x[1]=='bild': v.grab().save(x[2]); p.runJavaScript(STAND)
    elif x[1]=='stand': p.runJavaScript(STAND)
    elif x[1]=='js': p.runJavaScript(x[2])
    elif x[1]=='groesse': v.resize(*x[2])
    elif x[1]=='punkt': QTest.mouseClick(v.focusProxy(),Qt.MouseButton.LeftButton,pos=QPoint(*x[2])); print('[punkt]',x[2],flush=True)
    elif x[1]=='tipp':
        def los(r):
            if r: QTest.mouseClick(v.focusProxy(),Qt.MouseButton.LeftButton,pos=QPoint(int(r[0]),int(r[1]))); print('[tipp]',x[2],r,flush=True)
            else: print('[tipp] nicht gefunden',x[2],flush=True)
        p.runJavaScript(f'(function(){{var e=document.querySelector({json.dumps(x[2])});if(!e)return null;var r=e.getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2]}})()',los)
for x in plan['schritte']: QTimer.singleShot(int(x[0]*1000),lambda x=x:tu(x))
v.load(QUrl.fromLocalFile(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','widget','index.html')));v.show()
QTimer.singleShot(int(plan['ende']*1000),a.quit);a.exec()
