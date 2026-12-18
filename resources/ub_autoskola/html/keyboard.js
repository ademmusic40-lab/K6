/* K5.3 keyboard support for action lists in standalone UnitedBalkan NUI screens.
 * Native input/select controls retain their own arrows; Tab switches fields/actions.
 * Existing screen-specific Escape, confirmation, busy and validation logic is unchanged.
 */
(()=>{'use strict';
 const editable=n=>n?.matches?.('input,select,textarea,[contenteditable="true"]');
 const visible=n=>!n.disabled&&!n.closest('[hidden],[inert],[aria-hidden="true"]')&&n.getClientRects().length>0&&getComputedStyle(n).visibility!=='hidden';
 const choices=()=>Array.from(document.querySelectorAll('main button,main a[href],main [role="button"]')).filter(visible);
 const focus=n=>{n.focus({preventScroll:true});n.scrollIntoView({block:'nearest',inline:'nearest'});};
 document.addEventListener('keydown',e=>{
  if(e.defaultPrevented||e.altKey||e.ctrlKey||e.metaKey||e.shiftKey||editable(document.activeElement))return;
  if(e.key==='Enter'&&e.repeat&&choices().includes(document.activeElement)){e.preventDefault();return;}
  if(!['ArrowUp','ArrowDown','ArrowLeft','ArrowRight','Home','End'].includes(e.key))return;
  const list=choices();if(!list.length)return;
  const i=list.indexOf(document.activeElement);
  let next;
  if(e.key==='Home')next=0;
  else if(e.key==='End')next=list.length-1;
  else if(i<0)next=e.key==='ArrowUp'||e.key==='ArrowLeft'?list.length-1:0;
  else next=(i+(e.key==='ArrowUp'||e.key==='ArrowLeft'?-1:1)+list.length)%list.length;
  e.preventDefault();focus(list[next]);
 },true);
})();
