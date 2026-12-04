/* Theme selection changes appearance only; the existing simulation and renderer stay untouched. */
(()=>{
 const root=document.documentElement,select=document.getElementById('theme-mode');
 if(!select)return;
 select.value=root.dataset.theme==='light'?'light':'dark';
 document.querySelector('meta[name="theme-color"]').content=select.value==='light'?'#d8d8d3':'#252829';
 function selectTheme(value){
  const theme=value==='light'?'light':'dark';
  root.dataset.theme=theme;select.value=theme;
  document.querySelector('meta[name="theme-color"]').content=theme==='light'?'#d8d8d3':'#252829';
  try{localStorage.setItem('mx5-study-theme-v1',theme)}catch{}
 }
 select.addEventListener('change',()=>selectTheme(select.value));
})();
