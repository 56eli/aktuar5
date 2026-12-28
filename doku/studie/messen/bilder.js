// Bilder der Seite am Desktop: node bilder.js <index.html> <Ausgabe-Präfix> [Abschnitte …]
const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const [f,o,...ids]=process.argv.slice(2);
 // Handy nur grob: läuft nichts aus dem Bild?
 for(const [n,w] of [['desktop',1440],['handy',390]]){
  const p=await b.newPage({viewport:{width:w,height:900}});p.on('pageerror',e=>console.log('Fehler',e.message));
  await p.goto('file://'+f);await p.evaluate(()=>document.querySelectorAll('details').forEach(d=>d.open=true));
  console.log(n,'breiter als das Fenster:',await p.evaluate(()=>Math.max(0,document.documentElement.scrollWidth-innerWidth)),'px');
  console.log(' Sprungziele ohne Abschnitt:',await p.evaluate(()=>[...document.querySelectorAll('a[href^="#"]')].filter(a=>!document.getElementById(a.hash.slice(1))).length));}
 const p=await b.newPage({viewport:{width:1440,height:900},deviceScaleFactor:2});await p.goto('file://'+f);
 await p.click('#quote .wahl [data-w=ja]');await p.fill('#quote textarea','auch in special_claims');await p.reload();
 console.log((await p.textContent('#liste')).split('\n').filter(x=>/special_claims/.test(x)).join('\n'));
 await p.evaluate(()=>scrollTo(0,0));await p.screenshot({path:`${o}-oben.png`});
 for(const id of ids)await p.locator('#'+id).screenshot({path:`${o}-${id}.png`});
 await b.close()})()
